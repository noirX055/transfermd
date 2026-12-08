import 'dart:convert';

import 'package:http/http.dart' as http;

/// Переводит стандартный конверт ошибки backend-а `{"error":{"code":"...","message":"..."}}`
/// в понятное русское сообщение для пользователя (L5 Задание 3.2).
String apiMessage(http.Response res) {
  try {
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final err = body['error'] as Map<String, dynamic>;
    final code = err['code'] as String;
    return switch (code) {
      'VALIDATION_ERROR' => 'Отправленные данные недействительны',
      'UNAUTHORIZED' => 'Неверный email или пароль',
      'EMAIL_TAKEN' => 'Аккаунт с этим email уже существует',
      'NOT_FOUND' => 'Запись не существует',
      _ => 'Ошибка сервера ($code)',
    };
  } on FormatException {
    return 'Ошибка сервера (${res.statusCode})';
  } on TypeError {
    return 'Ошибка сервера (${res.statusCode})';
  }
}
