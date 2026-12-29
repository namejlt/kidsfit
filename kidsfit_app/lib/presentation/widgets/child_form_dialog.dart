import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';

class ChildFormValue {
  const ChildFormValue({
    required this.nickname,
    required this.birthYear,
    required this.birthMonth,
    required this.consentAccepted,
  });

  final String nickname;
  final int birthYear;
  final int birthMonth;
  final bool consentAccepted;
}

Future<ChildFormValue?> showChildFormDialog(
  BuildContext context, {
  required DateTime today,
  ChildProfile? initial,
}) {
  return showDialog<ChildFormValue>(
    context: context,
    builder: (_) => _ChildFormDialog(today: today, initial: initial),
  );
}

class _ChildFormDialog extends StatefulWidget {
  const _ChildFormDialog({required this.today, this.initial});

  final DateTime today;
  final ChildProfile? initial;

  @override
  State<_ChildFormDialog> createState() => _ChildFormDialogState();
}

class _ChildFormDialogState extends State<_ChildFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nickname;
  late int _year;
  late int _month;
  bool _accepted = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nickname = TextEditingController(text: initial?.nickname ?? '');
    _year = initial?.birthYear ?? widget.today.year - 6;
    _month = initial?.birthMonth ?? widget.today.month;
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      ChildFormValue(
        nickname: _nickname.text.trim(),
        birthYear: _year,
        birthMonth: _month,
        consentAccepted: _accepted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.today;
    final years = [
      for (var year = now.year - 3; year >= now.year - 12; year--) year,
    ];
    final editing = widget.initial != null;
    return AlertDialog(
      title: Text(editing ? '编辑孩子档案' : '添加一个孩子'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!editing)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    '每个孩子各自保存约定、练习、户外和就诊记录。新档案由当前监护人同意同一份知情说明。',
                    style: TextStyle(fontSize: 13, height: 1.5),
                  ),
                ),
              TextFormField(
                key: const ValueKey('child-nickname'),
                controller: _nickname,
                maxLength: 12,
                decoration: const InputDecoration(labelText: '昵称（不需要真实姓名）'),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) return '请填写昵称。';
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
                      decoration: const InputDecoration(labelText: '出生年份'),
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
                      decoration: const InputDecoration(labelText: '出生月份'),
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
              if (!editing)
                CheckboxListTile(
                  key: const ValueKey('child-consent'),
                  value: _accepted,
                  onChanged: (value) =>
                      setState(() => _accepted = value ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    '我是监护人，已阅读首次使用页的知情说明，同意为这个孩子建立本地档案。',
                    style: TextStyle(fontSize: 13, height: 1.45),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const ValueKey('child-save'),
          onPressed: _submit,
          child: Text(editing ? '保存修改' : '添加孩子'),
        ),
      ],
    );
  }
}
