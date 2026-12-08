/// Доменная модель заявки/ордера клиента transfer.md (выживает на L4–L5).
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

  factory TransferOrder.fromJson(Map<String, dynamic> j) => TransferOrder(
        id: j['id'] as int,
        serviceType: j['serviceType'] as String? ?? 'passengers',
        originCity: j['originCity'] as String? ?? '',
        originAddress: j['originAddress'] as String? ?? '',
        destinationCity: j['destinationCity'] as String? ?? '',
        destinationAddress: j['destinationAddress'] as String? ?? '',
        departureDate: j['departureDate'] as String? ?? '',
        seats: j['seats'] as int? ?? 1,
        hasExtraLuggage: j['hasExtraLuggage'] as bool? ?? false,
        extraLuggageKg: j['extraLuggageKg'] as int? ?? 0,
        bookingMode: j['bookingMode'] as String? ?? 'publish_order',
        carrierName: j['carrierName'] as String? ?? '',
        priceEur: (j['priceEur'] as num?)?.toDouble() ?? 0,
        contactPhone: j['contactPhone'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        imageUrl: j['imageUrl'] as String?,
        status: j['status'] as String? ?? 'В обработке',
      );

  Map<String, dynamic> toJson() => {
        'serviceType': serviceType,
        'originCity': originCity,
        'originAddress': originAddress,
        'destinationCity': destinationCity,
        'destinationAddress': destinationAddress,
        'departureDate': departureDate,
        'seats': seats,
        'hasExtraLuggage': hasExtraLuggage,
        'extraLuggageKg': extraLuggageKg,
        'bookingMode': bookingMode,
        'carrierName': carrierName,
        'priceEur': priceEur,
        'contactPhone': contactPhone,
        'notes': notes,
        if (imageUrl != null) 'imageUrl': imageUrl,
        'status': status,
      };

  TransferOrder copyWith({
    int? id,
    String? status,
    String? imageUrl,
  }) {
    return TransferOrder(
      id: id ?? this.id,
      serviceType: serviceType,
      originCity: originCity,
      originAddress: originAddress,
      destinationCity: destinationCity,
      destinationAddress: destinationAddress,
      departureDate: departureDate,
      seats: seats,
      hasExtraLuggage: hasExtraLuggage,
      extraLuggageKg: extraLuggageKg,
      bookingMode: bookingMode,
      carrierName: carrierName,
      priceEur: priceEur,
      contactPhone: contactPhone,
      notes: notes,
      imageUrl: imageUrl ?? this.imageUrl,
      status: status ?? this.status,
    );
  }
}
