import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_controller.dart';

/// Opens the local parent gate. Returns true only after the PIN has been set
/// up or verified. UI pages should still rely on controller-side checks.
Future<bool> ensureParentUnlocked(
  BuildContext context,
  AppController controller,
) async {
  if (controller.parentUnlocked) return true;
  final unlocked = await showDialog<bool>(
    context: context,
    builder: (_) => controller.hasParentPin
        ? _VerifyPinDialog(controller: controller)
        : ParentPinSetupDialog(controller: controller),
  );
  return unlocked == true;
}

class ParentPinSetupDialog extends StatefulWidget {
  const ParentPinSetupDialog({super.key, required this.controller});

  final AppController controller;

  @override
  State<ParentPinSetupDialog> createState() => _ParentPinSetupDialogState();
}

class _ParentPinSetupDialogState extends State<ParentPinSetupDialog> {
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_pin.text != _confirm.text) {
      setState(() => _error = '两次输入的 PIN 不一致。');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final message = await widget.controller.setUpParentPin(_pin.text);
    if (!mounted) return;
    if (message != null) {
      setState(() {
        _busy = false;
        _error = message;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('设置家长 PIN'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('请设置一个只有监护人知道的 4 位数字，用来保护报告、家人设置、备份与删除操作。'),
            const SizedBox(height: 10),
            const Text(
              'PIN 只保存在本机，不写入备份，也无法在本机忘记后找回。它不是数据库加密。',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF65756E),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            _PinField(
              key: const ValueKey('parent-pin-setup'),
              controller: _pin,
              label: '新的 4 位 PIN',
            ),
            const SizedBox(height: 8),
            _PinField(
              key: const ValueKey('parent-pin-confirm'),
              controller: _confirm,
              label: '再输入一次',
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  color: Color(0xFFB8402E),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const ValueKey('parent-pin-save'),
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? '正在保存…' : '保存 PIN'),
        ),
      ],
    );
  }
}

class _VerifyPinDialog extends StatefulWidget {
  const _VerifyPinDialog({required this.controller});

  final AppController controller;

  @override
  State<_VerifyPinDialog> createState() => _VerifyPinDialogState();
}

class _VerifyPinDialogState extends State<_VerifyPinDialog> {
  final _pin = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.controller.verifyParentPin(_pin.text);
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(true);
      return;
    }
    _pin.clear();
    setState(() {
      _busy = false;
      _error = result.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('请输入家长 PIN'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('家长页用于调整约定、查看报告和管理本地数据，请由监护人操作。'),
          const SizedBox(height: 12),
          _PinField(
            key: const ValueKey('parent-pin-input'),
            controller: _pin,
            label: '4 位家长 PIN',
            onSubmitted: (_) => _submit(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                color: Color(0xFFB8402E),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const ValueKey('parent-pin-verify'),
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? '正在核对…' : '解锁家长页'),
        ),
      ],
    );
  }
}

class _PinField extends StatelessWidget {
  const _PinField({
    super.key,
    required this.controller,
    required this.label,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: true,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      maxLength: 4,
      onSubmitted: onSubmitted,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, counterText: ''),
    );
  }
}
