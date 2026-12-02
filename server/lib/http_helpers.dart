import 'dart:convert';
import 'dart:io';

/// Общие HTTP-утилиты и стандартизированный конверт ошибок {"error":{"code":...,"message":...}}.
void applyCors(HttpResponse res) {
  res.headers.set('Access-Control-Allow-Origin', '*');
  res.headers.set(
    'Access-Control-Allow-Methods',
    'GET, POST, PUT, DELETE, OPTIONS',
  );
  res.headers.set(
    'Access-Control-Allow-Headers',
    'Content-Type, Authorization',
  );
}

Future<void> sendJson(
  HttpRequest req,
  int statusCode,
  Object? body,
) async {
  applyCors(req.response);
  req.response.statusCode = statusCode;
  if (statusCode == 204 || body == null) {
    await req.response.close();
    return;
  }
  req.response.headers.contentType = ContentType.json;
  req.response.write(jsonEncode(body));
  await req.response.close();
}

Future<void> sendError(
  HttpRequest req,
  int statusCode,
  String code,
  String message,
) {
  return sendJson(req, statusCode, {
    'error': {
      'code': code,
      'message': message,
    },
  });
}

Future<Map<String, dynamic>?> readJsonObject(HttpRequest req) async {
  try {
    final raw = await utf8.decoder.bind(req).join();
    if (raw.trim().isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    return null;
  } catch (_) {
    return null;
  }
}

(int page, int limit, String search) parseListQuery(Uri uri) {
  final rawPage = int.tryParse(uri.queryParameters['page'] ?? '1') ?? 1;
  final rawLimit = int.tryParse(uri.queryParameters['limit'] ?? '20') ?? 20;
  final page = rawPage < 1 ? 1 : rawPage;
  final limit = rawLimit.clamp(1, 100);
  final search = (uri.queryParameters['search'] ?? '').trim();
  return (page, limit, search);
}
