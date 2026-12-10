import 'package:characters/characters.dart';

/// Prévisualisation du texte brut, alignée sur orgCampaignEstimate côté backend.
/// Le calcul définitif doit venir du serveur après remplacement des variables.
enum SmsEncoding { gsm7, unicode }

class SmsSegmentAnalysis {
  const SmsSegmentAnalysis({
    required this.characters,
    required this.encoding,
    required this.units,
    required this.segments,
  });

  final int characters;
  final SmsEncoding encoding;
  final int units;
  final int segments;

  static final Set<int> _basic =
      (r'''@£$¥èéùìòÇ'''
              '\n'
              r'''Øø'''
              '\r'
              r'''ÅåΔ_ΦΓΛΩΠΨΣΘΞÆæßÉ !"#¤%&'()*+,-./0123456789:;<=>?¡ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÑÜ§¿abcdefghijklmnopqrstuvwxyzäöñüà''')
          .runes
          .toSet();
  static final Set<int> _extension = r'^{}\[~]|€'.runes.toSet();

  factory SmsSegmentAnalysis.of(String text) {
    var units = 0;
    var gsm = true;
    for (final rune in text.runes) {
      if (_basic.contains(rune)) {
        units++;
      } else if (_extension.contains(rune)) {
        units += 2;
      } else {
        gsm = false;
        break;
      }
    }
    if (!gsm) units = text.length; // unités UTF-16, comme le backend org.
    final single = gsm ? 160 : 70;
    final multi = gsm ? 153 : 67;
    final segments = units == 0
        ? 0
        : units <= single
        ? 1
        : (units + multi - 1) ~/ multi;
    return SmsSegmentAnalysis(
      characters: text.characters.length,
      encoding: gsm ? SmsEncoding.gsm7 : SmsEncoding.unicode,
      units: units,
      segments: segments,
    );
  }
}
