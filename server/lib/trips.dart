import 'dart:convert';
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import 'http_helpers.dart';

/// Серверный CRUD-модуль каталога рейсов /trips (L5 Задание 2)
/// с автозаполнением 26 реалистичных рейсов Молдова ↔ Европа для демонстрации пагинации и поиска.
class TripsModule {
  TripsModule(this.db) {
    _initSchemaAndSeed();
  }

  final Database db;

  void _initSchemaAndSeed() {
    db.execute('''
      CREATE TABLE IF NOT EXISTS trips (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        service_type TEXT NOT NULL,
        origin_city TEXT NOT NULL,
        destination_city TEXT NOT NULL,
        departure_date TEXT NOT NULL,
        departure_time TEXT NOT NULL,
        arrival_time TEXT NOT NULL,
        duration TEXT NOT NULL,
        carrier_name TEXT NOT NULL,
        rating REAL NOT NULL DEFAULT 4.9,
        vehicle TEXT NOT NULL,
        plate_number TEXT NOT NULL,
        price_eur REAL NOT NULL,
        seats_left INTEGER NOT NULL,
        stops_json TEXT NOT NULL DEFAULT '[]',
        created_at TEXT NOT NULL
      );
    ''');

    final count =
        db.select('SELECT COUNT(*) AS c FROM trips').first['c'] as int;
    if (count > 0) return;

    final now = DateTime.now().toUtc().toIso8601String();
    final seed = <(
      String type,
      String origin,
      String dest,
      String date,
      String dep,
      String arr,
      String dur,
      String carrier,
      double rating,
      String vehicle,
      String plate,
      double price,
      int seats,
      List<String> stops,
    )>[
      ('passengers', 'Кишинёв, Молдова', 'Мюнхен, Германия', 'Пт, 16 окт', '07:30', '05:15', '21 ч 45 м', 'EuroShuttle MD · Ion Turcanu', 4.9, 'Mercedes-Benz Sprinter 319 VIP', 'C AA 770', 110, 5, ['Кишинёв', 'Яссы', 'Клуж-Напока', 'Будапешт', 'Вена', 'Мюнхен']),
      ('passengers', 'Кишинёв, Молдова', 'Франкфурт, Германия', 'Сб, 17 окт', '08:00', '08:30', '24 ч 30 м', 'MoldovaExpress · Vasile Rusu', 4.8, 'Mercedes-Benz Sprinter Tourer', 'C MR 505', 120, 4, ['Кишинёв', 'Орадя', 'Прага', 'Нюрнберг', 'Франкфурт']),
      ('passengers', 'Бельцы, Молдова', 'Вена, Австрия', 'Вс, 18 окт', '09:00', '02:00', '17 ч 00 м', 'NordTrans VIP · Andrei Lungu', 5.0, 'Mercedes-Benz V-Class Extralong', 'BL 900 VIP', 95, 4, ['Бельцы', 'Яссы', 'Тимишоара', 'Будапешт', 'Вена']),
      ('parcels', 'Кишинёв, Молдова', 'Милан, Италия', 'Пт, 16 окт', '12:00', '11:30', '23 ч 30 м', 'ItaliaParcel · Sergiu Moraru', 4.9, 'Mercedes-Benz Sprinter Cargo Maxi', 'C IT 321', 35, 18, ['Кишинёв', 'Арад', 'Любляна', 'Верона', 'Милан']),
      ('tral', 'Мюнхен, Германия', 'Кишинёв, Молдова', 'Сб, 17 окт', '06:00', '09:00', '27 ч 00 м', 'AutoTral MD · Dumitru Cebotari', 4.9, 'MAN TGL + Лафет Kässbohrer (CMR)', 'C TR 880', 680, 2, ['Мюнхен', 'Линц', 'Будапешт', 'Клуж-Напока', 'Кишинёв']),
      ('transfer', 'Кишинёв, Молдова', 'Бухарест, Румыния', 'Ежедневно', '04:30', '11:15', '6 ч 45 м', 'AeroLink Otopeni · Mihai Croitoru', 4.8, 'Mercedes-Benz V300d AMG Line', 'C AP 101', 45, 6, ['Кишинёв', 'Леушены', 'Фокшаны', 'Аэропорт Бухарест (OTP)']),
      ('passengers', 'Кишинёв, Молдова', 'Прага, Чехия', 'Пн, 19 окт', '07:00', '03:30', '20 ч 30 м', 'BohemiaLine · Alexandru Rotaru', 4.7, 'Mercedes-Benz Sprinter 519 Lux', 'C PR 412', 100, 7, ['Кишинёв', 'Черновцы', 'Краков', 'Брно', 'Прага']),
      ('passengers', 'Кагул, Молдова', 'Париж, Франция', 'Вт, 20 окт', '06:30', '14:30', '32 ч 00 м', 'FranceExpress · Nicolae Grosu', 4.9, 'Setra ComfortClass / Sprinter VIP', 'CH 777 FR', 145, 6, ['Кагул', 'Галац', 'Будапешт', 'Мюнхен', 'Страсбург', 'Париж']),
      ('passengers', 'Кишинёв, Молдова', 'Берлин, Германия', 'Ср, 21 окт', '07:15', '06:00', '22 ч 45 м', 'BerlinShuttle · Igor Munteanu', 4.9, 'Mercedes-Benz Sprinter 319 CDI', 'C DE 911', 115, 5, ['Кишинёв', 'Львов', 'Вроцлав', 'Берлин']),
      ('parcels', 'Кишинёв, Молдова', 'Франкфурт, Германия', 'Чт, 22 окт', '10:00', '11:00', '25 ч 00 м', 'CargoLine EU · Oleg Sirbu', 4.8, 'Renault Master L4H3', 'C CG 204', 30, 25, ['Кишинёв', 'Клуж-Напока', 'Вена', 'Нюрнберг', 'Франкфурт']),
      ('tral', 'Франкфурт, Германия', 'Кишинёв, Молдова', 'Пт, 23 окт', '05:30', '10:00', '28 ч 30 м', 'EuroEvacuator · Victor Bostan', 5.0, 'Iveco Daily + Трал Fitzel 2x', 'C EV 550', 720, 2, ['Франкфурт', 'Пассау', 'Будапешт', 'Орадя', 'Кишинёв']),
      ('transfer', 'Кишинёв, Молдова', 'Яссы, Румыния', 'Ежедневно', '05:00', '08:15', '3 ч 15 м', 'IasiAirport VIP · Radu Cojocaru', 4.9, 'Mercedes-Benz E-Class / V-Class', 'C IA 024', 35, 5, ['Кишинёв', 'Скулены', 'Аэропорт Яссы (IAS)']),
      ('passengers', 'Оргеев, Молдова', 'Милан, Италия', 'Сб, 24 окт', '08:00', '07:45', '23 ч 45 м', 'LombardiaBus · Marin Toma', 4.8, 'Mercedes-Benz Sprinter VIP', 'OR 303 IT', 115, 6, ['Оргеев', 'Кишинёв', 'Тимишоара', 'Триест', 'Венеция', 'Милан']),
      ('passengers', 'Бельцы, Молдова', 'Прага, Чехия', 'Вс, 25 окт', '07:45', '04:00', '20 ч 15 м', 'NordPrague · Gheorghe Russu', 4.7, 'Volkswagen Crafter VIP', 'BL 410 CZ', 95, 8, ['Бельцы', 'Сучава', 'Кошице', 'Брно', 'Прага']),
      ('parcels', 'Париж, Франция', 'Кишинёв, Молдова', 'Пн, 26 окт', '09:00', '18:00', '33 ч 00 м', 'ParisColis MD · Denis Platon', 4.9, 'Mercedes-Benz Sprinter Box', 'C FR 702', 40, 22, ['Париж', 'Реймс', 'Штутгарт', 'Мюнхен', 'Вена', 'Кишинёв']),
      ('tral', 'Берлин, Германия', 'Бельцы, Молдова', 'Вт, 27 окт', '06:00', '08:30', '26 ч 30 м', 'AutoTral Nord · Pavel Chiriac', 4.8, 'Mercedes-Benz Atego Автовоз', 'BL 808 TR', 750, 3, ['Берлин', 'Познань', 'Жешув', 'Черновцы', 'Бельцы']),
      ('transfer', 'Бельцы, Молдова', 'Яссы, Румыния', 'Ежедневно', '06:30', '09:00', '2 ч 30 м', 'NordAero Transfer · Sorin Ursu', 5.0, 'Skoda Superb Laurin & Klement', 'BL 111 AP', 30, 3, ['Бельцы', 'Скулены', 'Аэропорт Яссы (IAS)']),
      ('passengers', 'Комрат, Молдова', 'Мюнхен, Германия', 'Ср, 28 окт', '06:30', '05:30', '23 ч 00 м', 'SudExpress · Ivan Uzun', 4.9, 'Mercedes-Benz Sprinter 519 VIP', 'GE 555 DE', 110, 5, ['Комрат', 'Кагул', 'Брашов', 'Арад', 'Зальцбург', 'Мюнхен']),
      ('parcels', 'Вена, Австрия', 'Кишинёв, Молдова', 'Чт, 29 окт', '11:00', '04:30', '17 ч 30 м', 'WienExpress Colis · Artur Sandu', 4.9, 'Mercedes-Benz Vito Tourer', 'C AT 309', 25, 16, ['Вена', 'Будапешт', 'Дебрецен', 'Клуж-Напока', 'Кишинёв']),
      ('passengers', 'Кишинёв, Молдова', 'Вена, Австрия', 'Пт, 30 окт', '08:30', '01:30', '17 ч 00 м', 'DanubeVIP · Cristian Lazar', 5.0, 'Mercedes-Benz Sprinter Starlink VIP', 'C VI 999', 100, 4, ['Кишинёв', 'Яссы', 'Орадя', 'Будапешт', 'Вена']),
      ('tral', 'Милан, Италия', 'Кишинёв, Молдова', 'Сб, 31 окт', '05:00', '09:30', '28 ч 30 м', 'ItaliaAutoTral · Valeriu Dima', 4.8, 'DAF LF + Автовоз Rolfo', 'C IT 990', 790, 2, ['Милан', 'Падуя', 'Марибор', 'Будапешт', 'Кишинёв']),
      ('transfer', 'Кагул, Молдова', 'Бухарест, Румыния', 'Ежедневно', '03:30', '07:45', '4 ч 15 м', 'SudAero Otopeni · Tudor Enache', 4.9, 'Mercedes-Benz V250d Long', 'CH 220 AP', 40, 6, ['Кагул', 'Джурджулешты', 'Галац', 'Аэропорт Бухарест (OTP)']),
      ('passengers', 'Мюнхен, Германия', 'Кишинёв, Молдова', 'Вс, 1 ноя', '09:00', '06:30', '21 ч 30 м', 'EuroShuttle MD · Ion Turcanu', 4.9, 'Mercedes-Benz Sprinter 319 VIP', 'C AA 770', 110, 6, ['Мюнхен', 'Вена', 'Будапешт', 'Клуж-Напока', 'Яссы', 'Кишинёв']),
      ('parcels', 'Берлин, Германия', 'Кишинёв, Молдова', 'Пн, 2 ноя', '10:00', '09:00', '23 ч 00 м', 'CargoLine EU · Oleg Sirbu', 4.8, 'Renault Master L4H3', 'C CG 204', 30, 20, ['Берлин', 'Вроцлав', 'Краков', 'Львов', 'Кишинёв']),
      ('passengers', 'Франкфурт, Германия', 'Кишинёв, Молдова', 'Вт, 3 ноя', '08:00', '08:15', '24 ч 15 м', 'MoldovaExpress · Vasile Rusu', 4.8, 'Mercedes-Benz Sprinter Tourer', 'C MR 505', 120, 5, ['Франкфурт', 'Нюрнберг', 'Прага', 'Орадя', 'Кишинёв']),
      ('passengers', 'Париж, Франция', 'Кишинёв, Молдова', 'Ср, 4 ноя', '07:00', '15:00', '32 ч 00 м', 'FranceExpress · Nicolae Grosu', 4.9, 'Setra ComfortClass / Sprinter VIP', 'CH 777 FR', 145, 7, ['Париж', 'Страсбург', 'Мюнхен', 'Будапешт', 'Кишинёв']),
    ];

    final stmt = db.prepare('''
      INSERT INTO trips (
        service_type, origin_city, destination_city, departure_date,
        departure_time, arrival_time, duration, carrier_name, rating,
        vehicle, plate_number, price_eur, seats_left, stops_json, created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''');
    for (final s in seed) {
      stmt.execute([
        s.$1,
        s.$2,
        s.$3,
        s.$4,
        s.$5,
        s.$6,
        s.$7,
        s.$8,
        s.$9,
        s.$10,
        s.$11,
        s.$12,
        s.$13,
        jsonEncode(s.$14),
        now,
      ]);
    }
    stmt.dispose();
  }

  Map<String, dynamic> _rowToMap(Row r) {
    List<String> stops = const [];
    try {
      final decoded = jsonDecode(r['stops_json'] as String);
      if (decoded is List) {
        stops = decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}

    return {
      'id': r['id'] as int,
      'serviceType': r['service_type'] as String,
      'originCity': r['origin_city'] as String,
      'destinationCity': r['destination_city'] as String,
      'departureDate': r['departure_date'] as String,
      'departureTime': r['departure_time'] as String,
      'arrivalTime': r['arrival_time'] as String,
      'duration': r['duration'] as String,
      'carrierName': r['carrier_name'] as String,
      'rating': (r['rating'] as num).toDouble(),
      'vehicle': r['vehicle'] as String,
      'plateNumber': r['plate_number'] as String,
      'priceEur': (r['price_eur'] as num).toDouble(),
      'seatsLeft': r['seats_left'] as int,
      'stops': stops,
    };
  }

  Future<void> handleCollection(HttpRequest req, int userId) async {
    if (req.method == 'GET') {
      final (page, limit, search) = parseListQuery(req.uri);
      final offset = (page - 1) * limit;
      final needle = search.toLowerCase();

      final allRows = db.select('SELECT * FROM trips ORDER BY id ASC');
      final filtered = needle.isEmpty
          ? allRows
          : allRows.where((r) {
              final origin = (r['origin_city'] as String).toLowerCase();
              final dest = (r['destination_city'] as String).toLowerCase();
              final carrier = (r['carrier_name'] as String).toLowerCase();
              final vehicle = (r['vehicle'] as String).toLowerCase();
              return origin.contains(needle) ||
                  dest.contains(needle) ||
                  carrier.contains(needle) ||
                  vehicle.contains(needle);
            }).toList();

      final slice = filtered.skip(offset).take(limit).map(_rowToMap).toList();
      return sendJson(req, 200, {
        'items': slice,
        'page': page,
        'limit': limit,
        'total': filtered.length,
      });
    }

    if (req.method == 'POST') {
      final body = await readJsonObject(req);
      if (body == null) {
        return sendError(req, 400, 'VALIDATION_ERROR', 'Invalid JSON body');
      }
      final originCity =
          (body['originCity'] as Object?)?.toString().trim() ?? '';
      final destinationCity =
          (body['destinationCity'] as Object?)?.toString().trim() ?? '';
      final carrierName =
          (body['carrierName'] as Object?)?.toString().trim() ?? '';
      final priceEur = (body['priceEur'] as num?)?.toDouble() ?? 0;

      if (originCity.isEmpty ||
          destinationCity.isEmpty ||
          carrierName.isEmpty ||
          priceEur <= 0) {
        return sendError(
          req,
          400,
          'VALIDATION_ERROR',
          'originCity, destinationCity, carrierName and positive priceEur are required',
        );
      }

      final now = DateTime.now().toUtc().toIso8601String();
      final stops = (body['stops'] is List)
          ? (body['stops'] as List).map((e) => e.toString()).toList()
          : <String>[originCity, destinationCity];

      db.execute(
        '''
        INSERT INTO trips (
          user_id, service_type, origin_city, destination_city, departure_date,
          departure_time, arrival_time, duration, carrier_name, rating,
          vehicle, plate_number, price_eur, seats_left, stops_json, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          userId,
          (body['serviceType'] as Object?)?.toString() ?? 'passengers',
          originCity,
          destinationCity,
          (body['departureDate'] as Object?)?.toString() ?? 'Пт, 16 окт',
          (body['departureTime'] as Object?)?.toString() ?? '08:00',
          (body['arrivalTime'] as Object?)?.toString() ?? '06:00',
          (body['duration'] as Object?)?.toString() ?? '22 ч 00 м',
          carrierName,
          (body['rating'] as num?)?.toDouble() ?? 4.9,
          (body['vehicle'] as Object?)?.toString() ?? 'Mercedes-Benz Sprinter',
          (body['plateNumber'] as Object?)?.toString() ?? 'C MD 001',
          priceEur,
          (body['seatsLeft'] as num?)?.toInt() ?? 6,
          jsonEncode(stops),
          now,
        ],
      );
      final id = db.lastInsertRowId;
      final created = db.select('SELECT * FROM trips WHERE id = ?', [id]).first;
      return sendJson(req, 201, _rowToMap(created));
    }

    return sendError(req, 405, 'METHOD_NOT_ALLOWED', 'Method not allowed');
  }

  Future<void> handleItem(HttpRequest req, int userId, int tripId) async {
    final existing = db.select('SELECT * FROM trips WHERE id = ?', [tripId]);
    if (existing.isEmpty) {
      return sendError(req, 404, 'NOT_FOUND', 'Trip not found');
    }

    if (req.method == 'GET') {
      return sendJson(req, 200, _rowToMap(existing.first));
    }

    if (req.method == 'PUT') {
      final body = await readJsonObject(req);
      if (body == null) {
        return sendError(req, 400, 'VALIDATION_ERROR', 'Invalid JSON body');
      }
      final seatsLeft =
          (body['seatsLeft'] as num?)?.toInt() ??
              (existing.first['seats_left'] as int);
      final priceEur =
          (body['priceEur'] as num?)?.toDouble() ??
              (existing.first['price_eur'] as num).toDouble();
      db.execute(
        'UPDATE trips SET seats_left = ?, price_eur = ? WHERE id = ?',
        [seatsLeft, priceEur, tripId],
      );
      final updated =
          db.select('SELECT * FROM trips WHERE id = ?', [tripId]).first;
      return sendJson(req, 200, _rowToMap(updated));
    }

    if (req.method == 'DELETE') {
      db.execute('DELETE FROM trips WHERE id = ?', [tripId]);
      return sendJson(req, 204, null);
    }

    return sendError(req, 405, 'METHOD_NOT_ALLOWED', 'Method not allowed');
  }
}
