/// Зашитые в код реалистичные mock-данные домена transfer.md для L2/L3
/// (не менее 6–8 элементов в каждом списке).

class Trip {
  final int id;
  final String serviceType; // passengers | parcels | tral | transfer
  final String originCity;
  final String destinationCity;
  final String departureDate;
  final String departureTime;
  final String arrivalTime;
  final String duration;
  final String carrierName;
  final double rating;
  final String vehicle;
  final String plateNumber;
  final double priceEur;
  final int seatsLeft;
  final List<String> stops;

  const Trip({
    required this.id,
    required this.serviceType,
    required this.originCity,
    required this.destinationCity,
    required this.departureDate,
    required this.departureTime,
    required this.arrivalTime,
    required this.duration,
    required this.carrierName,
    required this.rating,
    required this.vehicle,
    required this.plateNumber,
    required this.priceEur,
    required this.seatsLeft,
    required this.stops,
  });
}

class TransferOrder {
  final int id;
  final String serviceType; // passengers | parcels | tral | transfer
  final String originCity;
  final String originAddress;
  final String destinationCity;
  final String destinationAddress;
  final String departureDate;
  final int seats;
  final bool hasExtraLuggage;
  final int extraLuggageKg;
  final String bookingMode; // publish_order | instant_regional
  final String carrierName;
  final double priceEur;
  final String contactPhone;
  final String notes;
  final String? imageUrl;
  final String status;

  const TransferOrder({
    required this.id,
    required this.serviceType,
    required this.originCity,
    required this.originAddress,
    required this.destinationCity,
    required this.destinationAddress,
    required this.departureDate,
    required this.seats,
    required this.hasExtraLuggage,
    required this.extraLuggageKg,
    required this.bookingMode,
    required this.carrierName,
    required this.priceEur,
    required this.contactPhone,
    required this.notes,
    this.imageUrl,
    required this.status,
  });
}

const List<Trip> mockTrips = [
  Trip(
    id: 1,
    serviceType: 'passengers',
    originCity: 'Кишинёв, Молдова',
    destinationCity: 'Мюнхен, Германия',
    departureDate: 'Пт, 16 окт',
    departureTime: '07:30',
    arrivalTime: '05:15',
    duration: '21 ч 45 м',
    carrierName: 'EuroShuttle MD · Ion Turcanu',
    rating: 4.9,
    vehicle: 'Mercedes-Benz Sprinter 319 VIP',
    plateNumber: 'C AA 770',
    priceEur: 110,
    seatsLeft: 5,
    stops: ['Кишинёв', 'Яссы', 'Клуж-Напока', 'Будапешт', 'Вена', 'Мюнхен'],
  ),
  Trip(
    id: 2,
    serviceType: 'passengers',
    originCity: 'Кишинёв, Молдова',
    destinationCity: 'Франкфурт, Германия',
    departureDate: 'Сб, 17 окт',
    departureTime: '08:00',
    arrivalTime: '08:30',
    duration: '24 ч 30 м',
    carrierName: 'MoldovaExpress · Vasile Rusu',
    rating: 4.8,
    vehicle: 'Mercedes-Benz Sprinter Tourer',
    plateNumber: 'C MR 505',
    priceEur: 120,
    seatsLeft: 3,
    stops: ['Кишинёв', 'Орадя', 'Прага', 'Нюрнберг', 'Франкфурт'],
  ),
  Trip(
    id: 3,
    serviceType: 'passengers',
    originCity: 'Бельцы, Молдова',
    destinationCity: 'Вена, Австрия',
    departureDate: 'Вс, 18 окт',
    departureTime: '09:00',
    arrivalTime: '02:00',
    duration: '17 ч 00 м',
    carrierName: 'NordTrans VIP · Andrei Lungu',
    rating: 5.0,
    vehicle: 'Mercedes-Benz V-Class Extralong',
    plateNumber: 'BL 900 VIP',
    priceEur: 95,
    seatsLeft: 4,
    stops: ['Бельцы', 'Яссы', 'Тимишоара', 'Будапешт', 'Вена'],
  ),
  Trip(
    id: 4,
    serviceType: 'parcels',
    originCity: 'Кишинёв, Молдова',
    destinationCity: 'Милан, Италия',
    departureDate: 'Пт, 16 окт',
    departureTime: '12:00',
    arrivalTime: '11:30',
    duration: '23 ч 30 м',
    carrierName: 'ItaliaParcel · Sergiu Moraru',
    rating: 4.9,
    vehicle: 'Mercedes-Benz Sprinter Cargo Maxi',
    plateNumber: 'C IT 321',
    priceEur: 35,
    seatsLeft: 18,
    stops: ['Кишинёв', 'Арад', 'Любляна', 'Верона', 'Милан'],
  ),
  Trip(
    id: 5,
    serviceType: 'tral',
    originCity: 'Мюнхен, Германия',
    destinationCity: 'Кишинёв, Молдова',
    departureDate: 'Сб, 17 окт',
    departureTime: '06:00',
    arrivalTime: '09:00',
    duration: '27 ч 00 м',
    carrierName: 'AutoTral MD · Dumitru Cebotari',
    rating: 4.9,
    vehicle: 'MAN TGL + Лафет Kässbohrer (CMR)',
    plateNumber: 'C TR 880',
    priceEur: 680,
    seatsLeft: 2,
    stops: ['Мюнхен', 'Линц', 'Будапешт', 'Клуж-Напока', 'Кишинёв'],
  ),
  Trip(
    id: 6,
    serviceType: 'transfer',
    originCity: 'Кишинёв, Молдова',
    destinationCity: 'Бухарест, Румыния',
    departureDate: 'Ежедневно',
    departureTime: '04:30',
    arrivalTime: '11:15',
    duration: '6 ч 45 м',
    carrierName: 'AeroLink Otopeni · Mihai Croitoru',
    rating: 4.8,
    vehicle: 'Mercedes-Benz V300d AMG Line',
    plateNumber: 'C AP 101',
    priceEur: 45,
    seatsLeft: 6,
    stops: ['Кишинёв', 'Леушены', 'Фокшаны', 'Аэропорт Бухарест (OTP)'],
  ),
  Trip(
    id: 7,
    serviceType: 'passengers',
    originCity: 'Кишинёв, Молдова',
    destinationCity: 'Прага, Чехия',
    departureDate: 'Пн, 19 окт',
    departureTime: '07:00',
    arrivalTime: '03:30',
    duration: '20 ч 30 м',
    carrierName: 'BohemiaLine · AlexandruRotaru',
    rating: 4.7,
    vehicle: 'Mercedes-Benz Sprinter 519 Lux',
    plateNumber: 'C PR 412',
    priceEur: 100,
    seatsLeft: 7,
    stops: ['Кишинёв', 'Черновцы', 'Краков', 'Брно', 'Прага'],
  ),
  Trip(
    id: 8,
    serviceType: 'passengers',
    originCity: 'Кагул, Молдова',
    destinationCity: 'Париж, Франция',
    departureDate: 'Вт, 20 окт',
    departureTime: '06:30',
    arrivalTime: '14:30',
    duration: '32 ч 00 м',
    carrierName: 'FranceExpress · Nicolae Grosu',
    rating: 4.9,
    vehicle: 'Setra ComfortClass / Sprinter VIP',
    plateNumber: 'CH 777 FR',
    priceEur: 145,
    seatsLeft: 6,
    stops: ['Кагул', 'Галац', 'Будапешт', 'Мюнхен', 'Страсбург', 'Париж'],
  ),
];

const List<TransferOrder> mockOrders = [
  TransferOrder(
    id: 101,
    serviceType: 'passengers',
    originCity: 'Кишинёв, Молдова',
    originAddress: 'бул. Штефан чел Маре 128',
    destinationCity: 'Мюнхен, Германия',
    destinationAddress: 'München Hauptbahnhof, Arnulfstraße 2',
    departureDate: 'Пт, 16 окт',
    seats: 2,
    hasExtraLuggage: true,
    extraLuggageKg: 15,
    bookingMode: 'instant_regional',
    carrierName: 'EuroShuttle MD · Ion Turcanu',
    priceEur: 220,
    contactPhone: '+37369123456',
    notes: '2 чемодана (40 кг) + 1 коробка 15 кг',
    status: 'Подтверждена',
  ),
  TransferOrder(
    id: 102,
    serviceType: 'passengers',
    originCity: 'Бельцы, Молдова',
    originAddress: 'ул. Индепенденцей 34',
    destinationCity: 'Вена, Австрия',
    destinationAddress: 'Wien Erdberg Busterminal',
    departureDate: 'Вс, 18 окт',
    seats: 1,
    hasExtraLuggage: false,
    extraLuggageKg: 0,
    bookingMode: 'publish_order',
    carrierName: 'Открытый тендер перевозчиков',
    priceEur: 90,
    contactPhone: '+37360987654',
    notes: 'Стандартный багаж: 2 чемодана до 40 кг',
    status: 'Ожидает предложений',
  ),
  TransferOrder(
    id: 103,
    serviceType: 'parcels',
    originCity: 'Кишинёв, Молдова',
    originAddress: 'ул. Алба-Юлия 75, кв. 12',
    destinationCity: 'Милан, Италия',
    destinationAddress: 'Via Padova 118, Milano',
    departureDate: 'Пт, 16 окт',
    seats: 1,
    hasExtraLuggage: false,
    extraLuggageKg: 18,
    bookingMode: 'instant_regional',
    carrierName: 'ItaliaParcel · Sergiu Moraru',
    priceEur: 45,
    contactPhone: '+37368445566',
    notes: 'Посылка M (18 кг): домашние продукты и документы, от двери до двери',
    status: 'Курьер назначен',
  ),
  TransferOrder(
    id: 104,
    serviceType: 'tral',
    originCity: 'Франкфурт, Германия',
    originAddress: 'Hanauer Landstraße 291, Autohaus',
    destinationCity: 'Кишинёв, Молдова',
    destinationAddress: 'ул. Каля Орхеюлуй 112 (таможенный терминал)',
    departureDate: 'Сб, 17 окт',
    seats: 1,
    hasExtraLuggage: false,
    extraLuggageKg: 1650,
    bookingMode: 'publish_order',
    carrierName: 'AutoTral MD · Dumitru Cebotari',
    priceEur: 720,
    contactPhone: '+37379223344',
    notes: 'BMW 320d Touring (на ходу), страховка CMR и фотоосмотр',
    status: 'В обработке',
  ),
  TransferOrder(
    id: 105,
    serviceType: 'transfer',
    originCity: 'Кишинёв, Молдова',
    originAddress: 'ул. Митрополит Бэнулеску-Бодони 45',
    destinationCity: 'Яссы, Румыния',
    destinationAddress: 'Aeroportul Internațional Iași (IAS), T4',
    departureDate: 'Чт, 15 окт',
    seats: 3,
    hasExtraLuggage: false,
    extraLuggageKg: 0,
    bookingMode: 'instant_regional',
    carrierName: 'AeroLink Otopeni · Mihai Croitoru',
    priceEur: 60,
    contactPhone: '+37369554433',
    notes: 'Вылет рейса WizzAir в 14:20, подача к подъезду',
    status: 'Подтверждена',
  ),
  TransferOrder(
    id: 106,
    serviceType: 'parcels',
    originCity: 'Прага, Чехия',
    originAddress: 'Vinohradská 151, Praha 3',
    destinationCity: 'Оргеев, Молдова',
    destinationAddress: 'ул. Василе Лупу 19',
    departureDate: 'Пн, 19 окт',
    seats: 1,
    hasExtraLuggage: false,
    extraLuggageKg: 9,
    bookingMode: 'publish_order',
    carrierName: 'Открытый тендер перевозчиков',
    priceEur: 30,
    contactPhone: '+37367112299',
    notes: 'Детская одежда и электроника (9 кг)',
    status: 'Ожидает предложений',
  ),
];
