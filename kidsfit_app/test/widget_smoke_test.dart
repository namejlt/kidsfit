import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kidsfit/app.dart';
import 'package:kidsfit/data/local_store.dart';
import 'package:kidsfit/domain/activity.dart';
import 'package:kidsfit/presentation/app_controller.dart';
import 'package:kidsfit/services/local_archive.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  testWidgets('监护人同意门禁、建档进入四栏主页、撤回后可重新同意', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    late Directory root;
    late KidsFitStore store;
    late AppController controller;
    // testWidgets 的 fake-async 区不会自行推动真实数据库/文件 I/O，准备工作放进 runAsync。
    await tester.runAsync(() async {
      root = await Directory.systemTemp.createTemp('kidsfit-widget-test-');
      store = await KidsFitStore.open(
        path: p.join(root.path, 'kidsfit-test.db'),
        // 在同 isolate 中运行，避免等待真实 isolate 消息。
        factory: databaseFactoryFfiNoIsolate,
      );
      final archive = await ArchiveService.at(
        Directory(p.join(root.path, 'archive')),
      );
      final raw = File(
        p.join('assets', 'content', 'activities.json'),
      ).readAsStringSync();
      controller = AppController(
        store: store,
        archive: archive,
        catalog: ActivityCatalog.fromJsonString(raw),
        clock: () => DateTime(2026, 3, 15, 10, 30),
      );
      await controller.initialize();
    });

    await tester.pumpWidget(KidsFitApp(controller: controller));
    await _pumpFrames(tester);

    expect(find.text('欢迎来到路小动'), findsOneWidget);
    final submit = find.widgetWithText(FilledButton, '开始建立本地档案');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    await tester.enterText(find.byType(TextFormField).first, '小满');
    final pin = find.byKey(const ValueKey('onboarding-pin'));
    await tester.ensureVisible(pin);
    await tester.enterText(pin, '2580');
    final pinConfirm = find.byKey(const ValueKey('onboarding-pin-confirm'));
    await tester.ensureVisible(pinConfirm);
    await tester.enterText(pinConfirm, '2580');
    final scroll = find.byKey(const ValueKey('onboarding-scroll'));
    await tester.drag(scroll, const Offset(0, -520));
    await tester.pump();
    final consent = find.byKey(const ValueKey('onboarding-consent'));
    await tester.ensureVisible(consent);
    await _pumpFrames(tester);
    await tester.tap(consent);
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);

    await tester.ensureVisible(submit);
    await _pumpFrames(tester);
    await tester.tap(submit);
    await _drainAsync(tester, () => controller.child != null);

    expect(controller.child?.nickname, '小满');
    expect(controller.hasActiveConsent, isTrue);
    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in ['今日', '玩法', '报告', '家人']) {
      expect(find.text(label), findsWidgets);
    }

    await tester.runAsync(() => controller.withdrawConsent());
    await _pumpFrames(tester);
    expect(find.text('监护人同意已撤回'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('我已重新阅读并同意，继续使用'), findsOneWidget);

    final reaccept = find.widgetWithText(FilledButton, '我已重新阅读并同意，继续使用');
    await tester.ensureVisible(reaccept);
    await _pumpFrames(tester);
    await tester.tap(reaccept);
    await _drainAsync(tester, () => controller.hasActiveConsent);
    expect(controller.hasActiveConsent, isTrue);
    expect(find.text('监护人同意已撤回'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await store.close();
      await root.delete(recursive: true);
    });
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
  // 有持续动画或后台计时器时 pumpAndSettle 会等到超时；固定推帧足够检查状态与布局。
  for (var index = 0; index < 8; index++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
