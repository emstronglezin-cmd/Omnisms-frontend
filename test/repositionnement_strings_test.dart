import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:omnisms/l10n/repositionnement_strings.dart';

void main() {
  test('promesse en français, anglais et langue non prise en charge', () {
    expect(
      RepositionnementStrings.promesse(const Locale('fr')),
      'Prévenez tout le monde. Même sans internet.',
    );
    expect(
      RepositionnementStrings.promesse(const Locale('en')),
      'Reach everyone. Even without internet.',
    );
    expect(
      RepositionnementStrings.promesse(const Locale('es')),
      'Prévenez tout le monde. Même sans internet.',
    );
  });
}
