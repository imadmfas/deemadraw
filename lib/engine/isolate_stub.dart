import 'dart:typed_data';

/// Web has no isolates; frames are never streamed there either.
class TransferableTypedData {
  TransferableTypedData.fromList(List<TypedData> l) : _b = l.first;
  final TypedData _b;
  ByteBuffer materialize() => Uint8List.fromList(Uint8List.sublistView(_b)).buffer;
}
