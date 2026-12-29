import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../domain/models.dart';
import '../services/backup_document_gateway.dart';
import 'app_controller.dart';
import 'parent_gate.dart';
import 'visits_screen.dart';
import 'widgets/common.dart';
import 'widgets/child_form_dialog.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  final _gateway = const BackupDocumentGateway();
  ChildSettings? _draft;
  bool _savingSettings = false;
  bool _backupBusy = false;
  bool _childBusy = false;
  bool _deleting = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final child = controller.child;
    final settings = controller.settings;
    if (child == null || settings == null) {
      return const Scaffold(
        backgroundColor: kCream,
        body: Center(child: Text('正在读取本地档案…')),
      );
    }
    final draft = _draft ?? settings;
    final visitAttachmentCount = controller.attachments.values.fold<int>(
      0,
      (sum, list) => sum + list.length,
    );

    return Scaffold(
      backgroundColor: kCream,
      appBar: AppBar(
        title: const Text('家人小档案'),
        actions: [
          TextButton.icon(
            key: const ValueKey('lock-parent'),
            onPressed: () {
              setState(() => _draft = null);
              controller.lockParent();
            },
            icon: const Icon(Icons.lock_outline_rounded),
            label: const Text('锁定'),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 108),
        children: [
          _ProfileCard(child: child, band: controller.band),
          const SizedBox(height: 12),
          if (controller.children.length > 1) ...[
            const Text('当前孩子', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: controller.children
                  .map(
                    (item) => ChoiceChip(
                      key: ValueKey('child-chip-${item.id}'),
                      label: Text(item.nickname),
                      selected: item.id == child.id,
                      onSelected: _childBusy ? null : (_) => _switchChild(item),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 4),
          ],
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                key: const ValueKey('edit-child'),
                onPressed: _childBusy ? null : _editChild,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('编辑当前孩子'),
              ),
              TextButton.icon(
                key: const ValueKey('add-child'),
                onPressed: _childBusy ? null : _addChild,
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                label: const Text('添加孩子'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const SectionTitle('每天的小约定'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '这些是家庭今天愿意尝试的安排，不是医疗处方、训练任务或达标指标。按孩子当天状态随时调低、暂停或跳过。',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Text(
                  '一次愿意玩的时长',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [5, 8, 10, 15, 20, 25, 30]
                      .map(
                        (minutes) => ChoiceChip(
                          label: Text('$minutes 分钟'),
                          selected: draft.dailyMinutes == minutes,
                          onSelected: _savingSettings
                              ? null
                              : (_) => _change(
                                  draft.copyWith(dailyMinutes: minutes),
                                ),
                        ),
                      )
                      .toList(growable: false),
                ),
                const SizedBox(height: 16),
                Text(
                  '每天最多推荐几项',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [1, 2, 3]
                      .map(
                        (count) => ChoiceChip(
                          label: Text('$count 项'),
                          selected: draft.maxActivities == count,
                          onSelected: _savingSettings
                              ? null
                              : (_) => _change(
                                  draft.copyWith(maxActivities: count),
                                ),
                        ),
                      )
                      .toList(growable: false),
                ),
                const Divider(height: 30),
                _switch(
                  label: '允许跳跃准备活动',
                  detail:
                      '关闭后会优先排除需要跳跃的动作。若孩子刚受伤、术后或医生有活动限制，请先咨询专业人员；此开关不是医疗许可证明。',
                  value: draft.allowJump,
                  onChanged: (value) =>
                      _change(draft.copyWith(allowJump: value)),
                ),
                _switch(
                  label: '只安排坐姿或低重心活动',
                  detail: '适合需要安静、减少站立平衡挑战的日子。空间太小时也可同时开启“小空间优先”。',
                  value: draft.seatOnly,
                  onChanged: (value) =>
                      _change(draft.copyWith(seatOnly: value)),
                ),
                _switch(
                  label: '需要成人近身协助',
                  detail: '会优先选择更容易在旁守护、可随时扶一扶或换成手膝位的玩法；成人仍要全程看护。',
                  value: draft.needsSupport,
                  onChanged: (value) =>
                      _change(draft.copyWith(needsSupport: value)),
                ),
                _switch(
                  label: '安静优先',
                  detail: '会优先减少蹦跳、落地声或需要大音量的动作，照顾邻居、弟弟妹妹或孩子的当下感受。',
                  value: draft.quietMode,
                  onChanged: (value) =>
                      _change(draft.copyWith(quietMode: value)),
                ),
                _switch(
                  label: '小空间优先',
                  detail: '优先推荐约 6 平方米以内可玩的动作。开始前仍要移开桌角、玩具、电线，并铺防滑地垫。',
                  value: draft.smallSpace,
                  onChanged: (value) =>
                      _change(draft.copyWith(smallSpace: value)),
                ),
                const Divider(height: 30),
                _switch(
                  label: '练习中提醒休息',
                  detail: '到了间隔会提示喝口水、看看远处、喘一喘。不是体能测试，不需要“坚持到结束”。',
                  value: draft.restEnabled,
                  onChanged: (value) =>
                      _change(draft.copyWith(restEnabled: value)),
                ),
                if (draft.restEnabled) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [10, 20, 30]
                        .map(
                          (minutes) => ChoiceChip(
                            label: Text('每 $minutes 分钟'),
                            selected: (draft.restEveryMinutes ?? 20) == minutes,
                            onSelected: _savingSettings
                                ? null
                                : (_) => _change(
                                    draft.copyWith(restEveryMinutes: minutes),
                                  ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ],
                const Divider(height: 30),
                Text(
                  '户外时间的小约定（可选）',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '只用于在报告里看“有多少天达到自己记下的时间”。不要为了达标忽视天气、空气、防晒或看护。',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    ChoiceChip(
                      label: const Text('不设目标'),
                      selected: draft.outdoorGoalMinutes == null,
                      onSelected: _savingSettings
                          ? null
                          : (_) =>
                                _change(draft.copyWith(clearOutdoorGoal: true)),
                    ),
                    ...({
                      if (draft.outdoorGoalMinutes != null &&
                          draft.outdoorGoalMinutes! > 0)
                        draft.outdoorGoalMinutes!,
                      30,
                      60,
                      90,
                      120,
                    }.toList()..sort()).map(
                      (minutes) => ChoiceChip(
                        label: Text('$minutes 分钟'),
                        selected: draft.outdoorGoalMinutes == minutes,
                        onSelected: _savingSettings
                            ? null
                            : (_) => _change(
                                draft.copyWith(outdoorGoalMinutes: minutes),
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _savingSettings
                        ? null
                        : () => _saveSettings(draft),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(_savingSettings ? '正在保存…' : '保存小约定'),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '调整后，今日推荐会按新约定重新安排。已经完成或中断的记录不会被改写。',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('就诊与专业建议'),
          AppCard(
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: kBlueSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.medical_information_outlined,
                    color: kSky,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${controller.visits.length} 条记录',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        visitAttachmentCount == 0
                            ? '可手动记录并归档附件'
                            : '已归档 $visitAttachmentCount 个附件，仅供家长查看',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                OutlinedButton(onPressed: _openVisits, child: const Text('查看')),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('同意与隐私'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.verified_user_outlined, color: kGreen),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        controller.hasActiveConsent
                            ? '监护人已同意当前说明（$consentVersion）。'
                            : '监护人同意当前已撤回。',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                if (controller.consent != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '最近同意时间：${_timestamp(controller.consent!.acceptedAt)}。同意记录会保存版本号与时间。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 10),
                const Text(
                  '所有练习记录、户外日志、就诊摘要和附件都只保存在这台设备的应用私有目录。当前版本不需要账号、不请求网络、不上传、不做广告追踪，也不接入云同步或第三方运动数据。',
                  style: TextStyle(height: 1.55),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _withdrawConsent,
                  icon: const Icon(Icons.block_rounded),
                  label: const Text('撤回监护人同意'),
                ),
                const SizedBox(height: 6),
                Text(
                  '撤回后不能开始新练习、加户外/就诊记录或导出，已有记录仍保留在本机，可重新同意继续使用。',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('家庭备份与恢复'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '“导出家庭备份”会生成一个 .kidsfit 文件，包含所有孩子的档案、小约定、同意记录、练习、户外、就诊摘要和全部附件。文件是本机可读的 JSON 文本（附件以 Base64 保存），不是加密容器；请只保存到你信任的位置，不要交给不信任的人。',
                ),
                const SizedBox(height: 8),
                const Text(
                  '“从家庭备份恢复”会替换这台设备上现有全部家庭数据，不与当前数据合并。备份不包含家长 PIN；恢复前需要解锁家长页，并在新设备上设置或验证 PIN。恢复前请先导出一份当前备份，以免误覆盖。',
                  style: TextStyle(
                    color: Color(0xFF65756E),
                    fontSize: 12,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('export-backup'),
                    onPressed: _backupBusy ? null : _exportBackup,
                    icon: const Icon(Icons.backup_outlined),
                    label: Text(_backupBusy ? '正在准备备份…' : '导出家庭备份（.kidsfit）'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const ValueKey('import-backup'),
                    onPressed: _backupBusy ? null : _importBackup,
                    icon: const Icon(Icons.settings_backup_restore_rounded),
                    label: const Text('从家庭备份恢复'),
                  ),
                ),
                if (_backupBusy) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('家长 PIN'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '家长 PIN 是本机家长门禁，用于报告、家人设置、备份和删除。它只保存在这台设备上，不进入备份，也不是数据库加密；忘记 PIN 无法找回，只能清除应用数据重新开始。连续输错会暂时锁定。',
                  style: TextStyle(height: 1.55),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const ValueKey('change-parent-pin'),
                  onPressed: _childBusy ? null : _changePin,
                  icon: const Icon(Icons.password_rounded),
                  label: const Text('更换家长 PIN'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('删除本地档案'),
          AppCard(
            color: const Color(0xFFFFF4F0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '删除当前孩子会清空这台设备上 ${child.nickname} 的全部本地数据：档案与小约定、同意记录、练习与户外记录、就诊记录与附件文件。',
                ),
                const SizedBox(height: 8),
                const Text(
                  '删除后无法恢复，也无法撤销；建议先导出家庭备份并保留原始就诊资料。删除不会影响医生、学校或其他设备上的记录（本应用也没有它们）。',
                  style: TextStyle(
                    color: Color(0xFF7A3B2E),
                    fontSize: 12,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB8402E),
                      side: const BorderSide(color: Color(0xFFB8402E)),
                    ),
                    onPressed: _deleting ? null : _deleteCurrent,
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: Text(
                      _deleting ? '正在删除本地数据…' : '删除 ${child.nickname} 的本地数据',
                    ),
                  ),
                ),
                if (controller.children.length > 1) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const ValueKey('delete-all-family'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF8F2F20),
                        side: const BorderSide(color: Color(0xFF8F2F20)),
                      ),
                      onPressed: _deleting ? null : _deleteAllFamily,
                      icon: const Icon(Icons.delete_sweep_outlined),
                      label: const Text('删除所有孩子的数据并清空 PIN'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            '路小动 KidsFit 是家庭活动与习惯记录工具，不是医疗器械，也不是儿童发育、协调性或视力筛查工具。'
            '如对孩子的运动、协调、视力或听力和健康有疑问，请咨询有资质的儿科、儿童保健科、眼科或康复专业人员。',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.55,
              color: Color(0xFF65756E),
            ),
          ),
        ],
      ),
    );
  }

  Widget _switch({
    required String label,
    required String detail,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(detail, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Switch.adaptive(
            value: value,
            onChanged: _savingSettings ? null : onChanged,
          ),
        ],
      ),
    );
  }

  void _change(ChildSettings next) {
    setState(() => _draft = next.normalized());
  }

  Future<void> _saveSettings(ChildSettings draft) async {
    setState(() => _savingSettings = true);
    try {
      await widget.controller.updateSettings(draft.normalized());
      if (!mounted) return;
      setState(() {
        _draft = null;
        _savingSettings = false;
      });
      showMessage(context, '小约定已保存，今日推荐会按新约定安排。');
    } catch (error) {
      if (!mounted) return;
      setState(() => _savingSettings = false);
      showMessage(
        context,
        error.toString().replaceFirst('FormatException: ', ''),
      );
    }
  }

  Future<void> _openVisits() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => VisitsScreen(controller: widget.controller),
      ),
    );
  }

  Future<void> _withdrawConsent() async {
    final sure = await askConfirm(
      context,
      title: '撤回监护人同意？',
      message: '撤回后不能再开始新练习、增加户外/就诊记录或导出快照；已经保存在本机的记录不会删除。之后可以重新阅读同意。',
      confirmLabel: '确认撤回',
      destructive: true,
    );
    if (!sure || !mounted) return;
    try {
      await widget.controller.withdrawConsent();
      if (mounted) showMessage(context, '已撤回同意。记录仍在本机。');
    } catch (error) {
      if (mounted) {
        showMessage(
          context,
          error.toString().replaceFirst('FormatException: ', ''),
        );
      }
    }
  }

  Future<void> _switchChild(ChildProfile target) async {
    if (_childBusy || target.id == widget.controller.child?.id) return;
    setState(() => _childBusy = true);
    try {
      final message = await widget.controller.switchChild(target.id);
      if (!mounted) return;
      if (message != null) {
        showMessage(context, message);
      } else {
        setState(() => _draft = null);
        showMessage(context, '已切换到 ${target.nickname} 的本地档案。');
      }
    } catch (error) {
      if (!mounted) return;
      showMessage(context, _friendly(error));
    } finally {
      if (mounted) setState(() => _childBusy = false);
    }
  }

  Future<void> _addChild() async {
    if (_childBusy || _backupBusy || _deleting) return;
    if (!await ensureParentUnlocked(context, widget.controller) || !mounted) {
      return;
    }
    final value = await showChildFormDialog(
      context,
      today: widget.controller.now,
    );
    if (value == null || !mounted) return;
    setState(() => _childBusy = true);
    try {
      final message = await widget.controller.createChild(
        nickname: value.nickname,
        birthYear: value.birthYear,
        birthMonth: value.birthMonth,
        consentAccepted: value.consentAccepted,
      );
      if (!mounted) return;
      if (message != null) {
        showMessage(context, message);
      } else {
        setState(() => _draft = null);
        showMessage(context, '已添加 ${value.nickname}，现在记录都属于这个孩子。');
      }
    } catch (error) {
      if (mounted) showMessage(context, _friendly(error));
    } finally {
      if (mounted) setState(() => _childBusy = false);
    }
  }

  Future<void> _editChild() async {
    final child = widget.controller.child;
    if (child == null || _childBusy || _backupBusy || _deleting) return;
    final value = await showChildFormDialog(
      context,
      today: widget.controller.now,
      initial: child,
    );
    if (value == null || !mounted) return;
    setState(() => _childBusy = true);
    try {
      final message = await widget.controller.updateChildProfile(
        childId: child.id,
        nickname: value.nickname,
        birthYear: value.birthYear,
        birthMonth: value.birthMonth,
      );
      if (!mounted) return;
      if (message != null) {
        showMessage(context, message);
      } else {
        setState(() => _draft = null);
        showMessage(context, '孩子档案已更新，推荐会按新的年龄重新安排。');
      }
    } catch (error) {
      if (mounted) showMessage(context, _friendly(error));
    } finally {
      if (mounted) setState(() => _childBusy = false);
    }
  }

  Future<void> _changePin() async {
    if (_childBusy || _backupBusy || _deleting) return;
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => ParentPinSetupDialog(controller: widget.controller),
    );
    if (changed == true && mounted) {
      showMessage(context, '家长 PIN 已更新。请记住新的 4 位数字。');
    }
  }

  Future<void> _exportBackup() async {
    if (_backupBusy || _deleting || _childBusy) return;
    setState(() => _backupBusy = true);
    try {
      final file = await widget.controller.exportFamilyBackup();
      final at = widget.controller.now;
      String two(int value) => value.toString().padLeft(2, '0');
      final stamp =
          '${at.year}${two(at.month)}${two(at.day)}-${two(at.hour)}${two(at.minute)}';
      final saved = await _gateway.saveBackup(
        file,
        'kidsfit-family-$stamp.kidsfit',
      );
      if (!mounted) return;
      if (saved) {
        showMessage(context, '家庭备份已保存。文件中含孩子资料与附件，请妥善保管。');
      }
    } catch (error) {
      if (mounted) showMessage(context, _friendly(error));
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _importBackup() async {
    if (_backupBusy || _deleting || _childBusy) return;
    final childCount = widget.controller.children.length;
    final sure = await askConfirm(
      context,
      title: '从备份恢复并替换本机数据？',
      message:
          '恢复会清空并替换这台设备上当前 $childCount 个孩子的档案、记录和附件，不会与现有数据合并。建议先导出当前家庭备份。',
      confirmLabel: '选择备份文件',
      destructive: true,
    );
    if (!sure || !mounted) return;
    setState(() => _backupBusy = true);
    try {
      final source = await _gateway.pickBackup();
      if (source == null) return;
      await widget.controller.importFamilyBackup(source);
      if (!mounted) return;
      setState(() => _draft = null);
      showMessage(context, '家庭备份已恢复。请核对孩子档案、记录和附件是否完整。');
    } catch (error) {
      if (mounted) showMessage(context, _friendly(error));
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _deleteCurrent() async {
    final child = widget.controller.child;
    if (child == null || _deleting || _backupBusy || _childBusy) return;
    final first = await askConfirm(
      context,
      title: '删除 ${child.nickname} 的全部本地数据？',
      message: '将清空档案、小约定、同意记录、练习与户外记录、就诊记录和已归档附件。删除后无法恢复，也不能撤销。',
      confirmLabel: '我了解，继续',
      destructive: true,
    );
    if (!first || !mounted) return;
    final second = await askConfirm(
      context,
      title: '最后确认：真的删除吗？',
      message: '这次删除没有回收站。建议先导出快照并确认原始就诊资料已另存。删除后应用会回到首次使用页面。',
      confirmLabel: '确认删除全部数据',
      destructive: true,
    );
    if (!second || !mounted) return;
    setState(() => _deleting = true);
    try {
      await widget.controller.deleteCurrentChild();
      if (mounted) showMessage(context, '${child.nickname} 的本地数据已删除。');
    } catch (error) {
      if (!mounted) return;
      setState(() => _deleting = false);
      showMessage(context, '删除未完成：${_friendly(error)}');
    }
  }

  Future<void> _deleteAllFamily() async {
    if (_deleting || _backupBusy || _childBusy) return;
    final first = await askConfirm(
      context,
      title: '删除所有孩子的本地数据？',
      message: '将清空这台设备上所有孩子的档案、约定、同意记录、练习、户外、就诊记录、全部附件，以及家长 PIN。备份文件不会受影响。',
      confirmLabel: '我了解，继续',
      destructive: true,
    );
    if (!first || !mounted) return;
    final second = await askConfirm(
      context,
      title: '最后确认：清空整个家庭档案？',
      message: '没有回收站，也不能撤销。应用将回到首次使用页面。若还需保留记录，请先取消并导出家庭备份。',
      confirmLabel: '确认清空全部数据',
      destructive: true,
    );
    if (!second || !mounted) return;
    setState(() => _deleting = true);
    try {
      await widget.controller.deleteAllFamilyData();
      if (mounted) showMessage(context, '所有孩子的本地数据已删除。');
    } catch (error) {
      if (!mounted) return;
      setState(() => _deleting = false);
      showMessage(context, '删除未完成：${_friendly(error)}');
    }
  }

  String _friendly(Object error) =>
      error.toString().replaceFirst('FormatException: ', '');
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.child, required this.band});

  final ChildProfile child;
  final AgeBand? band;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: kMint,
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(child.avatar, style: const TextStyle(fontSize: 32)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  child.nickname,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  '${band?.label ?? '年龄待确认'} · ${child.birthYear} 年 ${child.birthMonth} 月出生',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 3),
                const Text(
                  '按年龄提供一般性家庭活动建议，不用于判断孩子是否“落后”或“达标”。',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: Color(0xFF42584F),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _timestamp(DateTime time) {
  final local = time.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}
