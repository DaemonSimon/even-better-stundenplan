import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

import 'iserv_session.dart' show kIservMailDomain;

/// Wörter, bei denen ein Link nie angesteuert wird (Abmelden, Löschen ...).
const _forbiddenWords = [
  'logout',
  'abmelden',
  'loeschen',
  'löschen',
  'delete',
  'storn',
  'cancel',
];

const _skipExtensions = [
  '.pdf',
  '.png',
  '.jpg',
  '.jpeg',
  '.gif',
  '.svg',
  '.css',
  '.js',
  '.ico',
  '.zip',
];

/// Filtert Links auf gleiche Herkunft wie [base], ohne gefährliche Aktionen.
/// Ergebnis: eindeutig, ohne Fragment, ohne die Seite [base] selbst.
List<Uri> filterSearchLinks(Iterable<String> hrefs, Uri base) {
  final out = <String, Uri>{};
  for (final href in hrefs) {
    final Uri uri;
    try {
      uri = base.resolve(href.trim()).removeFragment();
    } catch (_) {
      continue;
    }
    if (!uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https')) {
      continue;
    }
    if (uri.scheme != base.scheme ||
        uri.host.toLowerCase() != base.host.toLowerCase() ||
        uri.port != base.port) {
      continue;
    }
    final lowered = uri.toString().toLowerCase();
    if (_forbiddenWords.any(lowered.contains)) continue;
    if (_skipExtensions.any(uri.path.toLowerCase().endsWith)) continue;
    if (uri == base.removeFragment()) continue;
    out[uri.toString()] = uri;
  }
  return out.values.toList();
}

/// Liest den Text eines QR-Codes aus Bilddaten (PNG/JPEG/GIF ...). null, wenn
/// das Bild kein lesbarer QR-Code ist.
String? decodeQrText(Uint8List bytes) {
  try {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    // Weißer Rand hilft dem Decoder bei Bildern ohne Ruhezone.
    final padded = img.Image(
      width: decoded.width + 40,
      height: decoded.height + 40,
      numChannels: 4,
    );
    img.fill(padded, color: img.ColorRgba8(255, 255, 255, 255));
    img.compositeImage(padded, decoded, dstX: 20, dstY: 20);
    final pixels = padded
        .convert(numChannels: 4)
        .getBytes(order: img.ChannelOrder.abgr)
        .buffer
        .asInt32List();
    final source = RGBLuminanceSource(padded.width, padded.height, pixels);
    final bitmap = BinaryBitmap(HybridBinarizer(source));
    final hints = DecodeHints()..put(DecodeHintType.tryHarder);
    return QRCodeReader().decode(bitmap, hints: hints).text;
  } catch (_) {
    return null;
  }
}

/// Wählt aus der SmartMensa-Login-Seite den IServ-Link der Schule des
/// gespeicherten Accounts. Ohne Account (null) gibt es keinen Treffer, dann
/// bleibt die normale Login-Seite stehen. Benutzername ohne "@" gehört zur
/// BBS Technik (bbs-papenburg.eu); sonst zählt die Domain hinter dem "@".
Uri? findSchoolLoginUrl(String html, Uri base, {String? iservUser}) {
  if (iservUser == null || iservUser.trim().isEmpty) return null;
  final user = iservUser.trim().toLowerCase();
  final domain = user.contains('@') ? user.split('@').last : kIservMailDomain;
  final technik = domain == kIservMailDomain || domain == 'bbs-papenburg.de';
  final re = RegExp(r'''href\s*=\s*["']([^"']+)["']''', caseSensitive: false);
  for (final m in re.allMatches(html)) {
    final uri = base.resolve(m.group(1)!.replaceAll('&amp;', '&').trim());
    if (!uri.path.contains('/iserv/oauth/v2/auth')) continue;
    final isTechnik = uri.host.toLowerCase() == kIservMailDomain;
    if (isTechnik == technik) return uri;
  }
  return null;
}
