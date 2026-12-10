import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omnisms/utils/sms_segment_analysis.dart';
import 'package:omnisms/widgets/organizations/org_message_editor.dart';

void main() {
  group('prévisualisation alignée sur le calculateur de campagne backend', () {
    test('GSM-7 : zéro, 160, 161 caractères et extensions', () {
      expect(SmsSegmentAnalysis.of('').segments, 0);
      expect(SmsSegmentAnalysis.of('a' * 160).segments, 1);
      expect(SmsSegmentAnalysis.of('a' * 161).segments, 2);
      final extension = SmsSegmentAnalysis.of('^' * 81);
      expect(extension.encoding, SmsEncoding.gsm7);
      expect(extension.units, 162);
      expect(extension.segments, 2);
      expect(SmsSegmentAnalysis.of('é').encoding, SmsEncoding.gsm7);
      expect(SmsSegmentAnalysis.of('€').units, 2);
    });

    test('Unicode : 70/71 unités et emoji en UTF-16', () {
      expect(SmsSegmentAnalysis.of('中' * 70).segments, 1);
      expect(SmsSegmentAnalysis.of('中' * 71).segments, 2);
      final emoji = SmsSegmentAnalysis.of('😀' * 36);
      expect(emoji.encoding, SmsEncoding.unicode);
      expect(emoji.characters, 36);
      expect(emoji.units, 72);
      expect(emoji.segments, 2);
      expect(SmsSegmentAnalysis.of('🇧🇫').characters, 1);
    });
  });

  testWidgets('compteur en direct et avertissement sur mobile 360', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: OrgMessageEditor(
              controller: controller,
              locale: const Locale('fr'),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'a' * 160);
    await tester.pump();
    expect(find.text('160 caractères · GSM-7 · 1 SMS'), findsOneWidget);
    expect(find.textContaining('Ce message compte pour'), findsNothing);
    await tester.enterText(find.byType(TextField), 'a' * 161);
    await tester.pump();
    expect(find.text('161 caractères · GSM-7 · 2 SMS'), findsOneWidget);
    expect(
      find.text('Ce message compte pour 2 SMS par personne.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField), '中' * 71);
    await tester.pump();
    expect(find.text('71 caractères · Unicode · 2 SMS'), findsOneWidget);
  });

  testWidgets('libellés anglais du compteur', (tester) async {
    final controller = TextEditingController(text: 'a' * 161);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: OrgMessageEditor(
              controller: controller,
              locale: const Locale('en'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('161 characters · GSM-7 · 2 SMS'), findsOneWidget);
    expect(
      find.text('This message counts as 2 SMS per person.'),
      findsOneWidget,
    );
  });
}
