import 'dart:async';
import 'dart:isolate' if (dart.library.js_interop) 'isolate_stub.dart';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'paper_detector.dart';
import 'photo_tools.dart';

enum CameraProblem { denied, missing, failed }

class _Job {
  const _Job(this.bytes, this.w, this.h, this.stride, this.pixel, this.turns);
  final TransferableTypedData bytes;
  final int w, h, stride, pixel, turns;
}

List<Offset>? _detect(_Job j) {
  final b = j.bytes.materialize().asUint8List();
  return PaperDetector.detect(LumaFrame(b, j.w, j.h, j.stride, quarterTurns: j.turns, pixelStride: j.pixel));
}

/// Owns the camera: one start/stop at a time, survives backgrounding, and
/// feeds throttled frames to the paper detector in an isolate.
class PaperCamera extends ChangeNotifier {
  CameraController? controller;
  CameraProblem? problem;
  bool torch = false, focusLocked = false, torchMissing = false;
  double minExposure = 0, maxExposure = 0, exposure = 0;

  bool _disposed = false, _want = false, _busy = false, _analysing = false;
  Future<void> _queue = Future.value();
  DateTime _last = DateTime(0);
  void Function(List<Offset>?)? _onPaper;

  bool get ready => controller?.value.isInitialized ?? false;
  bool get canStream => !kIsWeb && (controller?.supportsImageStreaming() ?? false);

  /// Upright size of the picture as the preview shows it.
  Size? get imageSize {
    final v = controller?.value;
    final s = v?.previewSize;
    if (v == null || s == null) return null;
    final long = math.max(s.width, s.height), short = math.min(s.width, s.height);
    return _landscape(v.deviceOrientation) ? Size(long, short) : Size(short, long);
  }

  static bool _landscape(DeviceOrientation o) => o == DeviceOrientation.landscapeLeft || o == DeviceOrientation.landscapeRight;

  Future<void> start({bool hd = false}) {
    _want = true;
    return _run(() async {
      if (!_want || ready || _disposed) return;
      problem = null;
      _notify();
      CameraController? c;
      try {
        final cams = await availableCameras();
        if (cams.isEmpty) {
          problem = CameraProblem.missing;
          return;
        }
        final back = [
          for (final c in cams)
            if (c.lensDirection == CameraLensDirection.back) c,
        ];
        // Ultra-wide lenses bend straight paper edges; use them only if alone.
        final cam = back.firstWhere((c) => !c.name.toLowerCase().contains('ultra'), orElse: () => back.isEmpty ? cams.first : back.first);
        c = CameraController(
          cam,
          hd ? ResolutionPreset.veryHigh : ResolutionPreset.high,
          enableAudio: false,
          imageFormatGroup: defaultTargetPlatform == TargetPlatform.iOS ? ImageFormatGroup.bgra8888 : ImageFormatGroup.yuv420,
        );
        await c.initialize();
        if (_disposed || !_want) {
          await c.dispose();
          return;
        }
        controller = c;
        torch = focusLocked = torchMissing = false;
        exposure = minExposure = maxExposure = 0;
        await _quiet(() => c!.setFlashMode(FlashMode.off));
        await _quiet(() => c!.setFocusMode(FocusMode.auto));
        await _quiet(() async {
          minExposure = await c!.getMinExposureOffset();
          maxExposure = await c!.getMaxExposureOffset();
        });
        c.addListener(_notify);
      } on CameraException catch (e) {
        debugPrint('camera: ${e.code} ${e.description}');
        await _quiet(() async => c?.dispose());
        final code = e.code.toLowerCase();
        problem = code.contains('access') || code.contains('permission') || code.contains('notallowed') || code.contains('denied')
            ? CameraProblem.denied
            : code.contains('notfound')
            ? CameraProblem.missing
            : CameraProblem.failed;
      } catch (e) {
        debugPrint('camera: $e');
        await _quiet(() async => c?.dispose());
        problem = e is MissingPluginException ? CameraProblem.missing : CameraProblem.failed;
      } finally {
        _notify();
      }
      if (ready && _onPaper != null) await _stream(true);
    });
  }

  Future<void> stop() {
    _want = false;
    return _run(() async {
      final c = controller;
      if (c == null) return;
      controller = null;
      torch = false;
      c.removeListener(_notify);
      _notify();
      await _quiet(() async {
        if (c.value.isStreamingImages) await c.stopImageStream();
      });
      await _quiet(c.dispose);
    });
  }

  /// Serialises start/stop so quick app switches never leave two cameras open.
  Future<void> _run(Future<void> Function() f) => _queue = _queue.then((_) => f()).catchError((Object e) => debugPrint('camera: $e'));

  static Future<bool> _quiet(Future<void> Function() f) async {
    try {
      await f();
      return true;
    } catch (e) {
      debugPrint('camera option: $e');
      return false;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<bool> toggleTorch() async {
    final c = controller;
    if (c == null) return false;
    final ok = await _quiet(() => c.setFlashMode(torch ? FlashMode.off : FlashMode.torch));
    if (ok) {
      torch = !torch;
    } else {
      torchMissing = true;
    }
    _notify();
    return ok;
  }

  Future<bool> toggleFocusLock() async {
    final c = controller;
    if (c == null) return false;
    final ok = await _quiet(() => c.setFocusMode(focusLocked ? FocusMode.auto : FocusMode.locked));
    if (ok) focusLocked = !focusLocked;
    _notify();
    return ok;
  }

  Future<void> setExposure(double v) async {
    exposure = v;
    _notify();
    await _quiet(() async => controller?.setExposureOffset(v));
  }

  /// Starts (or with null stops) live paper detection.
  Future<void> watchPaper(void Function(List<Offset>?)? cb) {
    _onPaper = cb;
    return _run(() => _stream(cb != null));
  }

  Future<void> _stream(bool on) async {
    final c = controller;
    if (c == null || !canStream || c.value.isStreamingImages == on) return;
    await _quiet(() => on ? c.startImageStream(_frame) : c.stopImageStream());
  }

  void _frame(CameraImage im) {
    final now = DateTime.now();
    if (_analysing || _onPaper == null || now.difference(_last).inMilliseconds < 140) return;
    _last = now;
    _analysing = true;
    final p = im.planes.first;
    final bgra = im.format.group == ImageFormatGroup.bgra8888;
    // Green carries most of the brightness in BGRA frames.
    final bytes = bgra ? Uint8List.sublistView(p.bytes, 1) : p.bytes;
    final job = _Job(TransferableTypedData.fromList([bytes]), im.width, im.height, p.bytesPerRow, bgra ? 4 : 1, _turns());
    compute(_detect, job).then((r) => _onPaper?.call(r)).catchError((Object e) => debugPrint('detect: $e')).whenComplete(() => _analysing = false);
  }

  /// Android hands out raw sensor frames; iOS rotates them for us.
  int _turns() {
    final c = controller;
    if (c == null || defaultTargetPlatform != TargetPlatform.android) return 0;
    final device = switch (c.value.deviceOrientation) {
      DeviceOrientation.portraitUp => 0,
      DeviceOrientation.landscapeLeft => 90,
      DeviceOrientation.portraitDown => 180,
      DeviceOrientation.landscapeRight => 270,
    };
    final s = c.description.sensorOrientation;
    final deg = c.description.lensDirection == CameraLensDirection.front ? s + device : s - device + 360;
    return (deg % 360) ~/ 90;
  }

  /// A still picture, or null when the camera cannot take one now.
  Future<Uint8List?> photo() async {
    if (_busy) return null;
    _busy = true;
    final done = Completer<Uint8List?>();
    await _run(() async {
      Uint8List? out;
      try {
        final c = controller;
        if (c != null) {
          final was = c.value.isStreamingImages;
          if (was) await c.stopImageStream();
          out = await (await c.takePicture()).readAsBytes();
          if (was) await _stream(true);
        }
      } catch (e) {
        debugPrint('photo: $e');
      } finally {
        done.complete(out);
      }
    });
    _busy = false;
    return done.future;
  }

  /// One-off detection from a still, for platforms without a frame stream.
  Future<List<Offset>?> findPaperOnce() async {
    final b = await photo();
    return b == null ? null : compute(detectInPhoto, b);
  }

  @override
  void dispose() {
    _onPaper = null;
    stop();
    _disposed = true;
    super.dispose();
  }
}
