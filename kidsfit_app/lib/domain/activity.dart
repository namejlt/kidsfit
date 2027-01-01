import 'dart:convert';

import 'models.dart';

/// 运动类别是给孩子看的“今天想怎么动”，FMS 标签仍保留用于计划平衡。
class ActivityCategory {
  const ActivityCategory({
    required this.id,
    required this.label,
    required this.description,
    required this.icon,
  });

  final String id;
  final String label;
  final String description;
  final String icon;

  factory ActivityCategory.fromJson(Map<String, Object?> json) =>
      ActivityCategory(
        id: json['id'] as String,
        label: json['label'] as String,
        description: json['description'] as String,
        icon: json['icon'] as String,
      );
}

const kDefaultActivityCategories = <ActivityCategory>[
  ActivityCategory(
    id: 'balance',
    label: '平衡与稳定',
    description: '在稳稳的身体上，练习重心和身体控制。',
    icon: 'balance',
  ),
  ActivityCategory(
    id: 'locomotion',
    label: '移动与协调',
    description: '走、跑、爬、跳，让身体移动到想去的地方。',
    icon: 'directions_walk',
  ),
  ActivityCategory(
    id: 'manipulation',
    label: '操控与手眼',
    description: '滚、拍、抛、接，练习手脚和眼睛一起工作。',
    icon: 'sports_handball',
  ),
  ActivityCategory(
    id: 'rhythm',
    label: '节奏与律动',
    description: '跟着节拍变换动作，感受身体的韵律。',
    icon: 'music_note',
  ),
  ActivityCategory(
    id: 'reaction',
    label: '反应与变向',
    description: '听信号、看示范，稳稳地停住或换方向。',
    icon: 'bolt',
  ),
  ActivityCategory(
    id: 'strength',
    label: '力量与耐力',
    description: '用自身体重做温和的抗阻和耐力练习。',
    icon: 'fitness_center',
  ),
  ActivityCategory(
    id: 'mobility',
    label: '柔韧与放松',
    description: '在舒服的范围内伸展、呼吸和慢下来。',
    icon: 'self_improvement',
  ),
  ActivityCategory(
    id: 'together',
    label: '亲子合作',
    description: '和家长一起配合完成的小挑战。',
    icon: 'family_restroom',
  ),
];

ActivityCategory activityCategoryById(String id) =>
    kDefaultActivityCategories.firstWhere(
      (category) => category.id == id,
      orElse: () => kDefaultActivityCategories[1],
    );

class Activity {
  const Activity({
    required this.id,
    required this.version,
    required this.status,
    required this.title,
    required this.ageBand,
    required this.estimatedMinutes,
    required this.icon,
    required this.primaryCoordination,
    required this.secondaryCoordination,
    required this.fmsTags,
    required this.equipment,
    required this.equipmentAlternative,
    required this.skipReason,
    required this.lengthMeters,
    required this.widthMeters,
    required this.soundLevel,
    required this.screenRequired,
    required this.requiresJump,
    required this.howToPlay,
    required this.steps,
    required this.lowerStep,
    required this.progressStep,
    required this.safety,
    required this.stopConditions,
    required this.evidenceLabel,
    required this.designLabel,
    required this.evidenceBoundary,
    required this.canSolo,
    required this.canWithFamily,
    required this.sourceRefs,
    required this.reviewNote,
    required this.materialsLicense,
    this.categoryId = 'locomotion',
    this.categoryLabel = '移动与协调',
  });

  final String id;
  final int version;
  final String status;
  final String title;
  final AgeBand ageBand;
  final int estimatedMinutes;
  final String icon;
  final String primaryCoordination;
  final List<String> secondaryCoordination;
  final List<FmsDomain> fmsTags;
  final List<String> equipment;
  final String equipmentAlternative;
  final String? skipReason;
  final int? lengthMeters;
  final int? widthMeters;
  final String soundLevel;
  final bool screenRequired;
  final bool requiresJump;
  final String howToPlay;
  final List<String> steps;
  final String lowerStep;
  final String progressStep;
  final String safety;
  final String stopConditions;
  final String evidenceLabel;
  final String designLabel;
  final String evidenceBoundary;
  final bool canSolo;
  final bool canWithFamily;
  final List<String> sourceRefs;
  final String reviewNote;
  final String materialsLicense;
  final String categoryId;
  final String categoryLabel;

  FmsDomain get primaryFms => fmsTags.first;

  String get spaceLabel {
    if (lengthMeters != null && widthMeters != null) {
      return '$lengthMeters×$widthMeters 米';
    }
    return '按安全说明准备空间';
  }

  String get equipmentLabel => equipment.join('、');

  int? get areaSquareMeters => lengthMeters != null && widthMeters != null
      ? lengthMeters! * widthMeters!
      : null;

  String instructionFor(SessionLevel level) => switch (level) {
    SessionLevel.lower => lowerStep,
    SessionLevel.base => howToPlay,
    SessionLevel.challenge => progressStep,
  };

  String levelTip(SessionLevel level) => switch (level) {
    SessionLevel.lower => '把难度调低一点，舒服地参与。',
    SessionLevel.base => '按原版玩法慢慢试。',
    SessionLevel.challenge => '想多试一步时再选，不必勉强。',
  };

  factory Activity.fromJson(Map<String, Object?> json) {
    final rawTags = (json['fmsTags'] as List<dynamic>).cast<String>();
    final categoryId = json['categoryId'] as String? ?? 'locomotion';
    return Activity(
      id: json['id'] as String,
      version: json['version'] as int,
      status: json['status'] as String,
      title: json['title'] as String,
      ageBand: AgeBand.fromId(json['ageBand'] as String),
      estimatedMinutes: json['estimatedMinutes'] as int,
      icon: json['icon'] as String,
      primaryCoordination: json['primaryCoordination'] as String,
      secondaryCoordination: (json['secondaryCoordination'] as List<dynamic>)
          .cast<String>(),
      fmsTags: rawTags.map(FmsDomain.fromId).toList(growable: false),
      equipment: (json['equipment'] as List<dynamic>).cast<String>(),
      equipmentAlternative: json['equipmentAlternative'] as String,
      skipReason: json['skipReason'] as String?,
      lengthMeters: json['lengthMeters'] as int?,
      widthMeters: json['widthMeters'] as int?,
      soundLevel: json['soundLevel'] as String,
      screenRequired: json['screenRequired'] as bool,
      requiresJump: json['requiresJump'] as bool? ?? false,
      howToPlay: json['howToPlay'] as String,
      steps: (json['steps'] as List<dynamic>).cast<String>(),
      lowerStep: json['lowerStep'] as String,
      progressStep: json['progressStep'] as String,
      safety: json['safety'] as String,
      stopConditions: json['stopConditions'] as String,
      evidenceLabel: json['evidenceLabel'] as String,
      designLabel: json['designLabel'] as String,
      evidenceBoundary: json['evidenceBoundary'] as String,
      canSolo: json['canSolo'] as bool,
      canWithFamily: json['canWithFamily'] as bool,
      sourceRefs: (json['sourceRefs'] as List<dynamic>).cast<String>(),
      reviewNote: json['reviewNote'] as String,
      materialsLicense: json['materialsLicense'] as String,
      categoryId: categoryId,
      categoryLabel:
          json['categoryLabel'] as String? ??
          activityCategoryById(categoryId).label,
    );
  }
}

class ActivityCatalog {
  ActivityCatalog({
    required this.schemaVersion,
    required this.packVersion,
    required this.reviewStatus,
    required this.reviewer,
    required this.reviewDate,
    required this.validUntil,
    required this.note,
    required this.activities,
    this.categories = kDefaultActivityCategories,
  });

  final int schemaVersion;
  final String packVersion;
  final String reviewStatus;
  final String reviewer;
  final String reviewDate;
  final String validUntil;
  final String note;
  final List<Activity> activities;
  final List<ActivityCategory> categories;

  Activity byId(String id) =>
      activities.firstWhere((activity) => activity.id == id);

  List<Activity> forBand(AgeBand band) => activities
      .where((activity) => activity.ageBand == band)
      .toList(growable: false);

  ActivityCategory category(String id) => categories.firstWhere(
    (category) => category.id == id,
    orElse: () => activityCategoryById(id),
  );

  static ActivityCatalog fromJsonString(String source) {
    final root = jsonDecode(source) as Map<String, dynamic>;
    final rawCategories = root['categories'] as List<dynamic>?;
    return ActivityCatalog(
      schemaVersion: root['schemaVersion'] as int,
      packVersion: root['packVersion'] as String,
      reviewStatus: root['reviewStatus'] as String,
      reviewer: root['reviewer'] as String,
      reviewDate: root['reviewDate'] as String,
      validUntil: root['validUntil'] as String,
      note: root['note'] as String,
      activities: (root['activities'] as List<dynamic>)
          .map((item) => Activity.fromJson(item as Map<String, Object?>))
          .toList(growable: false),
      categories: rawCategories == null
          ? kDefaultActivityCategories
          : rawCategories
                .map(
                  (item) =>
                      ActivityCategory.fromJson(item as Map<String, Object?>),
                )
                .toList(growable: false),
    );
  }
}
