import 'dart:io';
import 'dart:typed_data';

import 'package:mime/mime.dart';
import 'package:sqlite3/sqlite3.dart';

import 'http_helpers.dart';

/// Модуль загрузки файлов POST /files (multipart/form-data, поле file, лимит 5 МБ)
/// и выдачи GET /files/{id} с Content-Disposition: attachment и CSP против stored XSS.
class FilesModule {
  FilesModule(this.db);

  final Database db;
  static const int maxBytes = 5 * 1024 * 1024;

  Future<void> handleUpload(HttpRequest req, int userId) async {
    final ct = req.headers.contentType;
    final boundary = ct?.parameters['boundary'];
    if (ct == null || ct.primaryType != 'multipart' || boundary == null) {
      return sendError(
        req,
        400,
        'VALIDATION_ERROR',
        'Expected multipart/form-data request',
      );
    }

    try {
      String? filename;
      String contentType = 'application/octet-stream';
      Uint8List? fileBytes;

      final parts = MimeMultipartTransformer(boundary).bind(req);
      await for (final part in parts) {
        final disposition = part.headers['content-disposition'] ?? '';
        if (!disposition.contains('name="file"')) {
          await part.drain<void>();
          continue;
        }
        final fnMatch = RegExp(r'filename="([^"]*)"').firstMatch(disposition);
        filename = fnMatch?.group(1)?.trim();
        contentType = part.headers['content-type'] ??
            lookupMimeType(filename ?? '') ??
            'application/octet-stream';

        final builder = BytesBuilder(copy: false);
        await for (final chunk in part) {
          builder.add(chunk);
          if (builder.length > maxBytes) {
            return sendError(
              req,
              400,
              'VALIDATION_ERROR',
              'File exceeds maximum allowed size of 5 MB',
            );
          }
        }
        fileBytes = builder.takeBytes();
      }

      if (fileBytes == null || fileBytes.isEmpty) {
        return sendError(
          req,
          400,
          'VALIDATION_ERROR',
          'Multipart field "file" is required and must not be empty',
        );
      }

      final safeName = (filename == null || filename.isEmpty)
          ? 'upload.bin'
          : filename.replaceAll(RegExp(r'[^\w.\-]'), '_');
      final now = DateTime.now().toUtc().toIso8601String();

      db.execute(
        'INSERT INTO files (user_id, filename, content_type, size, bytes, created_at) VALUES (?, ?, ?, ?, ?, ?)',
        [userId, safeName, contentType, fileBytes.length, fileBytes, now],
      );
      final id = db.lastInsertRowId;

      return sendJson(req, 201, {
        'id': id,
        'url': '/files/$id',
        'filename': safeName,
        'contentType': contentType,
        'size': fileBytes.length,
      });
    } catch (_) {
      return sendError(
        req,
        400,
        'VALIDATION_ERROR',
        'Malformed multipart payload',
      );
    }
  }

  Future<void> handleDownload(HttpRequest req, int fileId) async {
    final rows = db.select('SELECT * FROM files WHERE id = ?', [fileId]);
    if (rows.isEmpty) {
      return sendError(req, 404, 'NOT_FOUND', 'File not found');
    }
    final row = rows.first;
    final bytes = row['bytes'] as Uint8List;
    final filename = row['filename'] as String;
    final contentType = row['content_type'] as String;

    applyCors(req.response);
    req.response.statusCode = 200;
    req.response.headers.set('Content-Type', contentType);
    req.response.headers.set(
      'Content-Disposition',
      'attachment; filename="$filename"',
    );
    req.response.headers.set(
      'Content-Security-Policy',
      "default-src 'none'; sandbox",
    );
    req.response.contentLength = bytes.length;
    req.response.add(bytes);
    await req.response.close();
  }
}
