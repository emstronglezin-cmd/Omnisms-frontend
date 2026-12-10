import 'package:flutter/material.dart';

import '../../l10n/org_composer_strings.dart';
import '../../utils/sms_segment_analysis.dart';

/// Élément du futur composeur. Sans envoi, stockage ou connexion réseau.
class OrgMessageEditor extends StatelessWidget {
  const OrgMessageEditor({
    super.key,
    required this.controller,
    required this.locale,
  });

  final TextEditingController controller;
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    final strings = OrgComposerStrings(locale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: controller,
          minLines: 4,
          maxLines: 10,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: strings.messageLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final analysis = SmsSegmentAnalysis.of(controller.text);
            final encoding = analysis.encoding == SmsEncoding.gsm7
                ? 'GSM-7'
                : 'Unicode';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.count(
                    analysis.characters,
                    encoding,
                    analysis.segments,
                  ),
                ),
                if (analysis.segments >= 2) ...[
                  const SizedBox(height: 8),
                  Text(
                    strings.warning(analysis.segments),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  strings.previewNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
