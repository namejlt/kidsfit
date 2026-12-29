import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../services/backup_document_gateway.dart';
import '../services/parent_pin.dart';
import 'app_controller.dart';
import 'widgets/common.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nickname = TextEditingController();
  final _pin = TextEditingController();
  final _pinConfirm = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _gateway = const BackupDocumentGateway();
  late int _year;
  late int _month;
  bool _accepted = false;
  bool _saving = false;
  bool _restoring = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _year = widget.controller.now.year - 6;
    _month = widget.controller.now.month;
  }

  @override
  void dispose() {
    _nickname.dispose();
    _pin.dispose();
    _pinConfirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_pin.text != _pinConfirm.text) {
      setState(() => _error = '两次输入的家长 PIN 不一致。');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.controller.createChild(
      nickname: _nickname.text,
      birthYear: _year,
      birthMonth: _month,
      consentAccepted: _accepted,
      parentPin: _pin.text,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  Future<void> _restoreFromBackup() async {
    if (_saving || _restoring) return;
    final pinMessage = ParentPin.validationMessage(_pin.text);
    if (pinMessage != null) {
      setState(() => _error = pinMessage);
      return;
    }
    if (_pin.text != _pinConfirm.text) {
      setState(() => _error = '两次输入的家长 PIN 不一致。');
      return;
    }
    setState(() {
      _restoring = true;
      _error = null;
    });
    try {
      final pinError = await widget.controller.setUpParentPin(_pin.text);
      if (pinError != null) {
        if (mounted) setState(() => _error = pinError);
        return;
      }
      final source = await _gateway.pickBackup();
      if (source == null) return;
      await widget.controller.importFamilyBackup(source);
      if (mounted) showMessage(context, '已从家庭备份恢复。请核对孩子与记录。');
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('FormatException: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.controller.now;
    final years = [
      for (var year = now.year - 3; year >= now.year - 12; year--) year,
    ];
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          key: const ValueKey('onboarding-scroll'),
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('🌱', style: TextStyle(fontSize: 54)),
                    const SizedBox(height: 10),
                    Text(
                      '欢迎来到路小动',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '为 3–12 岁的孩子准备每天一小段：有平衡、有走跑、有接抛和节奏。\n不是体能考试，也不是视力治疗；是陪孩子慢慢喜欢动一动。',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 22),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '先认识一下孩子',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _nickname,
                            maxLength: 12,
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              labelText: '昵称（不需要真实姓名）',
                              hintText: '例如：小满',
                              prefixIcon: Icon(Icons.child_care_rounded),
                            ),
                            validator: (value) {
                              final trimmed = value?.trim() ?? '';
                              if (trimmed.isEmpty) return '请填写孩子的昵称。';
                              if (trimmed.length > 12) return '昵称请控制在 12 个字内。';
                              return null;
                            },
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<int>(
                                  initialValue: _year,
                                  decoration: const InputDecoration(
                                    labelText: '出生年份',
                                  ),
                                  items: years
                                      .map(
                                        (year) => DropdownMenuItem(
                                          value: year,
                                          child: Text('$year 年'),
                                        ),
                                      )
                                      .toList(growable: false),
                                  onChanged: (value) =>
                                      setState(() => _year = value ?? _year),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButtonFormField<int>(
                                  initialValue: _month,
                                  decoration: const InputDecoration(
                                    labelText: '出生月份',
                                  ),
                                  items: List.generate(
                                    12,
                                    (index) => DropdownMenuItem(
                                      value: index + 1,
                                      child: Text('${index + 1} 月'),
                                    ),
                                  ),
                                  onChanged: (value) =>
                                      setState(() => _month = value ?? _month),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '只需要出生年月，用来选择适龄玩法；不会记录真实姓名、学校或照片。',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppCard(
                      color: const Color(0xFFFFF6E8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text('🛡️', style: TextStyle(fontSize: 24)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '监护人知情说明',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const _ConsentPoint(
                            title: '这是一个家庭运动小助手',
                            body:
                                '提供建立在儿童基本动作技能和协调性研究上的亲子玩法，不提供诊断、治疗、康复处方或视力矫正。发育、视力或运动方面有疑问，请找儿科、眼科、康复或体育专业人员。',
                          ),
                          const _ConsentPoint(
                            title: '不承诺效果，也不比较孩子',
                            body:
                                '协调练习对不同孩子的影响不同；不评“达标”、不排名，也不把某一个小游戏说成能治疗近视或提高所有运动成绩。运动和户外时间是健康生活的一部分，不是医疗手段。',
                          ),
                          const _ConsentPoint(
                            title: '数据只留在本机',
                            body:
                                '档案、练习、心情和就诊记录保存在这台设备的 App 私有目录；不登录、不联网、不接广告或第三方统计。你可随时在“家人”页导出、撤回同意或删除。',
                          ),
                          const _ConsentPoint(
                            title: '动起来以前先看安全和孩子的状态',
                            body:
                                '请成人确认场地与器材，3 岁左右的幼儿尤其需要近旁看护。有疾病、近期受伤或医生限制活动的情况，先咨询专业人员。疼痛、头晕、喘不过气、胸闷或明显不适时立刻停止；不勉强、不惩罚、不拿运动当惩罚。',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppCard(
                      color: const Color(0xFFEAF7F1),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '设置家长 PIN',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '报告、家人设置、备份和删除都由监护人操作。请设置一个只有监护人知道的 4 位数字；它只保存在本机，不写入备份，忘记后无法找回。PIN 是家长门禁，不是数据库加密。',
                            style: TextStyle(height: 1.55),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  key: const ValueKey('onboarding-pin'),
                                  controller: _pin,
                                  obscureText: true,
                                  keyboardType: TextInputType.number,
                                  maxLength: 4,
                                  decoration: const InputDecoration(
                                    labelText: '4 位 PIN',
                                    counterText: '',
                                  ),
                                  validator: (value) =>
                                      RegExp(r'^\d{4}$').hasMatch(value ?? '')
                                      ? null
                                      : '请输入 4 位数字',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  key: const ValueKey('onboarding-pin-confirm'),
                                  controller: _pinConfirm,
                                  obscureText: true,
                                  keyboardType: TextInputType.number,
                                  maxLength: 4,
                                  decoration: const InputDecoration(
                                    labelText: '再输入一次',
                                    counterText: '',
                                  ),
                                  validator: (value) =>
                                      value == _pin.text ? null : '两次 PIN 不一致',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    CheckboxListTile(
                      key: const ValueKey('onboarding-consent'),
                      value: _accepted,
                      onChanged: (value) =>
                          setState(() => _accepted = value ?? false),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        '我是孩子的监护人，已阅读并同意上面的知情说明与本地数据处理方式。',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Color(0xFFB8402E),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    FilledButton(
                      onPressed: _saving || _restoring || !_accepted
                          ? null
                          : _submit,
                      child: Text(_saving ? '正在建立本地档案…' : '开始建立本地档案'),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      key: const ValueKey('restore-from-backup'),
                      onPressed: _saving || _restoring
                          ? null
                          : _restoreFromBackup,
                      icon: const Icon(Icons.settings_backup_restore_rounded),
                      label: Text(
                        _restoring ? '正在读取家庭备份…' : '已有 .kidsfit 家庭备份？恢复档案',
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      '恢复前请先填写并记住上面的新 PIN；备份不包含旧设备 PIN。恢复会替换这台设备上的家庭档案。不需要注册账号。',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Color(0xFF65756E)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConsentPoint extends StatelessWidget {
  const _ConsentPoint({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, color: kInk),
          ),
          const SizedBox(height: 3),
          Text(body, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
