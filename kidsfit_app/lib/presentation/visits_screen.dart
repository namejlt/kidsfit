import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../domain/models.dart';
import 'app_controller.dart';
import 'widgets/common.dart';

class VisitsScreen extends StatelessWidget {
  const VisitsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final visits = controller.visits.toList(growable: false)
      ..sort((a, b) {
        final byDate = b.visitDate.compareTo(a.visitDate);
        return byDate != 0 ? byDate : b.updatedAt.compareTo(a.updatedAt);
      });
    return Scaffold(
      backgroundColor: kCream,
      appBar: AppBar(title: const Text('就诊与专业建议')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('记一次就诊'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 100),
        children: [
          AppCard(
            color: kBlueSoft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.medical_information_outlined, color: kSky),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '把医生、康复师或体育老师给出的建议放在一起，复诊时更好沟通。这里只做家长资料夹，不判断孩子是否有发育、协调、视力或听力问题，也不提供诊断或治疗方案。',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (visits.isEmpty)
            EmptyHint(
              icon: Icons.folder_shared_outlined,
              title: '还没有就诊记录',
              message: '如果看过儿科、儿童保健科、眼科、康复科，或得到过专业人员建议，可以手动记在这里。没有就诊也可以继续日常活动。',
              action: FilledButton.icon(
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('添加第一条'),
              ),
            )
          else
            ...visits.map((visit) {
              final attachments =
                  controller.attachments[visit.id] ?? const <VisitAttachment>[];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _VisitCard(
                  visit: visit,
                  attachmentCount: attachments.length,
                  onOpen: () => _openEditor(context, existing: visit),
                  onDelete: () => _deleteVisit(context, visit),
                ),
              );
            }),
          const SizedBox(height: 12),
          const Text(
            '紧急情况：如果孩子出现呼吸困难、意识异常、严重过敏、头部受伤、视物突然变差等情况，请立即联系当地急救或及时就医，不要等待应用中的记录或建议。',
          ),
          const SizedBox(height: 10),
          const Text(
            '本应用不是医疗器械，也不替代专业评估、诊断或治疗。',
            style: TextStyle(color: Color(0xFF65756E), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditor(
    BuildContext context, {
    VisitRecord? existing,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            VisitEditorScreen(controller: controller, existing: existing),
      ),
    );
  }

  Future<void> _deleteVisit(BuildContext context, VisitRecord visit) async {
    final sure = await askConfirm(
      context,
      title: '删除这条就诊记录？',
      message:
          '将删除 ${visit.visitDate} 的这条记录、附件列表及保存在本机的附件文件。删除后无法恢复，也不会出现在导出快照里。',
      confirmLabel: '删除记录',
      destructive: true,
    );
    if (!sure || !context.mounted) return;
    try {
      await controller.deleteVisitRecord(visit.id);
      if (context.mounted) showMessage(context, '已删除这条就诊记录。');
    } catch (error) {
      if (context.mounted) {
        showMessage(
          context,
          error.toString().replaceFirst('FormatException: ', ''),
        );
      }
    }
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({
    required this.visit,
    required this.attachmentCount,
    required this.onOpen,
    required this.onDelete,
  });

  final VisitRecord visit;
  final int attachmentCount;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_note_rounded, color: kGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  visit.visitDate,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (visit.reviewed)
                const TagPill('已核对', icon: Icons.check_rounded, color: kMint),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (visit.sourceType.isNotEmpty)
                TagPill(visit.sourceType, color: kBlueSoft),
              if (attachmentCount > 0)
                TagPill(
                  '$attachmentCount 个附件',
                  icon: Icons.attach_file_rounded,
                  color: kPeach,
                ),
            ],
          ),
          if (visit.institution.isNotEmpty || visit.clinician.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              [
                visit.institution,
                visit.clinician,
              ].where((item) => item.isNotEmpty).join(' · '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 8),
          Text(
            visit.summary,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text('打开记录'),
              ),
              const Spacer(),
              IconButton(
                onPressed: onDelete,
                tooltip: '删除这条就诊记录',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFF65756E),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class VisitEditorScreen extends StatefulWidget {
  const VisitEditorScreen({super.key, required this.controller, this.existing});

  final AppController controller;
  final VisitRecord? existing;

  @override
  State<VisitEditorScreen> createState() => _VisitEditorScreenState();
}

class _VisitEditorScreenState extends State<VisitEditorScreen> {
  static const sourceTypes = ['门诊病历', '检查报告', '医生建议', '家长记录', '其他'];

  late DateTime _date;
  late String _sourceType;
  late final TextEditingController _institution;
  late final TextEditingController _clinician;
  late final TextEditingController _summary;
  late bool _reviewed;
  bool _saving = false;
  bool _attaching = false;
  String? _error;

  VisitRecord? get _existing => widget.existing;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final today = widget.controller.now;
    final parsed = existing == null
        ? null
        : DateTime.tryParse(existing.visitDate);
    _date = parsed == null
        ? DateTime(today.year, today.month, today.day)
        : DateTime(parsed.year, parsed.month, parsed.day);
    _sourceType = existing != null && sourceTypes.contains(existing.sourceType)
        ? existing.sourceType
        : '门诊病历';
    _institution = TextEditingController(text: existing?.institution ?? '');
    _clinician = TextEditingController(text: existing?.clinician ?? '');
    _summary = TextEditingController(text: existing?.summary ?? '');
    _reviewed = existing?.reviewed ?? false;
  }

  @override
  void dispose() {
    _institution.dispose();
    _clinician.dispose();
    _summary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existing = _existing;
    final attachments = existing == null
        ? const <VisitAttachment>[]
        : widget.controller.attachments[existing.id] ??
              const <VisitAttachment>[];
    return Scaffold(
      backgroundColor: kCream,
      appBar: AppBar(title: Text(existing == null ? '记一次就诊' : '就诊记录')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 96),
        children: [
          AppCard(
            color: kPeach,
            child: Text(
              '这份记录由家长手动填写，内容是家长的理解和摘录，不是医生出具的电子病历，也不代表本应用认可或提供某种治疗方案。请以原始病历、检查报告和医生当面说明为准。',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _saving ? null : _pickDate,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text('就诊日期：${_date.year} 年 ${_date.month} 月 ${_date.day} 日'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _sourceType,
            decoration: const InputDecoration(labelText: '资料来源'),
            items: sourceTypes
                .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                .toList(growable: false),
            onChanged: _saving
                ? null
                : (value) => setState(() => _sourceType = value ?? '门诊病历'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _institution,
            enabled: !_saving,
            maxLength: 60,
            decoration: const InputDecoration(
              labelText: '医院 / 机构（可不填）',
              hintText: '例如：市儿童医院 儿童保健科',
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _clinician,
            enabled: !_saving,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: '医生 / 专业人员（可不填）',
              hintText: '例如：张医生',
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _summary,
            enabled: !_saving,
            maxLines: 5,
            minLines: 3,
            maxLength: 1500,
            decoration: const InputDecoration(
              labelText: '本次记录摘要（必填）',
              hintText: '医生说了什么、建议复查或练习什么？用自己的话记下，不必抄全病历。',
              alignLabelWithHint: true,
            ),
          ),
          SwitchListTile.adaptive(
            value: _reviewed,
            onChanged: _saving
                ? null
                : (value) => setState(() => _reviewed = value),
            contentPadding: EdgeInsets.zero,
            title: const Text('我已对照原始资料核对'),
            subtitle: const Text('只是家长确认摘录无误，不代表本应用核实了诊断或建议。'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(
              _error!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_saving ? '正在保存…' : '保存就诊记录'),
          ),
          const SizedBox(height: 20),
          if (existing == null) ...[
            AppCard(
              child: Text(
                '保存后可以在记录里添加检查单、病历或医生建议的扫描件 / 照片。附件只保存在本机应用私有目录，不上传，也不做文字识别或诊断解读。\n\n支持 PDF、JPG、JPEG、PNG、WebP、HEIC；单个文件不超过 10 MB。添加前请遮掉或不拍与本次需求无关的敏感信息。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ] else ...[
            SectionTitle(
              '就诊资料附件',
              trailing: TextButton.icon(
                onPressed: _attaching ? null : _pickAttachment,
                icon: const Icon(Icons.attach_file_rounded),
                label: Text(_attaching ? '正在保存…' : '添加附件'),
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '支持 PDF、JPG、JPEG、PNG、WebP、HEIC，单个不超过 10 MB。附件只存本机，不上传、不做 OCR、不做诊断解读。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (attachments.isEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      '还没有附件。可以拍检查单或选择已有文件。',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ] else ...[
                    const SizedBox(height: 8),
                    ...attachments.map(
                      (attachment) => _AttachmentRow(
                        attachment: attachment,
                        onRemove: _attaching
                            ? null
                            : () => _removeAttachment(attachment),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final today = widget.controller.now;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year - 10, 1, 1),
      lastDate: DateTime(today.year, today.month, today.day),
      helpText: '选择就诊日期',
    );
    if (picked != null && mounted) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _save() async {
    if (_summary.text.trim().isEmpty) {
      setState(() => _error = '请先写下本次记录摘要，哪怕只有一两句话。');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.saveVisitRecord(
        id: _existing?.id,
        visitDate: localDayOf(_date),
        institution: _institution.text,
        clinician: _clinician.text,
        sourceType: _sourceType,
        summary: _summary.text,
        reviewed: _reviewed,
      );
      if (mounted) {
        showMessage(
          context,
          _existing == null ? '已保存。可以在记录里添加附件。' : '已更新这条记录。',
        );
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('FormatException: ', '');
      });
    }
  }

  Future<void> _pickAttachment() async {
    final existing = _existing;
    if (existing == null || _attaching) return;
    PlatformFile? file;
    try {
      file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'heic'],
      );
    } catch (error) {
      if (mounted) showMessage(context, '没有打开文件选择器：${error.toString()}');
      return;
    }
    if (file == null || !mounted) return;
    final path = file.path;
    if (path == null) {
      showMessage(context, '没有拿到这个文件的本地路径，请改用“保存到文件”后再选择。');
      return;
    }
    setState(() => _attaching = true);
    try {
      await widget.controller.addVisitAttachment(
        visitId: existing.id,
        source: File(path),
        originalName: file.name,
      );
      if (mounted) showMessage(context, '附件已保存在本机。');
    } catch (error) {
      if (mounted) {
        showMessage(
          context,
          error.toString().replaceFirst('FormatException: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _attaching = false);
    }
  }

  Future<void> _removeAttachment(VisitAttachment attachment) async {
    final sure = await askConfirm(
      context,
      title: '移除这个附件？',
      message: '将删除保存在本机的“${attachment.originalName}”。删除后无法恢复，请确认原始资料仍可取得。',
      confirmLabel: '移除',
      destructive: true,
    );
    if (!sure || !mounted) return;
    setState(() => _attaching = true);
    try {
      await widget.controller.removeVisitAttachment(attachment);
      if (mounted) showMessage(context, '附件已移除。');
    } catch (error) {
      if (mounted) {
        showMessage(
          context,
          error.toString().replaceFirst('FormatException: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _attaching = false);
    }
  }
}

class _AttachmentRow extends StatelessWidget {
  const _AttachmentRow({required this.attachment, required this.onRemove});

  final VisitAttachment attachment;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          const Icon(Icons.insert_drive_file_outlined, color: kGreen, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              attachment.originalName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          IconButton(
            onPressed: onRemove,
            tooltip: '移除附件',
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: Color(0xFF65756E),
            ),
          ),
        ],
      ),
    );
  }
}
