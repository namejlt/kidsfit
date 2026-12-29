import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/models.dart';

/// App-private local files. Nothing in this service opens a network connection.
class ArchiveService {
  ArchiveService._(this.root);

  final Directory root;

  static const allowedExtensions = {
    'pdf',
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
  };
  static const maxAttachmentBytes = 10 * 1024 * 1024;

  static Future<ArchiveService> create() async {
    final support = await getApplicationSupportDirectory();
    final root = Directory(p.join(support.path, 'kidsfit_archive'));
    await root.create(recursive: true);
    return ArchiveService._(root);
  }

  /// For tests and restores that pass an isolated directory.
  static Future<ArchiveService> at(Directory root) async {
    await root.create(recursive: true);
    return ArchiveService._(root);
  }

  Directory _childDir(String childId) =>
      Directory(p.join(root.path, 'children', _safeSegment(childId)));

  Directory _visitDir(String childId, String visitId) => Directory(
    p.join(_childDir(childId).path, 'visits', _safeSegment(visitId)),
  );

  String _safeSegment(String value) {
    final cleaned = value.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return cleaned.isEmpty ? 'item' : cleaned;
  }

  Future<VisitAttachment> storeAttachment({
    required String childId,
    required File source,
    required String visitId,
    required String attachmentId,
    required String originalName,
    required DateTime createdAt,
  }) async {
    final original = p.basename(originalName.replaceAll(r'\', '/')).trim();
    final extension = p.extension(original).replaceFirst('.', '').toLowerCase();
    if (!allowedExtensions.contains(extension)) {
      throw const FormatException('仅支持 PDF、JPG、PNG、WebP 或 HEIC 附件。');
    }
    if (!await source.exists()) {
      throw const FormatException('找不到要添加的附件，请重新选择文件。');
    }
    final length = await source.length();
    if (length <= 0) throw const FormatException('这个附件是空文件，请重新选择。');
    if (length > maxAttachmentBytes) {
      throw const FormatException('单个附件不能超过 10 MB。');
    }
    final bytes = await source.readAsBytes();
    if (bytes.length > maxAttachmentBytes) {
      throw const FormatException('单个附件不能超过 10 MB。');
    }
    final dir = _visitDir(childId, visitId);
    await dir.create(recursive: true);
    final storedName = '${_safeSegment(attachmentId)}.$extension';
    final target = File(p.join(dir.path, storedName));
    await target.writeAsBytes(bytes, flush: true);
    return VisitAttachment(
      id: attachmentId,
      visitId: visitId,
      fileName: storedName,
      originalName: original.isEmpty ? '附件.$extension' : original,
      sha256: sha256.convert(bytes).toString(),
      createdAt: createdAt,
    );
  }

  Future<void> deleteAttachment(String visitId, String fileName) async {
    // Attachments are created with a child directory; callers already know which
    // child they are working on through active cleanup. This helper is only used
    // for the in-memory attachment list, so search the safe basename under visits.
    final base = p.basename(fileName);
    final visitsRoot = Directory(p.join(root.path, 'children'));
    if (!await visitsRoot.exists()) return;
    await for (final child in visitsRoot.list(followLinks: false)) {
      if (child is! Directory) continue;
      final candidate = File(
        p.join(child.path, 'visits', _safeSegment(visitId), base),
      );
      if (await candidate.exists()) {
        await candidate.delete();
        return;
      }
    }
  }

  Future<void> deleteVisitAttachments(String visitId) async {
    final visitsRoot = Directory(p.join(root.path, 'children'));
    if (!await visitsRoot.exists()) return;
    final safeVisit = _safeSegment(visitId);
    await for (final child in visitsRoot.list(followLinks: false)) {
      if (child is! Directory) continue;
      final directory = Directory(p.join(child.path, 'visits', safeVisit));
      if (await directory.exists()) await directory.delete(recursive: true);
    }
  }

  Future<File> exportSnapshot({
    required ChildProfile child,
    required ChildSettings settings,
    required List<ConsentRecord> consents,
    required List<SessionRecord> sessions,
    required List<OutdoorLog> outdoorLogs,
    required List<VisitRecord> visits,
    required Map<String, List<VisitAttachment>> attachmentsByVisit,
    required String catalogVersion,
    required DateTime exportedAt,
  }) async {
    final dir = Directory(p.join(_childDir(child.id).path, 'exports'));
    await dir.create(recursive: true);
    final stamp =
        '${exportedAt.year.toString().padLeft(4, '0')}'
        '${exportedAt.month.toString().padLeft(2, '0')}'
        '${exportedAt.day.toString().padLeft(2, '0')}-'
        '${exportedAt.hour.toString().padLeft(2, '0')}'
        '${exportedAt.minute.toString().padLeft(2, '0')}'
        '${exportedAt.second.toString().padLeft(2, '0')}';
    final file = File(p.join(dir.path, 'kidsfit-export-$stamp.json'));
    final payload = <String, Object?>{
      'schemaVersion': 1,
      'exportedAt': timeStamp(exportedAt),
      'catalogVersion': catalogVersion,
      'note':
          'This is a local, parent-initiated snapshot. It is not a diagnosis, treatment plan, or vision report.',
      'profile': child.toMap(),
      'settings': settings.toMap(child.id),
      'consents': consents.map((item) => item.toMap()).toList(growable: false),
      'sessions': sessions.map((item) => item.toMap()).toList(growable: false),
      'outdoorLogs': outdoorLogs
          .map((item) => item.toMap())
          .toList(growable: false),
      'visits': visits
          .map((item) {
            final map = item.toMap();
            return {
              ...map,
              'attachments':
                  (attachmentsByVisit[item.id] ?? const <VisitAttachment>[])
                      .map((attachment) => attachment.toMap())
                      .toList(growable: false),
            };
          })
          .toList(growable: false),
    };
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
      encoding: utf8,
      flush: true,
    );
    return file;
  }

  Future<void> deleteChildData(String childId) async {
    final directory = _childDir(childId);
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  Future<void> deleteAllUserFiles() async {
    for (final name in const ['children', 'exports']) {
      final directory = Directory(p.join(root.path, name));
      if (await directory.exists()) await directory.delete(recursive: true);
    }
    await root.create(recursive: true);
  }
}
