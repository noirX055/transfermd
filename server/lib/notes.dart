import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import 'http_helpers.dart';

/// Базовый CRUD-модуль шаблона (notes) с пагинацией, поиском и изоляцией чужих записей через 404.
class NotesModule {
  NotesModule(this.db);

  final Database db;

  Map<String, dynamic> _rowToMap(Row r) => {
        'id': r['id'] as int,
        'title': r['title'] as String,
        'content': r['content'] as String,
        'createdAt': r['created_at'] as String,
      };

  Future<void> handleCollection(HttpRequest req, int userId) async {
    if (req.method == 'GET') {
      final (page, limit, search) = parseListQuery(req.uri);
      final offset = (page - 1) * limit;

      if (search.isEmpty) {
        final total = db
            .select(
              'SELECT COUNT(*) AS c FROM notes WHERE user_id = ?',
              [userId],
            )
            .first['c'] as int;
        final rows = db.select(
          'SELECT * FROM notes WHERE user_id = ? ORDER BY id DESC LIMIT ? OFFSET ?',
          [userId, limit, offset],
        );
        return sendJson(req, 200, {
          'items': rows.map(_rowToMap).toList(),
          'page': page,
          'limit': limit,
          'total': total,
        });
      }

      // Кириллица-безопасный регистронезависимый поиск на стороне сервера
      final needle = search.toLowerCase();
      final allUserRows = db.select(
        'SELECT * FROM notes WHERE user_id = ? ORDER BY id DESC',
        [userId],
      );
      final matched = allUserRows.where((r) {
        final t = (r['title'] as String).toLowerCase();
        final c = (r['content'] as String).toLowerCase();
        return t.contains(needle) || c.contains(needle);
      }).toList();
      final slice = matched.skip(offset).take(limit).map(_rowToMap).toList();

      return sendJson(req, 200, {
        'items': slice,
        'page': page,
        'limit': limit,
        'total': matched.length,
      });
    }

    if (req.method == 'POST') {
      final body = await readJsonObject(req);
      if (body == null) {
        return sendError(req, 400, 'VALIDATION_ERROR', 'Invalid JSON body');
      }
      final title = (body['title'] as Object?)?.toString().trim() ?? '';
      final content = (body['content'] as Object?)?.toString() ?? '';
      if (title.isEmpty) {
        return sendError(req, 400, 'VALIDATION_ERROR', 'Title is required');
      }
      final now = DateTime.now().toUtc().toIso8601String();
      db.execute(
        'INSERT INTO notes (user_id, title, content, created_at) VALUES (?, ?, ?, ?)',
        [userId, title, content, now],
      );
      final id = db.lastInsertRowId;
      final created = db.select('SELECT * FROM notes WHERE id = ?', [id]).first;
      return sendJson(req, 201, _rowToMap(created));
    }

    return sendError(req, 405, 'METHOD_NOT_ALLOWED', 'Method not allowed');
  }

  Future<void> handleItem(HttpRequest req, int userId, int noteId) async {
    final existing = db.select(
      'SELECT * FROM notes WHERE id = ? AND user_id = ?',
      [noteId, userId],
    );
    // Заметка чужого пользователя также возвращает 404 NOT_FOUND (не 403!)
    if (existing.isEmpty) {
      return sendError(req, 404, 'NOT_FOUND', 'Note not found');
    }

    if (req.method == 'GET') {
      return sendJson(req, 200, _rowToMap(existing.first));
    }

    if (req.method == 'PUT') {
      final body = await readJsonObject(req);
      if (body == null) {
        return sendError(req, 400, 'VALIDATION_ERROR', 'Invalid JSON body');
      }
      final title = (body['title'] as Object?)?.toString().trim() ?? '';
      final content = (body['content'] as Object?)?.toString() ?? '';
      if (title.isEmpty) {
        return sendError(req, 400, 'VALIDATION_ERROR', 'Title is required');
      }
      db.execute(
        'UPDATE notes SET title = ?, content = ? WHERE id = ? AND user_id = ?',
        [title, content, noteId, userId],
      );
      final updated = db.select('SELECT * FROM notes WHERE id = ?', [noteId]).first;
      return sendJson(req, 200, _rowToMap(updated));
    }

    if (req.method == 'DELETE') {
      db.execute(
        'DELETE FROM notes WHERE id = ? AND user_id = ?',
        [noteId, userId],
      );
      return sendJson(req, 204, null);
    }

    return sendError(req, 405, 'METHOD_NOT_ALLOWED', 'Method not allowed');
  }
}
