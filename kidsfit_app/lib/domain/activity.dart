import 'dart:convert';

import 'models.dart';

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
  });

  final int schemaVersion;
  final String packVersion;
  final String reviewStatus;
  final String reviewer;
  final String reviewDate;
  final String validUntil;
  final String note;
  final List<Activity> activities;

  Activity byId(String id) =>
      activities.firstWhere((activity) => activity.id == id);

  List<Activity> forBand(AgeBand band) => activities
      .where((activity) => activity.ageBand == band)
      .toList(growable: false);

  static ActivityCatalog fromJsonString(String source) {
    final root = jsonDecode(source) as Map<String, dynamic>;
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
    );
  }
}
