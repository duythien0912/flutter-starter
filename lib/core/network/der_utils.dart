part of 'core_network_client.dart';

String _getCertificateHash(X509Certificate cert) {
  final spki = _extractSpki(cert.der);
  final digest = sha256.convert(spki);
  return base64.encode(digest.bytes);
}

Uint8List _extractSpki(Uint8List der) {
  var pos = _derContentsStart(der, 0, 0x30);
  pos = _derContentsStart(der, pos, 0x30);

  if (der[pos] == 0xa0) {
    pos += _derElementByteLength(der, pos);
  }

  for (var i = 0; i < 5; i++) {
    pos += _derElementByteLength(der, pos);
  }

  final spkiLen = _derElementByteLength(der, pos);
  return Uint8List.sublistView(der, pos, pos + spkiLen);
}

int _derContentsStart(Uint8List data, int offset, int expectedTag) {
  assert(
    data[offset] == expectedTag,
    'Expected ASN.1 tag 0x${expectedTag.toRadixString(16)} '
    'at offset $offset, found 0x${data[offset].toRadixString(16)}',
  );
  offset++; // skip tag byte
  final (lengthBytes, _) = _decodeDerLength(data, offset);
  return offset + lengthBytes;
}

int _derElementByteLength(Uint8List data, int offset) {
  offset++; // skip tag byte
  final (lengthBytes, valueLen) = _decodeDerLength(data, offset);
  return 1 + lengthBytes + valueLen;
}

(int, int) _decodeDerLength(Uint8List data, int offset) {
  final first = data[offset];
  if (first & 0x80 == 0) {
    return (1, first); // short form
  }
  final numBytes = first & 0x7f;
  var length = 0;
  for (var i = 0; i < numBytes; i++) {
    length = (length << 8) | data[offset + 1 + i];
  }
  return (1 + numBytes, length);
}
