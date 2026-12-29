import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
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
  final now = DateTime(2026, 3, 15, 10, 30);

  setUp(() async {
    root = await Directory.systemTemp.createTemp('kidsfit-core-test-');
    store = await KidsFitStore.open(
      path: p.join(root.path, 'kidsfit-test.db'),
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

  Future<void> createChild() async {
    final error = await controller.createChild(
      nickname: '小满',
      birthYear: 2018,
      birthMonth: 1,
      consentAccepted: true,
      parentPin: '2580',
    );
    expect(error, isNull);
    expect(controller.child, isNotNull);
    expect(controller.hasActiveConsent, isTrue);
  }

  test('首次打开要求建档，未同意时不能建立档案', () async {
    expect(controller.ready, isTrue);
    expect(controller.needsOnboarding, isTrue);
    expect(controller.child, isNull);

    final error = await controller.createChild(
      nickname: '小满',
      birthYear: 2018,
      birthMonth: 1,
      consentAccepted: false,
    );

    expect(error, contains('监护人'));
    expect(controller.child, isNull);
    expect(await store.children(), isEmpty);
    expect(controller.hasActiveConsent, isFalse);
  });

  test('3–12 岁以外与空昵称不建档', () async {
    final tooYoung = await controller.createChild(
      nickname: '小芽',
      birthYear: 2024,
      birthMonth: 1,
      consentAccepted: true,
      parentPin: '2580',
    );
    final tooOld = await controller.createChild(
      nickname: '大孩子',
      birthYear: 2010,
      birthMonth: 1,
      consentAccepted: true,
      parentPin: '2580',
    );
    final noName = await controller.createChild(
      nickname: '   ',
      birthYear: 2018,
      birthMonth: 1,
      consentAccepted: true,
    );

    expect(tooYoung, contains('3'));
    expect(tooOld, contains('3'));
    expect(noName, contains('昵称'));
    expect(await store.children(), isEmpty);
  });

  test('完成一次练习后进入报告，并保留降低难度与暂停状态', () async {
    await createChild();
    final activity = controller.catalog
        .forBand(AgeBand.age6to8)
        .firstWhere((item) => item.canSolo && item.canWithFamily);

    final started = await controller.startActivity(
      activity,
      level: SessionLevel.base,
      cueMode: CueMode.listen,
      withFamily: false,
    );
    await controller.updateActiveProgress(
      durationSeconds: 60,
      stepIndex: 1,
      paused: true,
      level: SessionLevel.lower,
    );
    await controller.persistActive();
    expect(controller.activeSession?.paused, isTrue);
    expect(controller.activeSession?.stepIndex, 1);
    expect(controller.activeSession?.level, SessionLevel.lower);

    await controller.finishActive(completed: true, mood: Mood.happy);

    expect(controller.activeSession, isNull);
    expect(controller.sessions, hasLength(1));
    final saved = controller.sessions.single;
    expect(saved.id, started.id);
    expect(saved.completed, isTrue);
    expect(saved.durationSeconds, 60);
    expect(saved.mood, Mood.happy);
    expect(saved.stepIndex, 1);
    expect(saved.level, SessionLevel.lower);
    expect(saved.paused, isTrue);
    expect(saved.endedAt, now);

    final report = controller.report(rangeDays: 7);
    expect(report.completedSessions, 1);
    expect(report.totalMinutes, 1);
    expect(report.activeDays, 1);
    expect(report.moodCounts[Mood.happy], 1);
  });

  test('户外记录计入报告且可删除', () async {
    await createChild();
    await controller.addOutdoorLog(
      occurredOn: '2026-03-14',
      minutes: 45,
      scene: '公园',
      note: '散步和追泡泡',
    );
    await controller.addOutdoorLog(
      occurredOn: '2026-03-15',
      minutes: 30,
      scene: '小区',
    );

    expect(controller.report(rangeDays: 7).outdoorMinutes, 75);
    expect(controller.report(rangeDays: 1).outdoorMinutes, 30);

    final id = controller.outdoorLogs
        .firstWhere((log) => log.occurredOn == '2026-03-14')
        .id;
    await controller.deleteOutdoorLog(id);
    expect(controller.outdoorLogs, hasLength(1));
    expect(controller.report(rangeDays: 7).outdoorMinutes, 30);

    expect(
      () => controller.addOutdoorLog(
        occurredOn: '2026-03-15',
        minutes: 0,
        scene: '小区',
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('就诊记录、私有附件与本地导出可闭环，删除就诊会清理附件', () async {
    await createChild();
    final childId = controller.child!.id;
    await controller.saveVisitRecord(
      visitDate: '2026-03-14',
      institution: '示例儿童医院',
      clinician: '医生',
      sourceType: '家长记录',
      summary: '家长记录：本次仅咨询日常活动安排。',
      reviewed: true,
    );
    expect(controller.visits, hasLength(1));
    final visitId = controller.visits.single.id;

    final source = File(p.join(root.path, 'report.pdf'));
    final bytes = utf8.encode('%PDF-1.4 kidsfit test');
    await source.writeAsBytes(bytes);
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
        childId,
        'visits',
        visitId,
        attachment.fileName,
      ),
    );
    expect(attachment.sha256, sha256.convert(bytes).toString());
    expect(await stored.exists(), isTrue);
    expect(await stored.readAsBytes(), bytes);

    final exported = await controller.exportSnapshot();
    final payload =
        jsonDecode(await exported.readAsString()) as Map<String, dynamic>;
    expect(payload['schemaVersion'], 1);
    expect(payload['profile']['id'], childId);
    expect(payload['visits'], hasLength(1));
    final exportedVisit =
        (payload['visits'] as List<dynamic>).single as Map<String, dynamic>;
    expect(exportedVisit['attachments'], hasLength(1));
    expect(
      (payload as Map<String, Object?>).containsKey('attachmentBytes'),
      isFalse,
    );

    await controller.removeVisitAttachment(attachment);
    expect(controller.attachments[visitId], isEmpty);
    expect(await stored.exists(), isFalse);

    await controller.addVisitAttachment(
      visitId: visitId,
      source: source,
      originalName: 'report.pdf',
    );
    await controller.deleteVisitRecord(visitId);
    expect(controller.visits, isEmpty);
    final visitDir = Directory(
      p.join(archive.root.path, 'children', childId, 'visits', visitId),
    );
    expect(await visitDir.exists(), isFalse);

    final rejected = File(p.join(root.path, 'bad.exe'));
    await rejected.writeAsBytes([1, 2, 3]);
    final invalid = await controller
        .saveVisitRecord(
          visitDate: '2026-03-14',
          institution: '',
          clinician: '',
          sourceType: '',
          summary: ' ',
          reviewed: false,
        )
        .then<Object?>((_) => null, onError: (Object error) => error);
    expect(invalid, isA<FormatException>());

    final orphan = File(p.join(root.path, 'orphan.pdf'));
    await orphan.writeAsBytes([1, 2, 3]);
    final rejectedAdd = await controller
        .addVisitAttachment(
          visitId: 'missing-visit',
          source: orphan,
          originalName: 'orphan.exe',
        )
        .then<Object?>((_) => null, onError: (Object error) => error);
    expect(rejectedAdd, isA<FormatException>());
    expect(rejectedAdd.toString(), contains('PDF'));
  });

  test('撤回同意阻止新增与导出，重新同意后恢复；删除档案清理数据与文件', () async {
    await createChild();
    final childId = controller.child!.id;
    final childDir = Directory(p.join(archive.root.path, 'children', childId));
    await controller.addOutdoorLog(
      occurredOn: '2026-03-15',
      minutes: 20,
      scene: '公园',
    );
    await controller.acceptConsent();

    await controller.withdrawConsent();
    expect(controller.hasActiveConsent, isFalse);
    expect(controller.outdoorLogs, hasLength(1));
    expect(
      () => controller.addOutdoorLog(
        occurredOn: '2026-03-15',
        minutes: 20,
        scene: '公园',
      ),
      throwsA(isA<FormatException>()),
    );
    expect(() => controller.exportSnapshot(), throwsA(isA<FormatException>()));
    expect(controller.child, isNotNull);

    await controller.acceptConsent();
    expect(controller.hasActiveConsent, isTrue);
    final exported = await controller.exportSnapshot();
    expect(await exported.exists(), isTrue);
    expect(await childDir.exists(), isTrue);

    await controller.deleteCurrentChild();
    expect(controller.child, isNull);
    expect(controller.sessions, isEmpty);
    expect(controller.outdoorLogs, isEmpty);
    expect(controller.visits, isEmpty);
    expect(controller.needsOnboarding, isTrue);
    expect(await store.children(), isEmpty);
    expect(await store.sessionsFor(childId), isEmpty);
    expect(await childDir.exists(), isFalse);
  });
}
