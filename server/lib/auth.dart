import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';

import 'http_helpers.dart';

/// Аутентификация /auth/register, /auth/login и проверка подписи HS256 JWT.
class AuthModule {
  AuthModule(this.db, {required this.jwtSecret});

  final Database db;
  final String jwtSecret;

  String _hashPassword(String password, String emailSalt) {
    final bytes = utf8.encode('${emailSalt.toLowerCase()}::$password::pam2026');
    return sha256.convert(bytes).toString();
  }

  String signToken(int userId, String email) {
    final header = base64Url
        .encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'})))
        .replaceAll('=', '');
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final payload = base64Url
        .encode(
          utf8.encode(
            jsonEncode({
              'sub': userId,
              'email': email,
              'iat': nowSec,
              'exp': nowSec + 86400 * 7,
            }),
          ),
        )
        .replaceAll('=', '');
    final unsigned = '$header.$payload';
    final sig = Hmac(sha256, utf8.encode(jwtSecret))
        .convert(utf8.encode(unsigned))
        .bytes;
    final sigB64 = base64Url.encode(sig).replaceAll('=', '');
    return '$unsigned.$sigB64';
  }

  int? verifyRequestUserId(HttpRequest req) {
    final authHeader = req.headers.value(HttpHeaders.authorizationHeader) ?? '';
    if (!authHeader.startsWith('Bearer ')) return null;
    final token = authHeader.substring(7).trim();
    final parts = token.split('.');
    if (parts.length != 3) return null;

    final unsigned = '${parts[0]}.${parts[1]}';
    final expectedSig = base64Url
        .encode(
          Hmac(sha256, utf8.encode(jwtSecret))
              .convert(utf8.encode(unsigned))
              .bytes,
        )
        .replaceAll('=', '');
    if (parts[2] != expectedSig) return null;

    try {
      final padded = base64Url.normalize(parts[1]);
      final payload =
          jsonDecode(utf8.decode(base64Url.decode(padded)))
              as Map<String, dynamic>;
      final exp = payload['exp'] as int?;
      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      if (exp != null && exp < nowSec) return null;
      final sub = payload['sub'] as int?;
      if (sub == null) return null;

      final exists = db.select('SELECT id FROM users WHERE id = ?', [sub]);
      if (exists.isEmpty) return null;
      return sub;
    } catch (_) {
      return null;
    }
  }

  Future<void> handleRegister(HttpRequest req) async {
    final body = await readJsonObject(req);
    if (body == null) {
      return sendError(req, 400, 'VALIDATION_ERROR', 'Invalid JSON body');
    }
    final email = (body['email'] as Object?)?.toString().trim() ?? '';
    final password = (body['password'] as Object?)?.toString() ?? '';
    final name = (body['name'] as Object?)?.toString().trim() ?? '';

    if (email.isEmpty ||
        !email.contains('@') ||
        password.length < 6 ||
        name.isEmpty) {
      return sendError(
        req,
        400,
        'VALIDATION_ERROR',
        'Valid email, password (>=6 chars) and name are required',
      );
    }

    final existing =
        db.select('SELECT id FROM users WHERE email = ?', [email]);
    if (existing.isNotEmpty) {
      return sendError(req, 409, 'EMAIL_TAKEN', 'Email is already registered');
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final hash = _hashPassword(password, email);
    db.execute(
      'INSERT INTO users (email, password_hash, name, created_at) VALUES (?, ?, ?, ?)',
      [email, hash, name, now],
    );
    final userId = db.lastInsertRowId;
    final token = signToken(userId, email);

    return sendJson(req, 201, {
      'token': token,
      'user': {
        'id': userId,
        'email': email,
        'name': name,
      },
    });
  }

  Future<void> handleLogin(HttpRequest req) async {
    final body = await readJsonObject(req);
    if (body == null) {
      return sendError(req, 400, 'VALIDATION_ERROR', 'Invalid JSON body');
    }
    final email = (body['email'] as Object?)?.toString().trim() ?? '';
    final password = (body['password'] as Object?)?.toString() ?? '';
    if (email.isEmpty || password.isEmpty) {
      return sendError(
        req,
        400,
        'VALIDATION_ERROR',
        'Email and password are required',
      );
    }

    final rows = db.select(
      'SELECT id, email, password_hash, name FROM users WHERE email = ?',
      [email],
    );
    if (rows.isEmpty) {
      return sendError(req, 401, 'UNAUTHORIZED', 'Invalid email or password');
    }
    final row = rows.first;
    final expectedHash = _hashPassword(password, row['email'] as String);
    if (row['password_hash'] != expectedHash) {
      return sendError(req, 401, 'UNAUTHORIZED', 'Invalid email or password');
    }

    final userId = row['id'] as int;
    final token = signToken(userId, row['email'] as String);
    return sendJson(req, 200, {
      'token': token,
      'user': {
        'id': userId,
        'email': row['email'],
        'name': row['name'],
      },
    });
  }
}
