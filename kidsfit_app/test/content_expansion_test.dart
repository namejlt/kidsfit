import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kidsfit/domain/activity.dart';
import 'package:kidsfit/domain/models.dart';

void main() {
  late Map<String, dynamic> root;
  late List<Activity> activities;

  setUpAll(() {
    final raw = File('assets/content/activities.json').readAsStringSync();
    root = jsonDecode(raw) as Map<String, dynamic>;
    activities = ActivityCatalog.fromJsonString(raw).activities;
  });

  test('动作扩充到 54 个、8 个分类、每个年龄段 18 个', () {
    expect(root['packVersion'], '2027-01-01.1');
    expect(root['reviewStatus'], 'owner_approved');
    expect(activities, hasLength(54));
    expect(activities.map((item) => item.id).toSet(), hasLength(54));
    expect(activities.map((item) => item.title).toSet(), hasLength(54));
    expect(
      activities.every((item) => item.status == 'owner_approved'),
      isTrue,
      reason: '项目负责人确认不能被显示成专业团队或临床已审核',
    );

    final categories = (root['categories'] as List)
        .cast<Map<String, dynamic>>();
    expect(categories, hasLength(8));
    expect(categories.map((item) => item['id']).toSet(), {
      'balance',
      'locomotion',
      'manipulation',
      'rhythm',
      'reaction',
      'strength',
      'mobility',
      'together',
    });
    for (final band in AgeBand.values) {
      expect(
        activities.where((item) => item.ageBand == band),
        hasLength(18),
        reason: '${band.label} 应有 18 个动作',
      );
    }
  });

  test('八个分类在每个年龄段都有动作，且标签与分类表一致', () {
    final labels = {
      for (final item in (root['categories'] as List))
        item['id'] as String: item['label'] as String,
    };
    for (final band in AgeBand.values) {
      final ids = activities
          .where((item) => item.ageBand == band)
          .map((item) => item.categoryId)
          .toSet();
      expect(ids, labels.keys.toSet(), reason: '${band.label} 应覆盖全部 8 类');
    }
    for (final activity in activities) {
      expect(activity.categoryLabel, labels[activity.categoryId]);
    }
  });

  test('新动作都有可执行的步骤、安全边界、替代器材与可追溯依据', () {
    final old = <String>{
      for (var i = 1; i <= 30; i++) 'KF-CO-${i.toString().padLeft(2, '0')}',
    };
    final added = activities.where((item) => !old.contains(item.id)).toList();
    expect(added, hasLength(24));
    for (final activity in added) {
      expect(activity.title.trim(), isNotEmpty);
      expect(activity.ageBand.label, isNotEmpty);
      expect(
        activity.steps.length,
        greaterThanOrEqualTo(3),
        reason: activity.title,
      );
      expect(
        activity.howToPlay.length,
        greaterThan(15),
        reason: activity.title,
      );
      expect(activity.lowerStep.length, greaterThan(8), reason: activity.title);
      expect(
        activity.progressStep.length,
        greaterThan(8),
        reason: activity.title,
      );
      expect(activity.safety.length, greaterThan(20), reason: activity.title);
      expect(activity.stopConditions, contains('立即停止'), reason: activity.title);
      expect(activity.equipmentAlternative, isNotEmpty, reason: activity.title);
      expect(activity.evidenceLabel, isNotEmpty, reason: activity.title);
      expect(activity.designLabel, isNotEmpty, reason: activity.title);
      expect(activity.evidenceBoundary, isNotEmpty, reason: activity.title);
      expect(
        activity.sourceRefs.length,
        greaterThanOrEqualTo(2),
        reason: activity.title,
      );
      expect(
        activity.sourceRefs.every((ref) => ref.contains('https://')),
        isTrue,
        reason: '${activity.title} 的依据应带可追溯链接',
      );
      expect(activity.canSolo || activity.canWithFamily, isTrue);
      expect(activity.requiresJump && activity.safety.isEmpty, isFalse);
    }
    // 成人辅助类动作不能静默当作孩子可以独立做。
    expect(
      added.where((item) => !item.canSolo).map((item) => item.id).toSet(),
      {'KF-CO-38', 'KF-CO-46', 'KF-CO-54'},
    );
    // 跳跃动作必须显式标示，便于后续按场地/年龄筛选。
    expect(
      activities
          .where((item) => item.requiresJump)
          .map((item) => item.id)
          .toSet(),
      {'KF-CO-22', 'KF-CO-48'},
    );
  });

  test('动作库不承诺疗效，明确不是医疗或康复处方', () {
    final note = root['note'] as String;
    expect(note, contains('不能替代医疗评估或治疗'));
    expect(note, contains('不代表对每个自编游戏的单项疗效验证'));
    for (final activity in activities) {
      expect(activity.reviewNote, isNotEmpty);
      expect(activity.evidenceBoundary, isNotEmpty);
      if (activity.id.compareTo('KF-CO-31') >= 0) {
        expect(activity.reviewNote, contains('不等同于具名'));
      }
    }
  });

  test('新增动作不把一般指南夸大为综述或单项疗效，并修正年龄与来源', () {
    final byId = {for (final item in activities) item.id: item};
    final added = byId.values.where(
      (item) => int.parse(item.id.substring(6)) >= 31,
    );
    // 独立证据核查指出这些条目只有指南/教学标准，没有具体系统综述。
    for (final activity in added) {
      expect(
        activity.evidenceLabel,
        isNot(contains('综述')),
        reason: '${activity.id} 没有可核实的综述书目',
      );
    }
    expect(
      added
          .where((item) => item.evidenceLabel == '指南/教学标准间接支持（非单项疗效验证）')
          .map((item) => item.id)
          .toSet(),
      {
        'KF-CO-31',
        'KF-CO-32',
        'KF-CO-33',
        'KF-CO-39',
        'KF-CO-40',
        'KF-CO-41',
        'KF-CO-47',
        'KF-CO-48',
        'KF-CO-49',
        'KF-CO-51',
      },
    );
    const who2020 = 'https://www.who.int/publications/i/item/9789240015128';
    const who2019 = 'https://www.who.int/publications/i/item/9789241550536';
    const nhsCurrent =
        'https://www.nhs.uk/live-well/exercise/physical-activity-guidelines-children-and-young-people/';
    const nhsUnderFive =
        'https://www.nhs.uk/live-well/exercise/physical-activity-guidelines-children-under-five-years/';
    for (final activity in added) {
      expect(
        activity.sourceRefs.any(
          (ref) => ref.contains('guidelines-for-children'),
        ),
        isFalse,
        reason: '${activity.id} 不应保留失效的 NHS 旧地址',
      );
    }
    for (final id in [
      'KF-CO-31',
      'KF-CO-32',
      'KF-CO-34',
      'KF-CO-35',
      'KF-CO-38',
    ]) {
      final refs = byId[id]!.sourceRefs.join(' ');
      expect(refs, contains(who2019), reason: '$id 覆盖 3–4 岁');
      expect(refs, isNot(contains(who2020)), reason: '$id 不应把 WHO 2020 当幼儿依据');
    }
    expect(byId['KF-CO-37']!.sourceRefs.join(' '), contains(nhsUnderFive));
    for (final id in ['KF-CO-45', 'KF-CO-53']) {
      expect(byId[id]!.sourceRefs.join(' '), contains(nhsCurrent));
    }
    expect(
      byId['KF-CO-36']!.evidenceBoundary,
      allOf(
        contains('WHO（5–17 岁）'),
        contains('HHS（6–17 岁）'),
        contains('尚无单独的每周抗阻剂量标准'),
      ),
    );
    expect(byId['KF-CO-36']!.evidenceLabel, '经验性设计（直接证据不足）');
    expect(
      byId['KF-CO-31']!.evidenceBoundary,
      allOf(contains('WHO 2019'), contains('SHAPE America'), contains('不是单脚站')),
    );
    expect(byId['KF-CO-53']!.evidenceBoundary, contains('未推荐本呼吸游戏'));
  });
}
