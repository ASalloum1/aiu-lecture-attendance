import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/helpers.dart';
import 'package:flutter/foundation.dart';

class PasswordHash {
  static const iterations = 600000;
  static final _algorithm = Pbkdf2.hmacSha256(
    iterations: iterations,
    bits: 256,
  );

  static Future<String> create(String password) async {
    if (password.isEmpty) throw ArgumentError('Empty password');
    final salt = randomBytes(16);
    final hash = await compute(_derive, (
      password,
      salt,
    ), debugLabel: 'PasswordHash');
    return 'pbkdf2-sha256\$$iterations\$${base64Encode(salt)}\$${base64Encode(hash)}';
  }

  static Future<bool> verify(String password, String encoded) async {
    if (password.isEmpty) return false;
    try {
      final parts = encoded.split(r'$');
      if (parts.length != 4 ||
          parts[0] != 'pbkdf2-sha256' ||
          parts[1] != '$iterations') {
        return false;
      }
      final salt = base64Decode(parts[2]);
      final expected = base64Decode(parts[3]);
      if (salt.length != 16 || expected.length != 32) return false;
      final actual = await compute(_derive, (
        password,
        salt,
      ), debugLabel: 'PasswordHash');
      var difference = 0;
      for (var i = 0; i < expected.length; i++) {
        difference |= expected[i] ^ actual[i];
      }
      return difference == 0;
    } on FormatException {
      return false;
    }
  }

  static Future<List<int>> _derive((String, List<int>) input) async {
    final key = await _algorithm.deriveKeyFromPassword(
      password: input.$1,
      nonce: input.$2,
    );
    return key.extractBytes();
  }
}
