import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// A local parent gate stored as a salted, iterated HMAC-SHA256 digest.
///
/// This discourages casual access to parent pages. It is not database
/// encryption: a person with full access to the device's private files could
/// read the database regardless of the PIN.
class ParentPin {
  const ParentPin({
    required this.saltHex,
    required this.hashHex,
    required this.rounds,
  });

  static const iterations = 20000;
  static const maxAttempts = 5;
  static const lockDuration = Duration(minutes: 1);
  static const _weak = {
    '0000',
    '1111',
    '2222',
    '3333',
    '4444',
    '5555',
    '6666',
    '7777',
    '8888',
    '9999',
    '1234',
    '4321',
  };

  final String saltHex;
  final String hashHex;
  final int rounds;

  static String? validationMessage(String pin) {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) return '家长 PIN 必须是 4 位数字。';
    if (_weak.contains(pin)) return '请换一个不容易被猜到的 4 位数字，避免 0000、1234 等。';
    return null;
  }

  static ParentPin create(String pin) {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final hash = _derive(pin, salt, iterations);
    return ParentPin(
      saltHex: _hex(salt),
      hashHex: _hex(hash),
      rounds: iterations,
    );
  }

  bool verifies(String pin) {
    final salt = _unhex(saltHex);
    if (salt == null || hashHex.length != 64) return false;
    final actual = _derive(pin, salt, rounds);
    return _constantTimeEquals(_hex(actual), hashHex);
  }

  String encode() => 'v1:$rounds:$saltHex:$hashHex';

  static ParentPin? tryDecode(String encoded) {
    final parts = encoded.split(':');
    if (parts.length != 4 || parts[0] != 'v1') return null;
    final count = int.tryParse(parts[1]);
    if (count == null || count < 1000 || count > 500000) return null;
    if (_unhex(parts[2]) == null ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(parts[3])) {
      return null;
    }
    return ParentPin(saltHex: parts[2], hashHex: parts[3], rounds: count);
  }

  /// Intentionally simple KDF to keep the app dependency-light. The iteration
  /// count only slows offline guessing; the UI never claims encryption.
  static List<int> _derive(String pin, List<int> salt, int rounds) {
    final hmac = Hmac(sha256, salt);
    var digest = hmac.convert(utf8.encode('kidsfit-parent-pin:$pin')).bytes;
    for (var i = 1; i < rounds; i++) {
      digest = hmac.convert(digest).bytes;
    }
    return digest;
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static String _hex(List<int> bytes) =>
      bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();

  static List<int>? _unhex(String value) {
    if (value.length.isOdd || !RegExp(r'^[a-f0-9]+$').hasMatch(value)) {
      return null;
    }
    return [
      for (var i = 0; i < value.length; i += 2)
        int.tryParse(value.substring(i, i + 2), radix: 16) ?? -1,
    ];
  }
}

class ParentPinGuard {
  const ParentPinGuard({this.failedAttempts = 0, this.lockedUntil});

  final int failedAttempts;
  final DateTime? lockedUntil;

  bool isLocked(DateTime now) =>
      lockedUntil != null && lockedUntil!.isAfter(now);
  int remainingSeconds(DateTime now) =>
      isLocked(now) ? lockedUntil!.difference(now).inSeconds.clamp(1, 3600) : 0;

  String encode() => jsonEncode({
    'failedAttempts': failedAttempts,
    'lockedUntil': lockedUntil?.toUtc().toIso8601String(),
  });

  static ParentPinGuard tryDecode(String? encoded) {
    if (encoded == null) return const ParentPinGuard();
    try {
      final map = jsonDecode(encoded) as Map<String, dynamic>;
      final failed = (map['failedAttempts'] as num?)?.toInt();
      final locked = map['lockedUntil'] is String
          ? DateTime.tryParse(map['lockedUntil'] as String)
          : null;
      if (failed == null || failed < 0 || failed > 100) {
        return const ParentPinGuard();
      }
      return ParentPinGuard(failedAttempts: failed, lockedUntil: locked);
    } on Object {
      return const ParentPinGuard();
    }
  }
}

class PinCheck {
  const PinCheck._({
    required this.success,
    this.remainingAttempts = ParentPin.maxAttempts,
    this.lockSeconds = 0,
    this.message = '',
  });

  factory PinCheck.ok() => const PinCheck._(success: true);
  factory PinCheck.locked(int seconds) => PinCheck._(
    success: false,
    remainingAttempts: 0,
    lockSeconds: seconds,
    message: '尝试次数过多，请在 $seconds 秒后再试。',
  );
  factory PinCheck.wrong(int remaining) => PinCheck._(
    success: false,
    remainingAttempts: remaining,
    message: remaining == 0 ? '尝试次数过多，已暂时锁定。' : '家长 PIN 不正确，还可尝试 $remaining 次。',
  );
  factory PinCheck.unavailable() => const PinCheck._(
    success: false,
    remainingAttempts: 0,
    message: '本机家长 PIN 配置异常，暂时无法解锁；请先不要清除应用数据，并保留当前档案。',
  );

  final bool success;
  final int remainingAttempts;
  final int lockSeconds;
  final String message;
}
