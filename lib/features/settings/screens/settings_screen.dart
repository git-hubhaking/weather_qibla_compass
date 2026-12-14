import 'package:flutter/material.dart';

import '../../../core/language_controller.dart';
import '../../../l10n/app_localizations.dart';

class SettingsScreen extends StatelessWidget {
  final LanguageController languageController;

  const SettingsScreen({super.key, required this.languageController});

  @override
  Widget build(BuildContext context) {
    final lang = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(lang.settings)),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lang.language,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 20),

            ListTile(
              leading: const Text('🇬🇧', style: TextStyle(fontSize: 25)),
              title: Text(lang.english),
              trailing: languageController.locale.languageCode == 'en'
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
              onTap: () {
                languageController.changeLanguage('en');
              },
            ),

            ListTile(
              leading: const Text('🇧🇩', style: TextStyle(fontSize: 25)),
              title: Text(lang.bangla),
              trailing: languageController.locale.languageCode == 'bn'
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
              onTap: () {
                languageController.changeLanguage('bn');
              },
            ),
          ],
        ),
      ),
    );
  }
}
