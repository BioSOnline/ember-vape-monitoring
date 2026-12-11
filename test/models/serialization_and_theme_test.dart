import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ember/core/theme/theme_provider.dart';
import 'package:ember/models/addiction_score.dart';
import 'package:ember/models/puff_event.dart';
import 'package:ember/models/session.dart';
import 'package:ember/services/ml_service.dart';

void main() {
  group('UTC Serialization & Local Parsing Tests', () {
    test('PuffEvent serializes detectedAt as UTC and parses back to local', () {
      final localTime = DateTime(2026, 12, 7, 23, 45, 10);
      final event = PuffEvent(
        id: 'evt-1',
        userId: 'user-1',
        detectedAt: localTime,
        inputMode: 'manual',
      );

      final json = event.toJson();
      final encoded = json['detected_at'] as String;
      expect(encoded.endsWith('Z'), isTrue);

      final decoded = PuffEvent.fromJson(json);
      expect(decoded.detectedAt.isUtc, isFalse);
      expect(decoded.detectedAt.millisecondsSinceEpoch, localTime.millisecondsSinceEpoch);
    });

    test('Session serializes startedAt and endedAt as UTC and parses back to local', () {
      final start = DateTime(2026, 12, 7, 10, 0);
      final end = DateTime(2026, 12, 7, 10, 12);
      final session = Session(
        id: 'sess-1',
        userId: 'user-1',
        startedAt: start,
        endedAt: end,
        puffCount: 4,
      );

      final json = session.toJson();
      expect((json['started_at'] as String).endsWith('Z'), isTrue);
      expect((json['ended_at'] as String).endsWith('Z'), isTrue);

      final decoded = Session.fromJson(json);
      expect(decoded.startedAt.isUtc, isFalse);
      expect(decoded.endedAt?.isUtc, isFalse);
      expect(decoded.startedAt.millisecondsSinceEpoch, start.millisecondsSinceEpoch);
      expect(decoded.endedAt?.millisecondsSinceEpoch, end.millisecondsSinceEpoch);
    });

    test('AddictionScore serializes scoredAt as UTC and MLService preserves userId', () async {
      final now = DateTime.now();
      final events = [
        PuffEvent(id: 'p1', userId: 'user-42', detectedAt: now.subtract(const Duration(days: 2)), inputMode: 'manual'),
        PuffEvent(id: 'p2', userId: 'user-42', detectedAt: now.subtract(const Duration(days: 1)), inputMode: 'manual'),
        PuffEvent(id: 'p3', userId: 'user-42', detectedAt: now, inputMode: 'manual'),
      ];

      final score = await MLService().calculateAddictionScore(
        userId: 'user-42',
        puffEvents: events,
        sessions: [],
      );
      expect(score, isNotNull);
      expect(score!.userId, equals('user-42'));

      final json = score.toJson();
      expect((json['scored_at'] as String).endsWith('Z'), isTrue);

      final restored = AddictionScore.fromJson(json);
      expect(restored.scoredAt.isUtc, isFalse);
    });
  });

  group('ThemeProvider Persistence Tests', () {
    test('Persists toggled theme mode and restores on new instance', () async {
      SharedPreferences.setMockInitialValues({});

      final provider1 = ThemeProvider(loadOnInit: false);
      expect(provider1.themeMode, ThemeMode.dark);

      provider1.toggleTheme();
      expect(provider1.themeMode, ThemeMode.light);
      expect(provider1.isDarkMode, isFalse);

      // Allow unawaited SharedPreferences write to flush
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final provider2 = ThemeProvider(loadOnInit: false);
      await provider2.loadSavedTheme();
      expect(provider2.themeMode, ThemeMode.light);

      provider2.setThemeMode(ThemeMode.dark);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final provider3 = ThemeProvider(loadOnInit: false);
      await provider3.loadSavedTheme();
      expect(provider3.themeMode, ThemeMode.dark);
    });
  });
}
