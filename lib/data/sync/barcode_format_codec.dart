import 'package:mobile_scanner/mobile_scanner.dart' show BarcodeFormat;

/// Cardea's barcode format identifiers, independent of scanner library
/// numbers (contract section 8, extended with every format the scanner can
/// report so no stored card is left out of sync).
const _formatIds = <BarcodeFormat, String>{
  BarcodeFormat.code128: 'code128',
  BarcodeFormat.code39: 'code39',
  BarcodeFormat.code93: 'code93',
  BarcodeFormat.codabar: 'codabar',
  BarcodeFormat.ean13: 'ean13',
  BarcodeFormat.ean8: 'ean8',
  BarcodeFormat.upcA: 'upcA',
  BarcodeFormat.upcE: 'upcE',
  BarcodeFormat.itf14: 'itf14',
  BarcodeFormat.itf2of5: 'itf2of5',
  BarcodeFormat.itf2of5WithChecksum: 'itf2of5WithChecksum',
  BarcodeFormat.qrCode: 'qrCode',
  BarcodeFormat.dataMatrix: 'dataMatrix',
  BarcodeFormat.pdf417: 'pdf417',
  BarcodeFormat.aztec: 'aztec',
  BarcodeFormat.maxiCode: 'maxiCode',
  BarcodeFormat.microQrCode: 'microQrCode',
  BarcodeFormat.dataBar: 'dataBar',
  BarcodeFormat.dataBarExpanded: 'dataBarExpanded',
  BarcodeFormat.dataBarLimited: 'dataBarLimited',
  BarcodeFormat.unknown: 'unknown',
};

final _formatsById = {
  for (final entry in _formatIds.entries) entry.value: entry.key,
};

/// The Cardea identifier sent to the sync server for [format].
String barcodeFormatToId(BarcodeFormat format) {
  // Deprecated alias of itf14.
  // ignore: deprecated_member_use
  if (format == BarcodeFormat.itf) return 'itf14';
  return _formatIds[format] ?? 'unknown';
}

/// The format for a Cardea identifier; unrecognized ones read as unknown.
BarcodeFormat barcodeFormatFromId(String id) =>
    _formatsById[id] ?? BarcodeFormat.unknown;
