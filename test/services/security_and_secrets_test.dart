import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Security & Anti-Leak Safeguards', () {
    List<File> dartFilesInLib() {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue, reason: 'lib directory must exist');
      return libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList();
    }

    test('Zero client-side API keys or secrets in lib/ directory', () {
      final secretPatterns = <String, RegExp>{
        'sk- prefix key': RegExp(r'sk-[a-zA-Z0-9_-]{20,}'),
        'Bearer sk- header': RegExp(r'Bearer\s+sk-'),
        'X-Subscription-Token header': RegExp(r'X-Subscription-Token'),
        'NewsAPI query apiKey': RegExp(r'apiKey='),
        'Long 64-hex secret token': RegExp(r"'[0-9a-f]{64}'"),
      };

      final violations = <String>[];
      for (final file in dartFilesInLib()) {
        final content = file.readAsStringSync();
        for (final entry in secretPatterns.entries) {
          if (entry.value.hasMatch(content)) {
            violations.add('${file.path} (${entry.key})');
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason: 'Detected client-side secret leaks: $violations',
      );
    });

    test('Zero direct AI calls, offline paywall bypasses, or unguarded FORCE_PRO', () {
      final bannedCode = <String, RegExp>{
        'Direct LLM fallback': RegExp(r'_callDirect|_directFallbackKey'),
        'Offline Pro activation bypass': RegExp(r'_activatePlanLocally'),
      };

      final hits = <String>[];
      for (final file in dartFilesInLib()) {
        final content = file.readAsStringSync();
        for (final entry in bannedCode.entries) {
          if (entry.value.hasMatch(content)) {
            hits.add('${file.path} (${entry.key})');
          }
        }
      }
      expect(hits, isEmpty, reason: 'Found insecure client patterns: $hits');

      final userProvider = File('lib/providers/user_provider.dart').readAsStringSync();
      expect(userProvider.contains('kDebugMode && forcePro'), isTrue,
          reason: 'FORCE_PRO must be gated behind kDebugMode');
    });

    test('OfflineDBService skips unowned placeholder download URL safely', () {
      final offlineDb = File('lib/services/offline_db_service.dart').readAsStringSync();
      expect(offlineDb.contains("contains('your-hosting.com')"), isTrue,
          reason: 'Must guard against placeholder remote download domain');
    });

    test('AndroidManifest & XML security configs enforce backup/cleartext hardening', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest.contains('android:allowBackup="false"'), isTrue);
      expect(manifest.contains('android:usesCleartextTraffic="false"'), isTrue);
      expect(manifest.contains('android:networkSecurityConfig="@xml/network_security_config"'), isTrue);
      expect(manifest.contains('android:fullBackupContent="@xml/backup_rules"'), isTrue);
      expect(manifest.contains('android:dataExtractionRules="@xml/data_extraction_rules"'), isTrue);

      expect(File('android/app/src/main/res/xml/network_security_config.xml').existsSync(), isTrue);
      expect(File('android/app/src/main/res/xml/backup_rules.xml').existsSync(), isTrue);
      expect(File('android/app/src/main/res/xml/data_extraction_rules.xml').existsSync(), isTrue);
    });

    test('PostHog Session Replay masks all texts and images', () {
      final mainDart = File('lib/main.dart').readAsStringSync();
      expect(mainDart.contains('maskAllTexts = true'), isTrue);
      expect(mainDart.contains('maskAllImages = true'), isTrue);
    });
  });
}
