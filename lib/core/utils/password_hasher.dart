import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Salted PBKDF2-HMAC-SHA256 password hasher for offline credential storage.
abstract final class PasswordHasher {
  static const String _algorithm = 'pbkdf2_sha256';
  static const int defaultIterations = 10000;
  static const int _saltLengthBytes = 16;
  static const int _keyLengthBytes = 32;

  static String hash(
    String password, {
    int iterations = defaultIterations,
    Uint8List? salt,
  }) {
    if (password.isEmpty) {
      throw ArgumentError.value(password, 'password', 'Cannot be empty');
    }
    if (iterations < 1000) {
      throw ArgumentError.value(
        iterations,
        'iterations',
        'Must be at least 1000',
      );
    }

    final effectiveSalt = salt ?? _generateSalt(_saltLengthBytes);
    final derived = _pbkdf2HmacSha256(
      passwordBytes: utf8.encode(password),
      salt: effectiveSalt,
      iterations: iterations,
      keyLength: _keyLengthBytes,
    );

    return '$_algorithm\$$iterations\$${_toHex(effectiveSalt)}\$${_toHex(derived)}';
  }

  static bool verify(String password, String storedHash) {
    if (password.isEmpty || storedHash.isEmpty) {
      return false;
    }

    final parts = storedHash.split(r'$');
    if (parts.length != 4 || parts[0] != _algorithm) {
      return false;
    }

    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations <= 0) {
      return false;
    }

    final salt = _fromHex(parts[2]);
    final expected = _fromHex(parts[3]);
    if (salt == null || expected == null || expected.isEmpty) {
      return false;
    }

    final actual = _pbkdf2HmacSha256(
      passwordBytes: utf8.encode(password),
      salt: salt,
      iterations: iterations,
      keyLength: expected.length,
    );

    return _constantTimeEquals(actual, expected);
  }

  static Uint8List _generateSalt(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => random.nextInt(256)),
    );
  }

  static Uint8List _pbkdf2HmacSha256({
    required List<int> passwordBytes,
    required Uint8List salt,
    required int iterations,
    required int keyLength,
  }) {
    final hmac = Hmac(sha256, passwordBytes);
    const hashLen = 32;
    final blockCount = (keyLength + hashLen - 1) ~/ hashLen;
    final output = Uint8List(blockCount * hashLen);

    for (var blockIndex = 1; blockIndex <= blockCount; blockIndex++) {
      final blockBytes = Uint8List(salt.length + 4)
        ..setRange(0, salt.length, salt)
        ..[salt.length] = (blockIndex >> 24) & 0xff
        ..[salt.length + 1] = (blockIndex >> 16) & 0xff
        ..[salt.length + 2] = (blockIndex >> 8) & 0xff
        ..[salt.length + 3] = blockIndex & 0xff;

      var u = Uint8List.fromList(hmac.convert(blockBytes).bytes);
      final t = Uint8List.fromList(u);

      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < hashLen; j++) {
          t[j] ^= u[j];
        }
      }

      output.setRange((blockIndex - 1) * hashLen, blockIndex * hashLen, t);
    }

    return Uint8List.sublistView(output, 0, keyLength);
  }

  static bool _constantTimeEquals(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static String _toHex(Uint8List bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static Uint8List? _fromHex(String hex) {
    if (hex.length.isOdd) return null;
    final result = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < result.length; i++) {
      final byte = int.tryParse(hex.substring(i * 2, i * 2 + 2), radix: 16);
      if (byte == null) return null;
      result[i] = byte;
    }
    return result;
  }
}
