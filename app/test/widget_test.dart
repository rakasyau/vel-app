import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vel_app/core/theme.dart';
import 'package:vel_app/data/hints.dart';
import 'package:vel_app/data/models.dart';
import 'package:vel_app/data/topics.dart';
import 'package:vel_app/features/apresiasi/apresiasi_screen.dart';
import 'package:vel_app/features/eksplorasi/eksplorasi_screen.dart';
import 'package:vel_app/features/masuk/masuk_screen.dart';
import 'package:vel_app/features/pengantar/pengantar_screen.dart';
import 'package:vel_app/features/ringkasan/ringkasan_screen.dart' show RingkasanScreen;
import 'package:vel_app/features/tutor/tutor_screen.dart';
import 'package:vel_app/services/app_updater.dart';
import 'package:vel_app/state/session_controller.dart';
import 'package:vel_app/widgets/prism_view.dart';
import 'package:vel_app/widgets/rumah_adat.dart';
import 'package:vel_app/widgets/update_sheet.dart';
import 'package:vel_app/widgets/vel_buttons.dart';
import 'package:vel_app/widgets/vel_mascot.dart';

void main() {
  group('hint ladder & topics', () {
    test('walks level by level and caps at the third rung across all topics', () {
      for (final topic in VelTopics.all) {
        final h1 = VelHints.forStep(1, 0, topic: topic.id.wire);
        final h2 = VelHints.forStep(1, 1, topic: topic.id.wire);
        final h3 = VelHints.forStep(1, 2, topic: topic.id.wire);
        expect(h1, isNotEmpty);
        expect(h2, isNot(equals(h1)));
        expect(h3, isNot(equals(h2)));
        expect(VelHints.forStep(1, 9, topic: topic.id.wire), h3);
      }
    });

    test('never reveals the final area before step 4 across any topic', () {
      const forbidden = {
        'kampung_naga': '124',
        'pendopo_joglo': '80',
        'candi_borobudur': '84',
        'bedug_tabung': '748',
      };
      for (final entry in forbidden.entries) {
        for (var step = 1; step <= 3; step++) {
          for (var count = 0; count < 3; count++) {
            final hint = VelHints.forStep(step, count, topic: entry.key);
            expect(hint.contains(entry.value), isFalse, reason: '${entry.key} step $step hint $count');
          }
        }
      }
    });

    test('every Polya step has a title and a prompt for each topic', () {
      for (final topic in VelTopics.all) {
        for (var step = 1; step <= 4; step++) {
          expect(VelHints.stepTitles[step], isNotEmpty);
          expect(VelHints.promptFor(step, topic: topic.id.wire), isNotEmpty);
        }
      }
    });

    test('vertical drag pitch follows finger direction (up tilts front up)', () {
      const base = 0.36;
      final swipedUp = applyVerticalDragPitch(base, -25);
      final swipedDown = applyVerticalDragPitch(base, 25);
      expect(swipedUp, lessThan(base), reason: 'negative dy should reduce pitch so front moves up');
      expect(swipedDown, greaterThan(base), reason: 'positive dy should increase pitch');
      expect(applyVerticalDragPitch(base, -500), -1.1);
      expect(applyVerticalDragPitch(base, 500), 1.1);
    });
  });

  group('models', () {
    test('session parses the join_class row', () {
      final session = VelSession.fromJoinRow({
        'session_id': 's1',
        'alias': 'Rani',
        'class_id': 'c1',
        'class_name': 'Kelas VEL123',
        'class_code': 'VEL123',
        'step': 2,
        'hint_count': 1,
        'message_count': 4,
        'completed_at': null,
      });

      expect(session.alias, 'Rani');
      expect(session.step, 2);
      expect(session.hintCount, 1);
      expect(session.completed, isFalse);
    });

    test('summary falls back to the canonical 124 m² breakdown', () {
      final summary = VelSummary.fromJson({
        'figures': {'roofArea': 124},
        'breakdown': [
          {'label': 'Dua segitiga', 'detail': '2 x (1/2 x 6 x 4)', 'area': 24},
          {'label': 'Dua sisi miring', 'detail': '2 x (5 x 10)', 'area': 100},
        ],
        'hint_count': 2,
        'reflection': 'Mengapa alas tidak dihitung?',
        'completed': true,
        'step': 4,
      });

      expect(summary.roofArea, 124);
      expect(summary.breakdown.map((e) => e.area).reduce((a, b) => a + b), 124);
      expect(summary.completed, isTrue);
    });

    test('missing payload still yields the offline summary', () {
      final summary = VelSummary.fromJson(const {});
      expect(summary.roofArea, 124);
      expect(summary.breakdown, isEmpty);
      expect(VelSummary.fallback.roofArea, 124);
    });

    test('GitHub updater parses semver and selects APK assets properly', () {
      expect(isNewerVersion('v1.1.0', '1.0.0'), isTrue);
      expect(isNewerVersion('v1.1.1', '1.1.0'), isTrue);
      expect(isNewerVersion('1.0.1', '1.0.0'), isTrue);
      expect(isNewerVersion('v2.0.0', '1.9.9'), isTrue);
      expect(isNewerVersion('v1.0.0', '1.0.0'), isFalse);
      expect(isNewerVersion('v0.9.9', '1.0.0'), isFalse);

      expect(
        extractTagFromRedirectUrl('https://github.com/rakasyau/vel-app/releases/tag/v1.1.1'),
        'v1.1.1',
      );
      expect(
        extractApkUrlFromHtml(
          '<a href="/rakasyau/vel-app/releases/download/v1.1.1/app-release.apk">app</a>',
          'rakasyau/vel-app',
        ),
        'https://github.com/rakasyau/vel-app/releases/download/v1.1.1/app-release.apk',
      );

      final info = parseGithubRelease({
        'tag_name': 'v1.1.0',
        'draft': false,
        'prerelease': false,
        'body': 'Tambah karakter VEL dan musik latar.',
        'html_url': 'https://github.com/rakasyau/vel-app/releases/tag/v1.1.0',
        'assets': [
          {
            'name': 'checksums.txt',
            'size': 120,
            'browser_download_url': 'https://example.com/checksums.txt',
          },
          {
            'name': 'app-release.apk',
            'size': 60000000,
            'browser_download_url': 'https://example.com/app-release.apk',
          },
        ],
      });
      expect(info, isNotNull);
      expect(info!.version, '1.1.0');
      expect(info.apkName, 'app-release.apk');
      expect(info.apkUrl, 'https://example.com/app-release.apk');
    });
  });

  group('widgets & screens', () {
    Widget host(Widget child, {bool dark = false, double textScale = 1.0}) =>
        ProviderScope(
          child: MaterialApp(
            theme: buildVelTheme(),
            darkTheme: buildVelDarkTheme(),
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            builder: (context, inner) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(textScale),
              ),
              child: inner!,
            ),
            home: child,
          ),
        );

    testWidgets('primary button shows its label and blocks taps while loading',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(host(Scaffold(
        body: Center(
          child: VelPrimaryButton(
            label: 'Masuk kelas',
            onPressed: () => taps++,
          ),
        ),
      )));
      expect(find.text('Masuk kelas'), findsOneWidget);
      await tester.tap(find.text('Masuk kelas'));
      await tester.pump();
      expect(taps, 1);

      await tester.pumpWidget(host(Scaffold(
        body: Center(
          child: VelPrimaryButton(
            label: 'Masuk kelas',
            loading: true,
            onPressed: () => taps++,
          ),
        ),
      )));
      await tester.tap(find.byType(FilledButton));
      await tester.pump();
      expect(taps, 1, reason: 'loading disables the button');
    });

    testWidgets('3D shapes, nets, and monument illustrations render for all 4 topics', (tester) async {
      for (final topic in VelTopics.all) {
        await tester.pumpWidget(host(Scaffold(
          body: SizedBox(
            height: 260,
            width: 260,
            child: PrismView(topic: topic.id.wire, showLabels: true, exploded: true),
          ),
        )));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'PrismView failed on ${topic.id.wire}');

        await tester.pumpWidget(host(Scaffold(
          body: SizedBox(
            height: 260,
            width: 260,
            child: NetView(topic: topic.id.wire, opened: true),
          ),
        )));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'NetView failed on ${topic.id.wire}');

        await tester.pumpWidget(host(Scaffold(
          body: SizedBox(
            height: 200,
            width: 300,
            child: RumahAdat(topic: topic.id.wire, scenic: true),
          ),
        )));
        await tester.pumpAndSettle();
        expect(find.byType(Image), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'RumahAdat failed on ${topic.id.wire}');
      }
      expect(RingkasanScreen.route, '/ringkasan');
    });

    testWidgets('MasukScreen validates empty inputs and renders in dark/scaled mode',
        (tester) async {
      await tester.pumpWidget(host(const MasukScreen(), dark: true, textScale: 1.3));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Masuk kelas'));
      await tester.tap(find.text('Masuk kelas'));
      await tester.pumpAndSettle();
      expect(find.text('Kode kelas wajib diisi.'), findsOneWidget);
      expect(find.text('Nama samaran wajib diisi.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PengantarScreen switches topics cleanly and screens handle 1.3x scaling',
        (tester) async {
      await tester.pumpWidget(host(const PengantarScreen(), textScale: 1.3));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Buka kamera AR'), findsOneWidget);
      expect(find.text('Prisma'), findsOneWidget);
      expect(find.text('Limas'), findsOneWidget);
      expect(find.text('Balok'), findsOneWidget);
      expect(find.text('Tabung'), findsOneWidget);
      await tester.ensureVisible(find.text('Tabung'));
      await tester.tap(find.text('Tabung'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Bedug'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(host(const EksplorasiScreen(), dark: true, textScale: 1.3));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Jaring-jaring'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Rapatkan'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(host(const TutorScreen(), textScale: 1.3));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Kak VEL'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('VelMascot, VelUpdateBanner, ApresiasiScreen, and Tutor completion dock render cleanly',
        (tester) async {
      for (final mood in VelMood.values) {
        await tester.pumpWidget(host(Scaffold(body: Center(child: VelMascot(mood: mood)))));
        await tester.pump(const Duration(milliseconds: 150));
        expect(tester.takeException(), isNull, reason: 'VelMascot failed for $mood');
      }

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            velUpdateProvider.overrideWith(() => _FakeUpdateController()),
          ],
          child: MaterialApp(
            theme: buildVelTheme(),
            home: const Scaffold(body: Padding(padding: EdgeInsets.all(16), child: VelUpdateBanner())),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Versi baru v1.1.0 tersedia'), findsOneWidget);
      expect(find.text('Update'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            velControllerProvider.overrideWith(() => _CompletedSessionController()),
          ],
          child: MaterialApp(
            theme: buildVelDarkTheme(),
            builder: (context, inner) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: inner!,
            ),
            home: const TutorScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('Lanjut'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            velControllerProvider.overrideWith(() => _CompletedSessionController()),
          ],
          child: MaterialApp(
            theme: buildVelDarkTheme(),
            builder: (context, inner) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: inner!,
            ),
            home: const ApresiasiScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Selamat, Rani!'), findsOneWidget);
      expect(find.text('Lihat rincian hasil & refleksi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

class _FakeUpdateController extends VelUpdateController {
  @override
  VelUpdateState build() => const VelUpdateState(
        stage: VelUpdateStage.available,
        currentVersion: '1.0.0',
        latest: VelReleaseInfo(
          tagName: 'v1.1.0',
          version: '1.1.0',
          notes: 'Rilis baru',
          apkUrl: 'https://example.com/app-release.apk',
          apkName: 'app-release.apk',
          apkBytes: 59000000,
          htmlUrl: 'https://github.com/rakasyau/vel-app/releases/tag/v1.1.0',
        ),
      );
}

class _CompletedSessionController extends VelController {
  @override
  VelState build() => VelState(
        session: const VelSession(
          id: 's1',
          alias: 'Rani',
          classId: 'c1',
          className: 'Kelas VEL123',
          classCode: 'VEL123',
          topic: 'kampung_naga',
          step: 4,
          hintCount: 1,
          messageCount: 10,
          completed: true,
        ),
        messages: const [
          VelMessage(
            role: VelRole.tutor,
            content: 'Selamat Rani, semua langkah atap Kampung Naga sudah tuntas!',
            step: 4,
            topic: 'kampung_naga',
          ),
        ],
      );
}
