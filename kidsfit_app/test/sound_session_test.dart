import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kidsfit/core/app_theme.dart';
import 'package:kidsfit/data/local_store.dart';
import 'package:kidsfit/domain/activity.dart';
import 'package:kidsfit/domain/models.dart';
import 'package:kidsfit/presentation/app_controller.dart';
import 'package:kidsfit/presentation/session_screen.dart';
import 'package:kidsfit/services/local_archive.dart';
import 'package:kidsfit/services/sound_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeSoundService implements SoundService {
  _FakeSoundService({this.fail = false});

  final bool fail;
  final List<SoundCue> played = <SoundCue>[];

  @override
  Future<bool> play(SoundCue cue) async {
    played.add(cue);
    if (fail) throw StateError('audio device unavailable');
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory root;
  late String dbPath;
  late KidsFitStore store;
  late ArchiveService archive;
  late ActivityCatalog catalog;
  final now = DateTime(2026, 3, 15, 10, 30);

  Future<AppController> boot({SoundService? sounds}) async {
    final controller = AppController(
      store: store,
      archive: archive,
      catalog: catalog,
      clock: () => now,
      sounds: sounds,
    );
    await controller.initialize();
    return controller;
  }

  Future<void> createChild(AppController controller) async {
    final error = await controller.createChild(
      nickname: '小满',
      birthYear: 2018,
      birthMonth: 1,
      consentAccepted: true,
      parentPin: '2580',
    );
    expect(error, isNull);
  }

  setUp(() async {
    root = await Directory.systemTemp.createTemp('kidsfit-sound-test-');
    dbPath = p.join(root.path, 'kidsfit-test.db');
    store = await KidsFitStore.open(path: dbPath, factory: databaseFactoryFfi);
    archive = await ArchiveService.at(Directory(p.join(root.path, 'archive')));
    final raw = File('assets/content/activities.json').readAsStringSync();
    catalog = ActivityCatalog.fromJsonString(raw);
  });

  tearDown(() async {
    await store.close();
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('音效开关会持久化，关闭后不播放，播放失败不影响流程', () async {
    final sounds = _FakeSoundService();
    final controller = await boot(sounds: sounds);
    await createChild(controller);

    expect(controller.soundEnabled, isTrue);
    expect(await controller.playSound(SoundCue.start), isTrue);
    expect(sounds.played, [SoundCue.start]);

    await controller.setSoundEnabled(false);
    expect(controller.soundEnabled, isFalse);
    expect(await controller.playSound(SoundCue.finish), isFalse);
    expect(sounds.played, [SoundCue.start]);

    // 重新启动后保持关闭，不因新会话恢复默认而突然发声。
    final again = await boot(sounds: sounds);
    expect(again.soundEnabled, isFalse);
    expect(await again.playSound(SoundCue.step), isFalse);

    await again.setSoundEnabled(true);
    expect(await again.playSound(SoundCue.stop), isTrue);
    expect(sounds.played, [SoundCue.start, SoundCue.stop]);

    final broken = await boot(sounds: _FakeSoundService(fail: true));
    expect(broken.soundEnabled, isTrue);
    expect(await broken.playSound(SoundCue.finish), isFalse);
  });

  testWidgets('开始、继续、完成分别有明确音效；暂停不额外打扰', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final sounds = _FakeSoundService();
    late AppController controller;
    await tester.runAsync(() async {
      await store.close();
      store = await KidsFitStore.open(
        path: dbPath,
        factory: databaseFactoryFfiNoIsolate,
      );
      controller = await boot(sounds: sounds);
      await createChild(controller);
    });
    final activity = controller.catalog
        .forBand(AgeBand.age6to8)
        .firstWhere((item) => item.canSolo && item.steps.length >= 3);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildKidsFitTheme(),
        home: SessionScreen(
          controller: controller,
          activity: activity,
          previewOnly: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(controller.activeSession, isNull);
    expect(controller.band, AgeBand.age6to8);
    expect(activity.canSolo, isTrue);
    expect(
      tester
          .widgetList<Text>(find.byType(Text))
          .map((item) => item.data)
          .toList(),
      isNotEmpty,
    );
    // 初次进入先看玩法，不会突然播放开始音。
    expect(
      find.text('自己试试'),
      findsOneWidget,
      reason: tester
          .widgetList<Text>(find.byType(Text))
          .map((item) => item.data)
          .whereType<String>()
          .join(' | '),
    );
    expect(sounds.played, isEmpty);

    await tester.tap(find.byKey(const ValueKey('session-start-solo')));
    await _drainAsync(
      tester,
      () => controller.activeSession != null && sounds.played.isNotEmpty,
    );
    expect(sounds.played, [SoundCue.start]);
    expect(find.text('暂停'), findsOneWidget);

    await tester.tap(find.text('暂停'));
    await _pumpFrames(tester);
    expect(controller.activeSession?.paused, isTrue);
    expect(sounds.played, [SoundCue.start], reason: '暂停只给视觉状态，不额外响铃');

    await tester.tap(find.text('继续'));
    await _drainAsync(
      tester,
      () =>
          controller.activeSession?.paused == false &&
          sounds.played.contains(SoundCue.step),
    );
    expect(sounds.played, [SoundCue.start, SoundCue.step]);

    await tester.tap(find.text('做完了'));
    await _pumpFrames(tester);
    final neutral = find.text('有一点累，但完成了');
    expect(neutral, findsOneWidget);
    await tester.ensureVisible(neutral);
    await tester.tap(neutral);
    await _drainAsync(
      tester,
      () =>
          controller.activeSession == null &&
          sounds.played.contains(SoundCue.finish),
    );
    expect(sounds.played, [SoundCue.start, SoundCue.step, SoundCue.finish]);
    expect(find.text('今天的这一小段完成啦'), findsOneWidget);
    expect(find.byTooltip('关闭音效'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(store.close);
  });
}

Future<void> _drainAsync(WidgetTester tester, bool Function() done) async {
  await tester.runAsync(() async {
    for (var index = 0; index < 100 && !done(); index++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  });
  await _pumpFrames(tester);
  expect(done(), isTrue, reason: '异步操作应在真实事件循环中完成');
}

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var index = 0; index < 8; index++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
