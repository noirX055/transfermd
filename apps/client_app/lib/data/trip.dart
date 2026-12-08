/// Доменная модель рейса перевозчика transfer.md (выживает на L4–L5 после удаления mock_data).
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

  factory Trip.fromJson(Map<String, dynamic> j) => Trip(
        id: j['id'] as int,
        serviceType: j['serviceType'] as String? ?? 'passengers',
        originCity: j['originCity'] as String? ?? '',
        destinationCity: j['destinationCity'] as String? ?? '',
        departureDate: j['departureDate'] as String? ?? '',
        departureTime: j['departureTime'] as String? ?? '',
        arrivalTime: j['arrivalTime'] as String? ?? '',
        duration: j['duration'] as String? ?? '',
        carrierName: j['carrierName'] as String? ?? '',
        rating: (j['rating'] as num?)?.toDouble() ?? 4.9,
        vehicle: j['vehicle'] as String? ?? '',
        plateNumber: j['plateNumber'] as String? ?? '',
        priceEur: (j['priceEur'] as num?)?.toDouble() ?? 0,
        seatsLeft: j['seatsLeft'] as int? ?? 1,
        stops: (j['stops'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        'serviceType': serviceType,
        'originCity': originCity,
        'destinationCity': destinationCity,
        'departureDate': departureDate,
        'departureTime': departureTime,
        'arrivalTime': arrivalTime,
        'duration': duration,
        'carrierName': carrierName,
        'rating': rating,
        'vehicle': vehicle,
        'plateNumber': plateNumber,
        'priceEur': priceEur,
        'seatsLeft': seatsLeft,
        'stops': stops,
      };

  Trip copyWith({
    int? id,
    int? seatsLeft,
  }) {
    return Trip(
      id: id ?? this.id,
      serviceType: serviceType,
      originCity: originCity,
      destinationCity: destinationCity,
      departureDate: departureDate,
      departureTime: departureTime,
      arrivalTime: arrivalTime,
      duration: duration,
      carrierName: carrierName,
      rating: rating,
      vehicle: vehicle,
      plateNumber: plateNumber,
      priceEur: priceEur,
      seatsLeft: seatsLeft ?? this.seatsLeft,
      stops: stops,
    );
  }
}
