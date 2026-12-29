import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../domain/models.dart';
import '../domain/plan_engine.dart';
import 'local_archive.dart';

class FamilyBackupAttachment {
  const FamilyBackupAttachment({
    required this.path,
    required this.sha256Hex,
    required this.bytes,
  });

  final String path;
  final String sha256Hex;
  final List<int> bytes;
}

class FamilyBackupPayload {
  const FamilyBackupPayload({required this.data, required this.attachments});

  final Map<String, Object?> data;
  final List<FamilyBackupAttachment> attachments;
}

/// A self-contained, single-file `.kidsfit` backup. It is intentionally a JSON
/// envelope with base64 attachments so no extra archive dependency is needed.
/// It is NOT encrypted; the UI tells parents to treat the file as sensitive.
class FamilyBackupCodec {
  FamilyBackupCodec(this.archive);

  static const format = 'kidsfit-family-backup';
  static const schemaVersion = 1;
  static const maxBackupBytes = 64 * 1024 * 1024;
  static const maxAttachmentTotalBytes = 40 * 1024 * 1024;
  static const maxAttachmentCount = 100;
  static const maxChildren = 20;
  static const maxRows = 200000;

  final ArchiveService archive;
  final _safeId = RegExp(r'^[A-Za-z0-9_-]{1,96}$');
  final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  final _sha = RegExp(r'^[a-f0-9]{64}$');

  Future<File> exportFamily({
    required Map<String, Object?> data,
    required String catalogVersion,
    required DateTime exportedAt,
    String? destinationPath,
  }) async {
    final checks = validateData(data);
    if (checks.isNotEmpty) {
      throw FormatException('当前本地数据未通过导出校验：${checks.first}');
    }
    final attachments = <Map<String, Object?>>[];
    var attachmentBytes = 0;
    for (final row in _rows(data, 'visit_attachments')) {
      final visit = _rows(
        data,
        'visits',
      ).firstWhere((item) => item['id'] == row['visit_id']);
      final childId = visit['child_id'] as String;
      final visitId = visit['id'] as String;
      final fileName = row['file_name'] as String;
      final relative = 'children/$childId/visits/$visitId/$fileName';
      final file = File(p.join(archive.root.path, relative));
      if (!await file.exists()) {
        throw FormatException(
          '附件原文件缺失，无法完整导出：${row['original_name'] ?? fileName}',
        );
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.length > ArchiveService.maxAttachmentBytes) {
        throw FormatException(
          '附件大小异常，无法导出：${row['original_name'] ?? fileName}',
        );
      }
      attachmentBytes += bytes.length;
      if (attachmentBytes > maxAttachmentTotalBytes) {
        throw const FormatException(
          '附件合计超过 40 MB，当前版本无法生成备份；请先导出原始资料并减少应用内附件后重试。',
        );
      }
      final digest = sha256.convert(bytes).toString();
      if (digest != row['sha256']) {
        throw FormatException(
          '附件校验值与本地文件不一致：${row['original_name'] ?? fileName}',
        );
      }
      attachments.add({
        'path': relative,
        'sha256': digest,
        'size': bytes.length,
        'base64': base64Encode(bytes),
      });
    }
    final envelope = <String, Object?>{
      'format': format,
      'schemaVersion': schemaVersion,
      'createdAt': exportedAt.toUtc().toIso8601String(),
      'catalogVersion': catalogVersion,
      'payloadSha256': sha256
          .convert(utf8.encode(_canonicalJson(data)))
          .toString(),
      'attachments': attachments,
      'data': data,
    };
    final encoded = utf8.encode(jsonEncode(envelope));
    if (encoded.length > maxBackupBytes) {
      throw const FormatException('备份文件将超过 64 MB；请先另存原始照片/PDF 并减少应用内附件后重试。');
    }
    final stamp = _timestampCompact(exportedAt);
    final desired = destinationPath?.trim();
    final target = desired == null || desired.isEmpty
        ? File(
            p.join(
              archive.root.path,
              'exports',
              'kidsfit-family-$stamp.kidsfit',
            ),
          )
        : File(
            desired.toLowerCase().endsWith('.kidsfit')
                ? desired
                : '$desired.kidsfit',
          );
    await target.parent.create(recursive: true);
    await target.writeAsBytes(encoded, flush: true);
    return target;
  }

  Future<FamilyBackupPayload> readFamily(File source) async {
    if (!await source.exists()) throw const FormatException('找不到所选备份文件。');
    final length = await source.length();
    if (length <= 0) throw const FormatException('备份文件为空。');
    if (length > maxBackupBytes) {
      throw const FormatException('备份文件超过 64 MB，当前版本无法读取。');
    }
    final bytes = await source.readAsBytes();
    Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } on Object catch (error) {
      throw FormatException('不是有效的 .kidsfit 备份文件（$error）。');
    }
    final envelope = _map(decoded, '备份文件');
    if (envelope['format'] != format) {
      throw const FormatException('备份格式标识不匹配，请选择路小动导出的 .kidsfit 文件。');
    }
    if (envelope['schemaVersion'] != schemaVersion) {
      throw FormatException(
        '不支持的备份版本：${envelope['schemaVersion']}；当前只支持版本 $schemaVersion。',
      );
    }
    final createdAt = _parseTime(envelope['createdAt'], '备份创建时间');
    if (createdAt.isAfter(
      DateTime.now().toUtc().add(const Duration(days: 2)),
    )) {
      throw const FormatException('备份创建时间异常，已拒绝导入。');
    }
    if (envelope['catalogVersion'] is! String) {
      throw const FormatException('备份缺少内容版本。');
    }
    final data = _map(envelope['data'], '备份数据');
    final payloadHash = envelope['payloadSha256'];
    if (payloadHash is! String || !_sha.hasMatch(payloadHash)) {
      throw const FormatException('备份缺少有效的数据校验值。');
    }
    final actualHash = sha256
        .convert(utf8.encode(_canonicalJson(data)))
        .toString();
    if (actualHash != payloadHash) {
      throw const FormatException('备份数据校验失败，文件可能损坏或被改动。');
    }
    final checks = validateData(data);
    if (checks.isNotEmpty) throw FormatException('备份内容未通过校验：${checks.first}');

    final rawAttachments = envelope['attachments'];
    if (rawAttachments is! List) throw const FormatException('备份附件清单格式错误。');
    if (rawAttachments.length > maxAttachmentCount) {
      throw const FormatException('备份附件数量过多。');
    }
    final expectedPaths = _expectedAttachmentPaths(data);
    final attachments = <FamilyBackupAttachment>[];
    var total = 0;
    final seen = <String>{};
    for (final raw in rawAttachments) {
      final item = _map(raw, '附件清单');
      final path = _text(item['path'], '附件路径', 200);
      if (!_validAttachmentPath(path) ||
          !expectedPaths.contains(path) ||
          !seen.add(path)) {
        throw const FormatException('备份包含不允许或重复的附件路径。');
      }
      final declaredHash = _text(item['sha256'], '附件校验值', 64);
      if (!_sha.hasMatch(declaredHash)) {
        throw const FormatException('附件校验值格式错误。');
      }
      final size = _int(
        item['size'],
        '附件大小',
        1,
        ArchiveService.maxAttachmentBytes,
      );
      final encoded = _text(item['base64'], '附件内容', maxBackupBytes);
      List<int> content;
      try {
        content = base64Decode(encoded);
      } on Object {
        throw const FormatException('附件内容不是有效的 base64 数据。');
      }
      if (content.length != size) throw const FormatException('附件大小与清单不一致。');
      if (sha256.convert(content).toString() != declaredHash) {
        throw const FormatException('附件校验失败，文件可能损坏。');
      }
      total += content.length;
      if (total > maxAttachmentTotalBytes) {
        throw const FormatException('备份附件合计超过 40 MB，已拒绝导入。');
      }
      attachments.add(
        FamilyBackupAttachment(
          path: path,
          sha256Hex: declaredHash,
          bytes: content,
        ),
      );
    }
    if (seen.length != expectedPaths.length) {
      throw const FormatException('备份缺少清单中登记的照片/PDF 原文件，无法完整恢复。');
    }
    return FamilyBackupPayload(data: data, attachments: attachments);
  }

  /// Installs a validated backup. Database replacement runs in one transaction
  /// supplied by the controller; the previous attachments directory is restored
  /// if that callback throws.
  Future<Map<String, Object?>> restoreFamily(
    File source,
    Future<void> Function(Map<String, Object?> data) replaceData,
  ) async {
    final payload = await readFamily(source);
    final token = DateTime.now().microsecondsSinceEpoch;
    final stage = Directory(p.join(archive.root.path, '.restore-stage-$token'));
    final children = Directory(p.join(archive.root.path, 'children'));
    final previous = Directory(
      p.join(archive.root.path, '.restore-previous-$token'),
    );
    var movedPrevious = false;
    var installed = false;
    try {
      final stagedChildren = Directory(p.join(stage.path, 'children'));
      await stagedChildren.create(recursive: true);
      for (final attachment in payload.attachments) {
        final destination = File(p.join(stage.path, attachment.path));
        if (!p.isWithin(stage.path, destination.path)) {
          throw const FormatException('附件路径越界，已拒绝导入。');
        }
        await destination.parent.create(recursive: true);
        await destination.writeAsBytes(attachment.bytes, flush: true);
      }
      if (await children.exists()) {
        await children.rename(previous.path);
        movedPrevious = true;
      }
      await stagedChildren.rename(children.path);
      installed = true;
      try {
        await replaceData(payload.data);
      } catch (_) {
        if (installed && await children.exists()) {
          await children.delete(recursive: true);
          installed = false;
        }
        if (movedPrevious && await previous.exists()) {
          await previous.rename(children.path);
          movedPrevious = false;
        }
        rethrow;
      }
      if (movedPrevious && await previous.exists()) {
        await previous.delete(recursive: true);
      }
      movedPrevious = false;
      return payload.data;
    } finally {
      if (await stage.exists()) await stage.delete(recursive: true);
      // If anything failed before replacement, make a best effort to leave the
      // original family exactly as it was.
      if (movedPrevious &&
          !installed &&
          await previous.exists() &&
          !await children.exists()) {
        await previous.rename(children.path);
      }
    }
  }

  List<String> validateData(Map<String, Object?> data) {
    final issues = <String>[];
    void issue(String text) {
      if (issues.length < 80) issues.add(text);
    }

    List<Map<String, Object?>> rows(String key) {
      final raw = data[key];
      if (raw is! List) {
        issue('缺少数据表 $key。');
        return const [];
      }
      final result = <Map<String, Object?>>[];
      for (final item in raw) {
        if (item is! Map) {
          issue('$key 中存在非对象记录。');
          continue;
        }
        result.add(item.map((key, value) => MapEntry(key.toString(), value)));
      }
      return result;
    }

    const tables = <String>[
      'children',
      'settings',
      'consents',
      'sessions',
      'plan_skips',
      'daily_plans',
      'outdoor_logs',
      'visits',
      'visit_attachments',
    ];
    var total = 0;
    for (final table in tables) {
      final list = rows(table);
      total += list.length;
    }
    if (total > maxRows) {
      issue('备份记录总数超过上限。');
      return issues;
    }

    final childRows = rows('children');
    if (childRows.isEmpty) issue('备份不包含任何儿童档案。');
    if (childRows.length > maxChildren) issue('备份中的儿童档案数量超过上限。');
    final childIds = <String>{};
    for (final row in childRows) {
      try {
        final child = ChildProfile.fromMap(row);
        if (!_safeId.hasMatch(child.id)) issue('儿童档案编号格式错误。');
        if (!childIds.add(child.id)) issue('儿童档案编号重复。');
        final nickname = child.nickname.trim();
        if (nickname.isEmpty || nickname.length > 24) issue('儿童昵称长度异常。');
        if (child.avatar.length > 16) issue('儿童头像标识异常。');
        if (child.birthYear < 1900 ||
            child.birthYear > 2200 ||
            child.birthMonth < 1 ||
            child.birthMonth > 12) {
          issue('儿童出生年月无效。');
        }
      } on Object {
        issue('儿童档案字段类型错误。');
      }
    }

    final settingChildIds = <String>{};
    for (final row in rows('settings')) {
      try {
        final settings = ChildSettings.fromMap(row);
        final childId = row['child_id'];
        if (childId is! String || !childIds.contains(childId)) {
          issue('小约定引用了不存在的儿童。');
        }
        if (!settingChildIds.add(childId as String)) issue('同一个儿童存在多份小约定。');
        if (settings.dailyMinutes < 5 || settings.dailyMinutes > 30) {
          issue('小约定时长超出范围。');
        }
        if (settings.maxActivities < 1 || settings.maxActivities > 3) {
          issue('小约定活动数量超出范围。');
        }
        if (settings.restEnabled &&
            ![null, 10, 20, 30].contains(settings.restEveryMinutes)) {
          issue('休息间隔超出范围。');
        }
        if (settings.outdoorGoalMinutes != null &&
            (settings.outdoorGoalMinutes! < 0 ||
                settings.outdoorGoalMinutes! > 120)) {
          issue('户外目标超出范围。');
        }
      } on Object {
        issue('小约定字段类型错误。');
      }
    }
    for (final childId in childIds) {
      if (!settingChildIds.contains(childId)) issue('儿童缺少小约定。');
    }

    final consentIds = <int>{};
    final consentChildren = <String>{};
    for (final row in rows('consents')) {
      try {
        final consent = ConsentRecord.fromMap({
          ...row,
          'id': (row['id'] as num).toInt(),
        });
        if (!childIds.contains(consent.childId)) issue('同意记录引用了不存在的儿童。');
        if (!consentIds.add(consent.id!)) issue('同意记录编号重复。');
        if (consent.version.trim().isEmpty) issue('同意版本为空。');
        consentChildren.add(consent.childId);
      } on Object {
        issue('同意记录字段类型错误。');
      }
    }
    for (final childId in childIds) {
      if (!consentChildren.contains(childId)) issue('儿童缺少监护人同意记录。');
    }

    final sessionIds = <String>{};
    for (final row in rows('sessions')) {
      try {
        final session = SessionRecord.fromMap(row);
        if (!_safeId.hasMatch(session.id) || !sessionIds.add(session.id)) {
          issue('练习记录编号错误或重复。');
        }
        if (!childIds.contains(session.childId)) issue('练习记录引用了不存在的儿童。');
        if (session.activityId.trim().isEmpty ||
            session.activityId.length > 96) {
          issue('练习活动编号无效。');
        }
        if (!_validDay(session.localDay)) issue('练习日期格式错误。');
        if (session.durationSeconds < 0 || session.durationSeconds > 86400) {
          issue('练习时长超出范围。');
        }
        if (session.stepIndex < 0 || session.stepIndex > 500) {
          issue('练习步骤序号超出范围。');
        }
        if (session.endedAt != null &&
            session.endedAt!.isBefore(session.startedAt)) {
          issue('练习结束时间早于开始时间。');
        }
        if (session.mood != null && !Mood.values.contains(session.mood)) {
          issue('心情值无效。');
        }
      } on Object {
        issue('练习记录字段类型错误。');
      }
    }

    for (final row in rows('plan_skips')) {
      try {
        final skip = PlanSkip.fromMap(row);
        if (!childIds.contains(skip.childId)) issue('跳过记录引用了不存在的儿童。');
        if (!_validDay(skip.planDate)) issue('跳过记录日期错误。');
        if (skip.activityId != null &&
            (skip.activityId!.isEmpty || skip.activityId!.length > 96)) {
          issue('跳过记录活动编号错误。');
        }
      } on Object {
        issue('跳过记录字段类型错误。');
      }
    }

    final planKeys = <String>{};
    for (final row in rows('daily_plans')) {
      try {
        final plan = DailyPlanRecord.fromMap(row);
        if (!childIds.contains(plan.childId)) issue('每日计划引用了不存在的儿童。');
        if (!_validDay(plan.planDate)) issue('每日计划日期错误。');
        if (plan.ruleVersion != planRuleVersion) issue('每日计划规则版本与当前应用不一致。');
        if (!planKeys.add('${plan.childId}/${plan.planDate}')) {
          issue('每日计划记录重复。');
        }
        if (plan.activityIds.any((id) => id.isEmpty || id.length > 96)) {
          issue('每日计划包含无效活动编号。');
        }
      } on Object {
        issue('每日计划字段类型错误。');
      }
    }

    final outdoorIds = <String>{};
    for (final row in rows('outdoor_logs')) {
      try {
        final item = OutdoorLog.fromMap(row);
        if (!_safeId.hasMatch(item.id) || !outdoorIds.add(item.id)) {
          issue('户外记录编号错误或重复。');
        }
        if (!childIds.contains(item.childId)) issue('户外记录引用了不存在的儿童。');
        if (!_validDay(item.occurredOn)) issue('户外日期格式错误。');
        if (item.minutes < 1 || item.minutes > 300) issue('户外分钟数超出范围。');
        if (item.scene.trim().isEmpty || item.scene.length > 80) {
          issue('户外场景长度异常。');
        }
        if (item.note.length > 2000) issue('户外备注过长。');
      } on Object {
        issue('户外记录字段类型错误。');
      }
    }

    final visitIds = <String>{};
    final visitToChild = <String, String>{};
    for (final row in rows('visits')) {
      try {
        final item = VisitRecord.fromMap(row);
        if (!_safeId.hasMatch(item.id) || !visitIds.add(item.id)) {
          issue('就诊记录编号错误或重复。');
        }
        if (!childIds.contains(item.childId)) issue('就诊记录引用了不存在的儿童。');
        if (!_validDay(item.visitDate)) issue('就诊日期格式错误。');
        if (item.institution.length > 120 || item.clinician.length > 120) {
          issue('机构或医生字段过长。');
        }
        if (item.sourceType.isEmpty || item.sourceType.length > 80) {
          issue('资料来源为空或过长。');
        }
        if (item.summary.trim().isEmpty || item.summary.length > 50000) {
          issue('就诊摘要为空或过长。');
        }
        if (item.updatedAt.isBefore(item.createdAt)) issue('就诊记录更新时间早于创建时间。');
        visitToChild[item.id] = item.childId;
      } on Object {
        issue('就诊记录字段类型错误。');
      }
    }

    final attachmentIds = <String>{};
    final attachmentFiles = <String>{};
    for (final row in rows('visit_attachments')) {
      try {
        final item = VisitAttachment.fromMap(row);
        if (!_safeId.hasMatch(item.id) || !attachmentIds.add(item.id)) {
          issue('附件编号错误或重复。');
        }
        if (!visitIds.contains(item.visitId)) issue('附件引用了不存在的就诊记录。');
        if (!_safeAttachmentFile.hasMatch(item.fileName)) issue('附件文件名不符合白名单。');
        if (!ArchiveService.allowedExtensions.contains(
          p.extension(item.fileName).substring(1).toLowerCase(),
        )) {
          issue('附件类型不允许。');
        }
        if (item.originalName.trim().isEmpty ||
            item.originalName.length > 200) {
          issue('附件原文件名长度异常。');
        }
        if (!_sha.hasMatch(item.sha256)) issue('附件校验值格式错误。');
        if (!attachmentFiles.add('${item.visitId}/${item.fileName}')) {
          issue('同一就诊记录存在重复附件文件名。');
        }
      } on Object {
        issue('附件记录字段类型错误。');
      }
    }
    return issues;
  }

  static final _safeAttachmentFile = RegExp(
    r'^[A-Za-z0-9_-]{1,96}\.(pdf|jpg|jpeg|png|webp|heic)$',
  );

  Set<String> _expectedAttachmentPaths(Map<String, Object?> data) {
    final visits = <String, String>{};
    for (final row in _rows(data, 'visits')) {
      visits[row['id'] as String] = row['child_id'] as String;
    }
    final result = <String>{};
    for (final row in _rows(data, 'visit_attachments')) {
      final visitId = row['visit_id'] as String;
      result.add(
        'children/${visits[visitId]}/visits/$visitId/${row['file_name']}',
      );
    }
    return result;
  }

  bool _validAttachmentPath(String path) {
    final parts = path.split('/');
    if (parts.length != 5 || parts[0] != 'children' || parts[2] != 'visits') {
      return false;
    }
    if (!_safeId.hasMatch(parts[1]) || !_safeId.hasMatch(parts[3])) {
      return false;
    }
    return _safeAttachmentFile.hasMatch(parts[4]);
  }

  bool _validDay(String value) {
    if (!_day.hasMatch(value)) return false;
    final parsed = DateTime.tryParse(value);
    return parsed != null && localDayOf(parsed) == value;
  }

  static List<Map<String, Object?>> _rows(
    Map<String, Object?> data,
    String key,
  ) => (data[key] as List? ?? const [])
      .whereType<Map>()
      .map((row) => row.map((key, value) => MapEntry(key.toString(), value)))
      .toList(growable: false);

  Map<String, Object?> _map(Object? value, String label) {
    if (value is! Map) throw FormatException('$label 格式错误。');
    final result = <String, Object?>{};
    for (final entry in value.entries) {
      if (entry.key is! String) throw FormatException('$label 包含非文本字段。');
      result[entry.key as String] = entry.value;
    }
    return result;
  }

  String _text(Object? value, String label, int maxLength) {
    if (value is! String || value.isEmpty || value.length > maxLength) {
      throw FormatException('$label 长度或类型错误。');
    }
    return value;
  }

  int _int(Object? value, String label, int min, int max) {
    if (value is! num || value != value.toInt()) {
      throw FormatException('$label 类型错误。');
    }
    final result = value.toInt();
    if (result < min || result > max) throw FormatException('$label 超出允许范围。');
    return result;
  }

  DateTime _parseTime(Object? value, String label) {
    final parsed = value is String ? DateTime.tryParse(value) : null;
    if (parsed == null) throw FormatException('$label 格式错误。');
    return parsed.toUtc();
  }

  static String _canonicalJson(Object? value) => jsonEncode(_canonical(value));

  static Object? _canonical(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((key) => key.toString()).toList()..sort();
      return {for (final key in keys) key: _canonical(value[key])};
    }
    if (value is List) return value.map(_canonical).toList(growable: false);
    return value;
  }

  static String _timestampCompact(DateTime at) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${at.year.toString().padLeft(4, '0')}${two(at.month)}${two(at.day)}-'
        '${two(at.hour)}${two(at.minute)}${two(at.second)}';
  }
}
