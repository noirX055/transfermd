# transfer.md Backend Server (PAM — Лабораторная работа № 5)

Выбранный язык backend-порта: **Dart** (`dart:io` HttpServer + `SQLite` `app.db` + `HS256 JWT`).

## Запуск сервера (одной командой)

```bash
cd server && dart pub get && dart run
```

- По умолчанию слушает порт `8080` (переопределяется переменной среды `PORT`).
- Секрет подписи JWT задаётся переменной `JWT_SECRET` (по умолчанию `dev-secret-pam-2026`). Для проверки сценария `401 Unauthorized` на защите перезапустите сервер с другим ключом:
  ```powershell
  $env:JWT_SECRET="alt-secret"; dart run
  ```
- База данных `app.db` создаётся автоматически при первом запуске и предзаполняется 26 реалистичными рейсами Молдова ↔ Европа (Пассажиры, Посылки, Трал, Трансфер) для демонстрации серверной пагинации и поиска.

## Проверка набора тестов соответствия (Conformance Suite)

При запущенном сервере выполните во втором терминале:

```bash
cd server && dart run bin/conformance.dart --base-url http://localhost:8080
```

## Маршруты API

- `GET /health` — проверка работоспособности (`{"status":"ok"}`)
- `POST /auth/register` — регистрация (`201` + JWT `token`, `400 VALIDATION_ERROR`, `409 EMAIL_TAKEN`)
- `POST /auth/login` — вход (`200` + JWT `token`, `401 UNAUTHORIZED`)
- `GET / POST /notes`, `GET / PUT / DELETE /notes/{id}` — базовый модуль шаблона (изоляция по `user_id` через `404`)
- `POST /files`, `GET /files/{id}` — загрузка и раздача файлов (`multipart/form-data`, лимит 5 МБ, `Content-Disposition: attachment` + `CSP`)
- `GET / POST /trips`, `GET / PUT / DELETE /trips/{id}` — каталог рейсов `transfer.md` (`?page=&limit=&search=`)
- `GET / POST /orders`, `GET / PUT / DELETE /orders/{id}` — персональные заявки/ордера пользователя (`user_id`, `?page=&limit=&search=`, `imageUrl`)
