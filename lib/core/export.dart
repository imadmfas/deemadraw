import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// Ways out of the app. Every caller sits behind the parent gate.
abstract final class Export {
  static bool get canSaveToGallery => !kIsWeb;

  static Future<void> gallery(Uint8List bytes, String name) => Gal.putImageBytes(bytes, name: name);

  static Uint8List _png(Uint8List b) => img.encodePng(img.decodeImage(b)!);
  static Future<Uint8List> png(Uint8List b) async => b.length > 4 && b[0] == 0x89 && b[1] == 0x50 ? b : compute(_png, b);

  static Future<void> share(Uint8List bytes) async => SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(await png(bytes), mimeType: 'image/png', name: 'dima-draw.png')],
      fileNameOverrides: ['dima-draw.png'],
    ),
  );

  static Future<void> printImage(Uint8List bytes, {bool landscape = false}) async {
    final p = await png(bytes);
    await Printing.layoutPdf(
      name: 'DIMA Draw',
      onLayout: (f) async {
        final doc = pw.Document();
        final page = landscape ? f.landscape : f;
        doc.addPage(
          pw.Page(
            pageFormat: page,
            margin: const pw.EdgeInsets.all(PdfPageFormat.cm),
            build: (_) => pw.Center(child: pw.Image(pw.MemoryImage(p), fit: pw.BoxFit.contain)),
          ),
        );
        return doc.save();
      },
    );
  }
}
