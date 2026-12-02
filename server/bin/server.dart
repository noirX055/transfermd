import 'dart:io';

import 'package:transfer_md_server/auth.dart';
import 'package:transfer_md_server/db.dart';
import 'package:transfer_md_server/files.dart';
import 'package:transfer_md_server/http_helpers.dart';
import 'package:transfer_md_server/notes.dart';
import 'package:transfer_md_server/orders.dart';
import 'package:transfer_md_server/trips.dart';

Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '8080') ?? 8080;
  final jwtSecret =
      Platform.environment['JWT_SECRET'] ?? 'dev-secret-pam-2026';

  final db = openAppDatabase('app.db');
  final auth = AuthModule(db, jwtSecret: jwtSecret);
  final notes = NotesModule(db);
  final files = FilesModule(db);
  final trips = TripsModule(db);
  final orders = OrdersModule(db);

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout.writeln(
    'transfer.md server listening on http://localhost:$port (SQLite: app.db)',
  );

  await for (final req in server) {
    if (req.method == 'OPTIONS') {
      applyCors(req.response);
      req.response.statusCode = 204;
      await req.response.close();
      continue;
    }

    final segs = req.uri.pathSegments;

    if (req.method == 'GET' && segs.length == 1 && segs[0] == 'health') {
      await sendJson(req, 200, {'status': 'ok'});
      continue;
    }

    if (req.method == 'POST' && segs.length == 2 && segs[0] == 'auth') {
      if (segs[1] == 'register') {
        await auth.handleRegister(req);
        continue;
      }
      if (segs[1] == 'login') {
        await auth.handleLogin(req);
        continue;
      }
    }

    if (req.method == 'GET' && segs.length == 2 && segs[0] == 'files') {
      final id = int.tryParse(segs[1]);
      if (id == null) {
        await sendError(req, 404, 'NOT_FOUND', 'File not found');
      } else {
        await files.handleDownload(req, id);
      }
      continue;
    }

    final userId = auth.verifyRequestUserId(req);
    if (userId == null) {
      await sendError(req, 401, 'UNAUTHORIZED', 'Missing or invalid token');
      continue;
    }

    if (req.method == 'POST' && segs.length == 1 && segs[0] == 'files') {
      await files.handleUpload(req, userId);
      continue;
    }

    if (segs.isNotEmpty && segs[0] == 'notes') {
      if (segs.length == 1) {
        await notes.handleCollection(req, userId);
        continue;
      }
      if (segs.length == 2) {
        final id = int.tryParse(segs[1]);
        if (id == null) {
          await sendError(req, 404, 'NOT_FOUND', 'Note not found');
        } else {
          await notes.handleItem(req, userId, id);
        }
        continue;
      }
    }

    if (segs.isNotEmpty && segs[0] == 'trips') {
      if (segs.length == 1) {
        await trips.handleCollection(req, userId);
        continue;
      }
      if (segs.length == 2) {
        final id = int.tryParse(segs[1]);
        if (id == null) {
          await sendError(req, 404, 'NOT_FOUND', 'Trip not found');
        } else {
          await trips.handleItem(req, userId, id);
        }
        continue;
      }
    }

    if (segs.isNotEmpty && segs[0] == 'orders') {
      if (segs.length == 1) {
        await orders.handleCollection(req, userId);
        continue;
      }
      if (segs.length == 2) {
        final id = int.tryParse(segs[1]);
        if (id == null) {
          await sendError(req, 404, 'NOT_FOUND', 'Order not found');
        } else {
          await orders.handleItem(req, userId, id);
        }
        continue;
      }
    }

    await sendError(req, 404, 'NOT_FOUND', 'Endpoint not found');
  }
}
