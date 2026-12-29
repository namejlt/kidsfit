import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kidsfit/data/local_store.dart';
import 'package:kidsfit/domain/activity.dart';
import 'package:kidsfit/domain/models.dart';
import 'package:kidsfit/presentation/app_controller.dart';
import 'package:kidsfit/services/local_archive.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory root;
  late KidsFitStore store;
  late ArchiveService archive;
  late AppController controller;
  late DateTime now;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('kidsfit-p0-test-');
    now = DateTime(2026, 10, 18, 9, 30);
    store = await KidsFitStore.open(
      path: p.join(root.path, 'kidsfit-p0.db'),
      factory: databaseFactoryFfi,
    );
    archive = await ArchiveService.at(Directory(p.join(root.path, 'archive')));
    final raw = File(
      p.join('assets', 'content', 'activities.json'),
    ).readAsStringSync();
    controller = AppController(
      store: store,
      archive: archive,
      catalog: ActivityCatalog.fromJsonString(raw),
      clock: () => now,
    );
    await controller.initialize();
  });

  tearDown(() async {
    await store.close();
    if (await root.exists()) await root.delete(recursive: true);
  });

  Future<void> createFirst() async {
    final error = await controller.createChild(
      nickname: '小满',
      birthYear: 2018,
      birthMonth: 3,
      consentAccepted: true,
      parentPin: '2580',
    );
    expect(error, isNull);
    expect(controller.hasParentPin, isTrue);
    expect(controller.parentUnlocked, isTrue);
  }

  test('家长 PIN 门禁、重开锁定、连续错误暂时锁定与设置保护', () async {
    await createFirst();
    controller.lockParent();
    expect(controller.parentUnlocked, isFalse);
    expect(
      controller.updateSettings(ChildSettings.defaults(AgeBand.age6to8)),
      throwsA(isA<FormatException>()),
    );

    // 重新加载等同于重开应用：有档案时必须再次验证 PIN。
    await controller.initialize();
    expect(controller.hasParentPin, isTrue);
    expect(controller.parentUnlocked, isFalse);

    for (var attempt = 1; attempt < 5; attempt++) {
      final wrong = await controller.verifyParentPin('0001');
      expect(wrong.success, isFalse);
      expect(wrong.remainingAttempts, 5 - attempt);
    }
    final fifth = await controller.verifyParentPin('0001');
    expect(fifth.success, isFalse);
    expect(fifth.lockSeconds, greaterThan(0));
    final blocked = await controller.verifyParentPin('2580');
    expect(blocked.success, isFalse);
    expect(blocked.message, contains('秒后'));

    now = now.add(const Duration(minutes: 1, seconds: 1));
    final ok = await controller.verifyParentPin('2580');
    expect(ok.success, isTrue);
    expect(controller.parentUnlocked, isTrue);

    controller.lockParent();
    final wrongPin = await controller.verifyParentPin('1357');
    expect(wrongPin.success, isFalse);
    expect(await controller.setUpParentPin('2468'), contains('先解锁'));
  });

  test('首孩 PIN 建立、多孩切换与资料编辑、逐孩删除及清空家庭', () async {
    await createFirst();
    final firstId = controller.child!.id;
    await controller.addOutdoorLog(
      occurredOn: '2026-10-18',
      minutes: 20,
      scene: '公园',
    );

    final secondError = await controller.createChild(
      nickname: '小禾',
      birthYear: 2021,
      birthMonth: 6,
      consentAccepted: true,
    );
    expect(secondError, isNull);
    expect(controller.children, hasLength(2));
    expect(controller.child!.nickname, '小禾');
    final secondId = controller.child!.id;

    expect(await controller.switchChild(firstId), isNull);
    expect(controller.child!.id, firstId);
    expect(controller.outdoorLogs, hasLength(1));

    expect(
      await controller.updateChildProfile(
        childId: firstId,
        nickname: '小满满',
        birthYear: 2018,
        birthMonth: 4,
      ),
      isNull,
    );
    expect(controller.child!.nickname, '小满满');
    expect(controller.child!.birthMonth, 4);

    controller.lockParent();
    expect(controller.switchChild(secondId), throwsA(isA<FormatException>()));
    expect(controller.deleteCurrentChild(), throwsA(isA<FormatException>()));

    await controller.verifyParentPin('2580');
    await controller.deleteCurrentChild();
    expect(controller.children, hasLength(1));
    expect(controller.child!.id, secondId);
    expect(controller.hasParentPin, isTrue);
    expect(
      Directory(p.join(archive.root.path, 'children', firstId)).existsSync(),
      isFalse,
    );

    await controller.addOutdoorLog(
      occurredOn: '2026-10-18',
      minutes: 15,
      scene: '小区',
    );
    await controller.deleteAllFamilyData();
    expect(controller.needsOnboarding, isTrue);
    expect(controller.child, isNull);
    expect(controller.children, isEmpty);
    expect(controller.hasParentPin, isFalse);
    expect(await store.children(), isEmpty);
    expect(await store.readMeta('parent_pin_v1'), isNull);
    final childrenDir = Directory(p.join(archive.root.path, 'children'));
    expect(await childrenDir.exists(), isFalse);
  });

  test('家庭备份包含全部孩子与附件、不含 PIN，恢复覆盖本机并可拒绝坏文件', () async {
    await createFirst();
    final firstId = controller.child!.id;
    await controller.addOutdoorLog(
      occurredOn: '2026-10-17',
      minutes: 35,
      scene: '公园',
      note: '抛接球和追逐',
    );
    final started = await controller.startActivity(
      controller.catalog.forBand(AgeBand.age6to8).first,
      level: SessionLevel.base,
      cueMode: CueMode.listen,
      withFamily: false,
    );
    await controller.finishActive(completed: true, mood: Mood.happy);
    await controller.saveVisitRecord(
      visitDate: '2026-10-16',
      institution: '示例儿童保健院',
      clinician: '医生',
      sourceType: '家长记录',
      summary: '家长记录：咨询日常户外活动安排。',
      reviewed: true,
    );
    final visitId = controller.visits.single.id;
    final source = File(p.join(root.path, 'report.pdf'));
    final attachmentBytes = utf8.encode('%PDF-1.4 p0 backup');
    await source.writeAsBytes(attachmentBytes);
    await controller.addVisitAttachment(
      visitId: visitId,
      source: source,
      originalName: 'report.pdf',
    );
    final attachment = controller.attachments[visitId]!.single;
    final stored = File(
      p.join(
        archive.root.path,
        'children',
        firstId,
        'visits',
        visitId,
        attachment.fileName,
      ),
    );
    expect(await stored.exists(), isTrue);

    expect(
      await controller.createChild(
        nickname: '小禾',
        birthYear: 2020,
        birthMonth: 2,
        consentAccepted: true,
      ),
      isNull,
    );
    final secondId = controller.child!.id;
    final backup = await controller.exportFamilyBackup();
    final backupText = await backup.readAsString();
    final envelope = jsonDecode(backupText) as Map<String, dynamic>;
    expect(envelope['format'], 'kidsfit-family-backup');
    expect(envelope['schemaVersion'], 1);
    expect((envelope['attachments'] as List<dynamic>), hasLength(1));
    expect((envelope['data']['children'] as List<dynamic>), hasLength(2));
    expect(backupText.contains('parent_pin'), isFalse);
    expect(backupText, contains(firstId));

    // 破坏本机：删除附件、添加多余记录并切到另一个孩子，再由备份恢复。
    await controller.switchChild(firstId);
    await controller.removeVisitAttachment(attachment);
    expect(await stored.exists(), isFalse);
    await controller.addOutdoorLog(
      occurredOn: '2026-10-18',
      minutes: 99,
      scene: '本机新增',
    );
    expect(controller.outdoorLogs, hasLength(2));

    await controller.importFamilyBackup(backup);
    expect(controller.children, hasLength(2));
    expect(controller.child!.id, firstId);
    expect(controller.parentUnlocked, isTrue);
    expect(controller.outdoorLogs, hasLength(1));
    expect(controller.outdoorLogs.single.minutes, 35);
    expect(controller.sessions, hasLength(1));
    expect(controller.sessions.single.id, started.id);
    expect(controller.visits, hasLength(1));
    expect(controller.attachments[visitId], hasLength(1));
    expect(await stored.readAsBytes(), attachmentBytes);
    expect(
      controller.children.map((item) => item.id),
      containsAll([firstId, secondId]),
    );

    final bad = File(p.join(root.path, 'broken.kidsfit'));
    await bad.writeAsString('{not a backup');
    final failure = await controller
        .importFamilyBackup(bad)
        .then<Object?>((_) => null, onError: (Object error) => error);
    expect(failure, isA<FormatException>());
    expect(controller.children, hasLength(2));
    expect(controller.outdoorLogs.single.minutes, 35);
    expect(controller.child!.id, firstId);

    await controller.withdrawConsent();
    expect(controller.exportFamilyBackup(), throwsA(isA<FormatException>()));
    await controller.acceptConsent();
    final again = await controller.exportFamilyBackup();
    expect(await again.exists(), isTrue);
  });
}
