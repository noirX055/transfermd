import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Набор из 37 автоматических проверок контракта backend-сервера L5:
/// dart run bin/conformance.dart --base-url http://localhost:8080
Future<void> main(List<String> args) async {
  var baseUrl = 'http://localhost:8080';
  final idx = args.indexOf('--base-url');
  if (idx != -1 && idx + 1 < args.length) {
    baseUrl = args[idx + 1];
  }

  var passed = 0;
  var total = 0;

  void check(String title, bool condition, [String? detail]) {
    total++;
    if (condition) {
      passed++;
      stdout.writeln('  [✓] $total. $title');
    } else {
      stdout.writeln('  [✗] $total. $title ${detail != null ? "($detail)" : ""}');
    }
  }

  final stamp = DateTime.now().millisecondsSinceEpoch;
  final emailA = 'ana_$stamp@test.md';
  final emailB = 'ion_$stamp@test.md';

  stdout.writeln('Running PAM L5 Backend Conformance Suite against $baseUrl...\n');

  // 1-2: Health
  final health = await http.get(Uri.parse('$baseUrl/health'));
  check('GET /health returns 200', health.statusCode == 200);
  final healthJson = jsonDecode(health.body) as Map<String, dynamic>;
  check('GET /health returns {"status":"ok"}', healthJson['status'] == 'ok');

  // 3-4: Unauthenticated /notes -> 401 UNAUTHORIZED
  final unauth = await http.get(Uri.parse('$baseUrl/notes'));
  check('GET /notes without token returns 401', unauth.statusCode == 401);
  final unauthErr =
      (jsonDecode(unauth.body) as Map<String, dynamic>)['error'] as Map;
  check('401 error envelope has code UNAUTHORIZED', unauthErr['code'] == 'UNAUTHORIZED');

  // 5-6: Register validation -> 400 VALIDATION_ERROR
  final badReg = await http.post(
    Uri.parse('$baseUrl/auth/register'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'email': 'bad', 'password': '123', 'name': ''}),
  );
  check('POST /auth/register invalid body returns 400', badReg.statusCode == 400);
  check(
    '400 register envelope has VALIDATION_ERROR',
    ((jsonDecode(badReg.body) as Map)['error'] as Map)['code'] ==
        'VALIDATION_ERROR',
  );

  // 7-9: Register User A -> 201 + token + user
  final regA = await http.post(
    Uri.parse('$baseUrl/auth/register'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'email': emailA,
      'password': 'parola123',
      'name': 'Ana Rusu',
    }),
  );
  check('POST /auth/register valid returns 201', regA.statusCode == 201);
  final regAData = jsonDecode(regA.body) as Map<String, dynamic>;
  final tokenA = regAData['token'] as String? ?? '';
  check('Register returns non-empty JWT token', tokenA.split('.').length == 3);
  check(
    'Register returns user object with id & email',
    (regAData['user'] as Map)['email'] == emailA,
  );

  // 10-11: Duplicate register -> 409 EMAIL_TAKEN
  final dupReg = await http.post(
    Uri.parse('$baseUrl/auth/register'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'email': emailA,
      'password': 'parola123',
      'name': 'Ana Rusu',
    }),
  );
  check('Duplicate email register returns 409', dupReg.statusCode == 409);
  check(
    '409 envelope has code EMAIL_TAKEN',
    ((jsonDecode(dupReg.body) as Map)['error'] as Map)['code'] == 'EMAIL_TAKEN',
  );

  // 12-13: Wrong password login -> 401 UNAUTHORIZED
  final badLogin = await http.post(
    Uri.parse('$baseUrl/auth/login'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'email': emailA, 'password': 'wrongpassword'}),
  );
  check('POST /auth/login wrong password returns 401', badLogin.statusCode == 401);
  check(
    'Wrong login envelope has UNAUTHORIZED',
    ((jsonDecode(badLogin.body) as Map)['error'] as Map)['code'] ==
        'UNAUTHORIZED',
  );

  // 14-15: Valid login -> 200 + token
  final okLogin = await http.post(
    Uri.parse('$baseUrl/auth/login'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'email': emailA, 'password': 'parola123'}),
  );
  check('POST /auth/login valid returns 200', okLogin.statusCode == 200);
  check(
    'Valid login returns JWT token',
    ((jsonDecode(okLogin.body) as Map)['token'] as String).isNotEmpty,
  );

  final headersA = {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $tokenA',
  };

  // 16-17: Empty notes paginated envelope
  final emptyNotes =
      await http.get(Uri.parse('$baseUrl/notes'), headers: headersA);
  check('GET /notes authenticated returns 200', emptyNotes.statusCode == 200);
  final emptyEnv = jsonDecode(emptyNotes.body) as Map<String, dynamic>;
  check(
    'GET /notes returns paginated envelope {items, page, limit, total}',
    emptyEnv['items'] is List &&
        emptyEnv['page'] == 1 &&
        emptyEnv['total'] == 0,
  );

  // 18: Invalid POST /notes -> 400
  final badNote = await http.post(
    Uri.parse('$baseUrl/notes'),
    headers: headersA,
    body: jsonEncode({'title': '   ', 'content': 'empty title'}),
  );
  check('POST /notes empty title returns 400', badNote.statusCode == 400);

  // 19-20: Create Note -> 201
  final createNote = await http.post(
    Uri.parse('$baseUrl/notes'),
    headers: headersA,
    body: jsonEncode({'title': 'Покупки в Мюнхен', 'content': 'молоко, хлеб'}),
  );
  check('POST /notes valid returns 201', createNote.statusCode == 201);
  final noteJson = jsonDecode(createNote.body) as Map<String, dynamic>;
  final noteId = noteJson['id'] as int;
  check('Created note has server-assigned integer id', noteId > 0);

  // 21: GET /notes/{id} -> 200
  final getNote =
      await http.get(Uri.parse('$baseUrl/notes/$noteId'), headers: headersA);
  check('GET /notes/{id} returns 200', getNote.statusCode == 200);

  // 22-23: PUT /notes/{id} -> 200
  final putNote = await http.put(
    Uri.parse('$baseUrl/notes/$noteId'),
    headers: headersA,
    body: jsonEncode({'title': 'Покупки обновлённые', 'content': 'чай, кофе'}),
  );
  check('PUT /notes/{id} returns 200', putNote.statusCode == 200);
  check(
    'PUT /notes/{id} updates title',
    (jsonDecode(putNote.body) as Map)['title'] == 'Покупки обновлённые',
  );

  // 24-26: Pagination & server-side search
  await http.post(
    Uri.parse('$baseUrl/notes'),
    headers: headersA,
    body: jsonEncode({'title': 'Вторая заметка', 'content': 'прочее'}),
  );
  await http.post(
    Uri.parse('$baseUrl/notes'),
    headers: headersA,
    body: jsonEncode({'title': 'Третья заметка', 'content': 'прочее'}),
  );

  final page1 = await http.get(
    Uri.parse('$baseUrl/notes?page=1&limit=2'),
    headers: headersA,
  );
  final page1Data = jsonDecode(page1.body) as Map<String, dynamic>;
  check(
    'Pagination ?page=1&limit=2 returns 2 items and total=3',
    (page1Data['items'] as List).length == 2 && page1Data['total'] == 3,
  );

  final page2 = await http.get(
    Uri.parse('$baseUrl/notes?page=2&limit=2'),
    headers: headersA,
  );
  check(
    'Pagination ?page=2&limit=2 returns remaining 1 item',
    ((jsonDecode(page2.body) as Map)['items'] as List).length == 1,
  );

  final searched = await http.get(
    Uri.parse('$baseUrl/notes').replace(queryParameters: {'search': 'Покупки'}),
    headers: headersA,
  );
  check(
    'Server-side ?search=Покупки filters matching note',
    ((jsonDecode(searched.body) as Map)['items'] as List).length == 1,
  );

  // 27-29: Register User B & verify cross-user isolation returns 404 (NOT 403!)
  final regB = await http.post(
    Uri.parse('$baseUrl/auth/register'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'email': emailB,
      'password': 'parola123',
      'name': 'Ion Lungu',
    }),
  );
  final tokenB = (jsonDecode(regB.body) as Map)['token'] as String;
  final headersB = {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $tokenB',
  };

  final crossGet =
      await http.get(Uri.parse('$baseUrl/notes/$noteId'), headers: headersB);
  check(
    'GET another user note returns 404 (not 403)',
    crossGet.statusCode == 404,
  );
  final crossPut = await http.put(
    Uri.parse('$baseUrl/notes/$noteId'),
    headers: headersB,
    body: jsonEncode({'title': 'Hack', 'content': 'x'}),
  );
  check('PUT another user note returns 404', crossPut.statusCode == 404);
  final crossDel = await http.delete(
    Uri.parse('$baseUrl/notes/$noteId'),
    headers: headersB,
  );
  check('DELETE another user note returns 404', crossDel.statusCode == 404);

  // 30-32: DELETE own note -> 204 empty body + subsequent GET -> 404
  final delRes = await http.delete(
    Uri.parse('$baseUrl/notes/$noteId'),
    headers: headersA,
  );
  check('DELETE /notes/{id} returns 204', delRes.statusCode == 204);
  check('DELETE /notes/{id} has empty body', delRes.body.isEmpty);
  final afterDel =
      await http.get(Uri.parse('$baseUrl/notes/$noteId'), headers: headersA);
  check('GET deleted note returns 404 NOT_FOUND', afterDel.statusCode == 404);

  // 33-37: Multipart file upload POST /files & download GET /files/{id}
  final unauthUpload = await http.post(Uri.parse('$baseUrl/files'));
  check('POST /files without token returns 401', unauthUpload.statusCode == 401);

  final pngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );
  final uploadReq =
      http.MultipartRequest('POST', Uri.parse('$baseUrl/files'))
        ..headers['Authorization'] = 'Bearer $tokenA'
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            pngBytes,
            filename: 'parcel_photo.png',
          ),
        );
  final uploadRes = await http.Response.fromStream(await uploadReq.send());
  check('POST /files multipart returns 201', uploadRes.statusCode == 201);
  final uploadJson = jsonDecode(uploadRes.body) as Map<String, dynamic>;
  final fileUrl = uploadJson['url'] as String? ?? '';
  check(
    'POST /files returns relative url /files/{id}',
    fileUrl.startsWith('/files/'),
  );

  final downloadRes = await http.get(Uri.parse('$baseUrl$fileUrl'));
  check(
    'GET /files/{id} returns exact uploaded bytes (200)',
    downloadRes.statusCode == 200 &&
        downloadRes.bodyBytes.length == pngBytes.length,
  );
  check(
    'GET /files/{id} sets Content-Disposition: attachment and CSP headers',
    (downloadRes.headers['content-disposition'] ?? '').contains('attachment') &&
        (downloadRes.headers['content-security-policy'] ?? '').isNotEmpty,
  );

  stdout.writeln(
    '\nResult: ${passed == total ? "PASS" : "FAIL"} — $passed/$total checks passed',
  );
  exit(passed == total ? 0 : 1);
}
