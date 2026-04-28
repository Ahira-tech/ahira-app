import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';

class LegalContentScreen extends StatelessWidget {
  final String title;
  final String assetPath;

  const LegalContentScreen({
    super.key,
    required this.title,
    required this.assetPath,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: ahiraSoftGradient),
        child: SafeArea(
          child: FutureBuilder<String>(
            future: rootBundle.loadString(assetPath),
            builder: (context, snapshot) {
              final raw = snapshot.data ?? '';
              final content = _normalizeText(raw);
              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      Expanded(
                        child: Text(title, style: ahiraHeading(22)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      content.isEmpty
                          ? 'Unable to load content right now.'
                          : content,
                      style: ahiraBody(14, color: AhiraColors.t2).copyWith(
                        height: 1.55,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _normalizeText(String value) {
    return value
        .replaceAll('â€”', '-')
        .replaceAll('â€¢', '-')
        .replaceAll('â€™', "'")
        .replaceAll('â€œ', '"')
        .replaceAll('â€\u009d', '"')
        .replaceAll('ðŸ’œ', '')
        .trim();
  }
}
