import 'dart:io';

import 'package:flutter/services.dart';

/// Bridges to Android's system document picker. No storage permission is
/// requested: the user explicitly chooses the source or destination document.
class BackupDocumentGateway {
  const BackupDocumentGateway();

  static const _channel = MethodChannel('kidsfit/backup_documents');

  Future<File?> pickBackup() async {
    try {
      final path = await _channel.invokeMethod<String>('pickBackup');
      if (path == null) return null;
      final file = File(path);
      if (!await file.exists()) throw const FormatException('系统没有返回可读取的备份文件。');
      return file;
    } on MissingPluginException {
      throw const FormatException(
        '当前运行环境不支持系统文件选择器；请在 Android 应用中选择 .kidsfit 文件。',
      );
    } on PlatformException catch (error) {
      if (error.code == 'cancelled') return null;
      throw FormatException('无法读取所选备份：${error.message ?? error.code}');
    }
  }

  /// Opens Android's "save as" sheet. Returns false when the user cancels.
  Future<bool> saveBackup(File source, String suggestedName) async {
    try {
      final saved = await _channel.invokeMethod<bool>('saveBackup', {
        'sourcePath': source.path,
        'suggestedName': suggestedName,
      });
      return saved ?? false;
    } on MissingPluginException {
      throw const FormatException('当前运行环境不支持系统另存为面板；备份已留在应用私有导出目录。');
    } on PlatformException catch (error) {
      if (error.code == 'cancelled') return false;
      throw FormatException('无法另存备份：${error.message ?? error.code}');
    }
  }
}
