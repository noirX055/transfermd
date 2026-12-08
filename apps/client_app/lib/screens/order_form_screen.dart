import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/mapbox_config.dart';
import '../data/transfer_order.dart';
import '../models/order_model.dart';
import '../theme/app_theme.dart';
import '../widgets/mapbox_route_map.dart';
import '../widgets/pressable.dart';
import '../widgets/sprinter_seat_map.dart';
import '../widgets/ticket_qr_code.dart';

/// Пошаговый экран оформления поездки и услуг transfer.md:
/// - Пассажиры: 4 шага (Маршрут и дата -> Выбор мест Sprinter VIP 8 мест -> Данные пассажира -> Оплата и QR-билет).
/// - Посылки / Трал / Трансфер: живая карта + ручной ввод городов и адресов отправки/прибытия + сохранение в OrderModel.
class OrderFormScreen extends StatefulWidget {
  const OrderFormScreen({
    super.key,
    this.initialServiceType = 'passengers',
    this.initialOriginCity,
    this.initialDestinationCity,
  });

  final String initialServiceType;
  final String? initialOriginCity;
  final String? initialDestinationCity;

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  final _step1FormKey = GlobalKey<FormState>();
  final _step3FormKey = GlobalKey<FormState>();
  final _cargoFormKey = GlobalKey<FormState>();

  late String _serviceType = widget.initialServiceType;
  int _step = 0; // 0..3 для пассажиров
  bool _isPaid = false;
  bool _busy = false;

  late String _originCity = (widget.initialOriginCity != null &&
          widget.initialOriginCity!.trim().isNotEmpty)
      ? widget.initialOriginCity!.trim()
      : 'Кишинёв, Молдова';
  late String _destinationCity = (widget.initialDestinationCity != null &&
          widget.initialDestinationCity!.trim().isNotEmpty)
      ? widget.initialDestinationCity!.trim()
      : 'Мюнхен, Германия';
  String _departureDate = 'Пт, 16 окт';

  late final _originCityCtrl = TextEditingController(text: _originCity);
  late final _destCityCtrl = TextEditingController(text: _destinationCity);
  final _originAddressCtrl =
      TextEditingController(text: 'бул. Штефан чел Маре 128');
  final _destAddressCtrl =
      TextEditingController(text: 'Hauptbahnhof, Центральный вокзал');
  final _phoneCtrl = TextEditingController(text: '+373 69 123 456');

  // Данные пассажира (шаг 3)
  final _fullNameCtrl = TextEditingController(text: 'Артём Возиян');
  final _birthDateCtrl = TextEditingController(text: '14.08.1995');
  final _emailCtrl = TextEditingController(text: 'artemvoziyan333@gmail.com');

  // Для Посылок / Трала / Трансфера
  final _cargoWeightCtrl = TextEditingController(text: '18');
  final _desiredPriceCtrl = TextEditingController(text: '95');
  final _notesCtrl = TextEditingController();

  // Выбор мест в Sprinter VIP (8 мест, 1 и 2 заняты, 4 выбрано по умолчанию)
  final Set<int> _occupiedSeats = {1, 2};
  final Set<int> _selectedSeats = {4};

  bool _hasExtraLuggage = false;
  String _paymentMethod = 'card'; // card | apple_pay | cash

  static const double _seatPriceEur = 120;
  static const double _extraLuggageEur = 15;
  static const String _ticketNumber = '48291';

  static const List<String> _allCities = [
    ...MapboxConfig.moldovaCities,
    ...MapboxConfig.europeCities,
  ];

  static const List<String> _dateChoices = [
    'Пт, 16 окт',
    'Сб, 17 окт',
    'Вс, 18 окт',
    'Пн, 19 окт',
    'Вт, 20 окт',
  ];

  static const List<String> _stepTitles = [
    'Маршрут и дата',
    'Выбор мест',
    'Данные пассажира',
    'Оплата и билет',
  ];

  double get _baseTotalEur => _selectedSeats.length * _seatPriceEur;
  double get _grandTotalEur =>
      _baseTotalEur + (_hasExtraLuggage ? _extraLuggageEur : 0);

  String get _formattedSeats {
    final sorted = _selectedSeats.toList()..sort();
    return sorted.map((s) => s.toString().padLeft(2, '0')).join(', ');
  }

  String get _originShort => _originCity.split(',').first.trim();
  String get _destShort => _destinationCity.split(',').first.trim();

  @override
  void dispose() {
    _originCityCtrl.dispose();
    _destCityCtrl.dispose();
    _originAddressCtrl.dispose();
    _destAddressCtrl.dispose();
    _phoneCtrl.dispose();
    _fullNameCtrl.dispose();
    _birthDateCtrl.dispose();
    _emailCtrl.dispose();
    _cargoWeightCtrl.dispose();
    _desiredPriceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _swapRoute() {
    HapticFeedback.mediumImpact();
    setState(() {
      final tmpCity = _originCity;
      _originCity = _destinationCity;
      _destinationCity = tmpCity;
      _originCityCtrl.text = _originCity;
      _destCityCtrl.text = _destinationCity;

      final tmpAddr = _originAddressCtrl.text;
      _originAddressCtrl.text = _destAddressCtrl.text;
      _destAddressCtrl.text = tmpAddr;
    });
  }

  void _toggleSeat(int seat) {
    if (_occupiedSeats.contains(seat)) return;
    setState(() {
      if (_selectedSeats.contains(seat)) {
        if (_selectedSeats.length > 1) {
          _selectedSeats.remove(seat);
        }
      } else if (_selectedSeats.length < 4) {
        _selectedSeats.add(seat);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Можно выбрать до 4 мест за раз')),
        );
      }
    });
  }

  Future<void> _pickCityFromSheet({required bool isOrigin}) async {
    final current = isOrigin ? _originCity : _destinationCity;
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF141821),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final scheme = Theme.of(sheetCtx).colorScheme;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    isOrigin
                        ? 'Популярные города отправления'
                        : 'Популярные города назначения',
                    style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _allCities.length,
                  itemBuilder: (_, i) {
                    final city = _allCities[i];
                    final active = city == current;
                    return ListTile(
                      leading: Icon(
                        Icons.location_on_outlined,
                        color:
                            active ? scheme.primary : scheme.onSurfaceVariant,
                      ),
                      title: Text(
                        city,
                        style: TextStyle(
                          fontWeight:
                              active ? FontWeight.w800 : FontWeight.w500,
                          color: active ? scheme.primary : scheme.onSurface,
                        ),
                      ),
                      trailing: active
                          ? Icon(Icons.check_rounded, color: scheme.primary)
                          : null,
                      onTap: () => Navigator.of(sheetCtx).pop(city),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
    if (selected != null && mounted) {
      setState(() {
        if (isOrigin) {
          _originCity = selected;
          _originCityCtrl.text = selected;
        } else {
          _destinationCity = selected;
          _destCityCtrl.text = selected;
        }
      });
    }
  }

  String? _validateRequired(String? value, String label, {int minLen = 3}) {
    if (value == null || value.trim().length < minLen) {
      return 'Укажите $label (минимум $minLen симв.)';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length < 8) {
      return 'Введите телефон (мин. 8 цифр)';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final v = value?.trim() ?? '';
    if (!v.contains('@') || !v.contains('.')) {
      return 'Введите корректный e-mail';
    }
    return null;
  }

  String? _validatePositiveNumber(
    String? value, {
    required String label,
    double max = 5000,
  }) {
    final parsed = double.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed <= 0) {
      return 'Введите число > 0 ($label)';
    }
    if (parsed > max) return 'Максимум: ${max.toStringAsFixed(0)}';
    return null;
  }

  void _handleBack() {
    if (_isPaid) {
      context.pop();
      return;
    }
    if (_serviceType == 'passengers' && _step > 0) {
      setState(() => _step--);
      return;
    }
    context.pop();
  }

  void _goNextStep() {
    FocusScope.of(context).unfocus();
    if (_step == 0 && !_step1FormKey.currentState!.validate()) return;
    if (_step == 2 && !_step3FormKey.currentState!.validate()) return;
    HapticFeedback.lightImpact();
    setState(() => _step = (_step + 1).clamp(0, 3));
  }

  Future<void> _payAndIssueTicket() async {
    final paymentLabel = switch (_paymentMethod) {
      'apple_pay' => 'Apple Pay',
      'cash' => 'Наличными при посадке',
      _ => 'Visa / Mastercard',
    };

    final draft = TransferOrder(
      id: 0,
      serviceType: 'passengers',
      originCity: _originCity,
      originAddress: _originAddressCtrl.text.trim(),
      destinationCity: _destinationCity,
      destinationAddress: _destAddressCtrl.text.trim(),
      departureDate: _departureDate,
      seats: _selectedSeats.length,
      hasExtraLuggage: _hasExtraLuggage,
      extraLuggageKg: _hasExtraLuggage ? 20 : 0,
      bookingMode: _paymentMethod == 'cash' ? 'cash_boarding' : 'paid_ticket',
      carrierName: 'Mercedes-Benz Sprinter VIP · Рейс 4012',
      priceEur: _grandTotalEur,
      contactPhone: _phoneCtrl.text.trim(),
      notes:
          'Билет №$_ticketNumber · ${_fullNameCtrl.text.trim()} · Место $_formattedSeats · $paymentLabel',
      status: _paymentMethod == 'cash' ? 'Подтверждена' : 'Оплачено · Билет выдан',
    );

    setState(() => _busy = true);
    final error = await context.read<OrderModel>().add(draft);
    if (!mounted) return;
    setState(() => _busy = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() => _isPaid = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Электронный билет №48291 сохранён в «Заявки»!'),
      ),
    );
  }

  Future<void> _submitCargoOrTransferOrder() async {
    if (!_cargoFormKey.currentState!.validate()) return;
    final amountOrWeight = int.tryParse(_cargoWeightCtrl.text.trim()) ?? 1;
    final price = double.tryParse(_desiredPriceCtrl.text.trim()) ?? 50;

    final draft = TransferOrder(
      id: 0,
      serviceType: _serviceType,
      originCity: _originCity,
      originAddress: _originAddressCtrl.text.trim(),
      destinationCity: _destinationCity,
      destinationAddress: _destAddressCtrl.text.trim(),
      departureDate: _departureDate,
      seats: _serviceType == 'transfer' ? amountOrWeight.clamp(1, 18) : 1,
      hasExtraLuggage: _serviceType != 'transfer',
      extraLuggageKg: _serviceType == 'transfer' ? 0 : amountOrWeight,
      bookingMode: 'publish_order',
      carrierName: 'Открытый тендер перевозчиков',
      priceEur: price,
      contactPhone: _phoneCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty
          ? 'Заявка оформлена через transfer.md'
          : _notesCtrl.text.trim(),
      status: 'В обработке',
    );

    setState(() => _busy = true);
    final error = await context.read<OrderModel>().add(draft);
    if (!mounted) return;
    setState(() => _busy = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Заявка сохранена в «Заявки»!')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Верхняя панель с кнопкой Назад, бейджем шага и заголовком
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Pressable(
                        onTap: _handleBack,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF171D28),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                          child: const Icon(
                            Icons.chevron_left_rounded,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (_serviceType == 'passengers') ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            'ШАГ ${_step + 1} ИЗ 4',
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _stepTitles[_step],
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (_step == 1)
                                Text(
                                  'Mercedes Sprinter VIP · Рейс 4012',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ] else
                        Expanded(
                          child: Text(
                            switch (_serviceType) {
                              'parcels' => 'Отправка посылки',
                              'tral' => 'Трал · Перевозка авто',
                              _ => 'Трансфер в аэропорт',
                            },
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (_serviceType == 'passengers') ...[
                    const SizedBox(height: 10),
                    _StepProgressBar(
                      currentStep: _step,
                      onStepTap: (idx) {
                        if (idx < _step && !_isPaid) {
                          setState(() => _step = idx);
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),

            // Основной контент с плавной анимацией смены шага/услуги
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.05, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey('$_serviceType-$_step-$_isPaid'),
                    child: _serviceType == 'passengers'
                        ? switch (_step) {
                            0 => _buildStep1RouteAndDate(),
                            1 => _buildStep2Seats(),
                            2 => _buildStep3PassengerData(),
                            _ => _buildStep4PaymentAndTicket(),
                          }
                        : _buildCargoOrTransferForm(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Вкладки переключения типа услуги (Пассажиры / Посылки / Трал / Трансфер)
  Widget _buildServiceTabs() {
    final textTheme = Theme.of(context).textTheme;
    const tabs = [
      ('passengers', 'Пассажиры'),
      ('parcels', 'Посылки'),
      ('tral', 'Трал'),
      ('transfer', 'Трансфер'),
    ];
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (key, label) = tabs[i];
          final active = _serviceType == key;
          return Pressable(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _serviceType = key;
                _step = 0;
                _isPaid = false;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                gradient: active
                    ? const LinearGradient(
                        colors: [Color(0xFFFFE27A), Color(0xFFE6A72C)],
                      )
                    : null,
                color: active ? null : const Color(0xFF151B25),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: active
                      ? const Color(0xFFFFEEAE)
                      : Colors.white.withValues(alpha: 0.11),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  color: active ? AppColors.goldInk : AppColors.mist,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Встроенная живая бесплатная API-карта (Esri Dark Gray + OSRM)
  Widget _buildEmbeddedMap() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 170,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: MapboxRouteMap(
          originCity: _originCity,
          destinationCity: _destinationCity,
          bottomSheetPadding: 0,
          showAttribution: true,
          latOffsetOverride: 0.15,
        ),
      ),
    );
  }

  /// Групповые карточки «Откуда + адрес» и «Куда + адрес» (работают для всех 4 услуг)
  Widget _buildRouteAddressCards({
    required String originAddrLabel,
    required String destAddrLabel,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        // Карточка «Откуда»
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          decoration: _glassCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Откуда (Город отправления)',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Выбрать город из списка',
                    onPressed: () => _pickCityFromSheet(isOrigin: true),
                    icon: Icon(
                      Icons.list_alt_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Поменять местами',
                    onPressed: _swapRoute,
                    icon: Icon(
                      Icons.swap_vert_rounded,
                      size: 19,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
              TextFormField(
                controller: _originCityCtrl,
                textInputAction: TextInputAction.next,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                decoration: _compactInlineDecoration(
                  icon: Icons.location_on_rounded,
                  iconColor: scheme.primary,
                  hint: 'Кишинёв, Молдова',
                ),
                onChanged: (v) => setState(() => _originCity = v.trim()),
                validator: (v) {
                  if (v == null || v.trim().length < 2) {
                    return 'Укажите город отправления';
                  }
                  if (v.trim().toLowerCase() ==
                      _destCityCtrl.text.trim().toLowerCase()) {
                    return 'Города не должны совпадать';
                  }
                  return null;
                },
              ),
              Divider(
                height: 16,
                color: Colors.white.withValues(alpha: 0.08),
              ),
              Text(
                originAddrLabel,
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              TextFormField(
                controller: _originAddressCtrl,
                textInputAction: TextInputAction.next,
                style: textTheme.bodyMedium,
                decoration: _compactInlineDecoration(
                  icon: Icons.near_me_rounded,
                  iconColor: scheme.onSurfaceVariant,
                  hint: 'Улица, дом, ориентир',
                ),
                validator: (v) => _validateRequired(v, 'адрес отправки', minLen: 4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Карточка «Куда»
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          decoration: _glassCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Куда (Город назначения)',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Выбрать город из списка',
                    onPressed: () => _pickCityFromSheet(isOrigin: false),
                    icon: Icon(
                      Icons.list_alt_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              TextFormField(
                controller: _destCityCtrl,
                textInputAction: TextInputAction.next,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                decoration: _compactInlineDecoration(
                  icon: Icons.location_on_outlined,
                  iconColor: scheme.onSurface,
                  hint: 'Мюнхен, Германия',
                ),
                onChanged: (v) => setState(() => _destinationCity = v.trim()),
                validator: (v) {
                  if (v == null || v.trim().length < 2) {
                    return 'Укажите город назначения';
                  }
                  if (v.trim().toLowerCase() ==
                      _originCityCtrl.text.trim().toLowerCase()) {
                    return 'Выберите другой город назначения';
                  }
                  return null;
                },
              ),
              Divider(
                height: 16,
                color: Colors.white.withValues(alpha: 0.08),
              ),
              Text(
                destAddrLabel,
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              TextFormField(
                controller: _destAddressCtrl,
                textInputAction: TextInputAction.next,
                style: textTheme.bodyMedium,
                decoration: _compactInlineDecoration(
                  icon: Icons.flag_outlined,
                  iconColor: scheme.onSurfaceVariant,
                  hint: 'Улица, дом или вокзал',
                ),
                validator: (v) => _validateRequired(v, 'адрес прибытия', minLen: 4),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// ШАГ 1: Маршрут и дата
  Widget _buildStep1RouteAndDate() {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Form(
      key: _step1FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildServiceTabs(),
          const SizedBox(height: 12),
          _buildEmbeddedMap(),
          const SizedBox(height: 12),
          _buildRouteAddressCards(
            originAddrLabel: 'Адрес посадки (Улица, дом)',
            destAddrLabel: 'Адрес высадки (Улица, дом / вокзал)',
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: _glassCardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Дата выезда',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _departureDate,
                          isDense: true,
                          isExpanded: true,
                          dropdownColor: const Color(0xFF1A202D),
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                          items: [
                            for (final d in _dateChoices)
                              DropdownMenuItem(value: d, child: Text(d)),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _departureDate = v);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: _glassCardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Номер телефона',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9+\-\s]'),
                          ),
                        ],
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 2),
                        ),
                        validator: _validatePhone,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _GoldCtaButton(
            label: 'Далее: Выбор мест',
            onTap: _goNextStep,
          ),
        ],
      ),
    );
  }

  /// ШАГ 2: Выбор рейса и мест (Mercedes-Benz Sprinter VIP · 8 мест · схема 2 + 3 + 3)
  Widget _buildStep2Seats() {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final count = _selectedSeats.length;
    final paxLabel = count == 1 ? '1 пассажир' : '$count пассажира';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Карточка рейса
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: _glassCardDecoration(),
          child: Row(
            children: [
              Icon(Icons.location_on_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_originShort → $_destShort · $_departureDate',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Рейс 4012 · Прямой VIP-маршрут',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            'Микроавтобус (8 мест) • Схема 2 + 3 + 3',
            style: textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Интерактивная схема салона Sprinter VIP
        SprinterSeatMap(
          selectedSeats: _selectedSeats,
          occupiedSeats: _occupiedSeats,
          onToggleSeat: _toggleSeat,
        ),
        const SizedBox(height: 12),

        // Подпись авто + удобства
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF151B25),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Text(
              'Mercedes-Benz Sprinter • 8 мест • VIP',
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: _glassCardDecoration(),
          child: const Wrap(
            alignment: WrapAlignment.spaceEvenly,
            spacing: 12,
            runSpacing: 6,
            children: [
              _AmenityTag(icon: Icons.wifi_rounded, label: 'Wi-Fi'),
              _AmenityTag(icon: Icons.ac_unit_rounded, label: 'AC'),
              _AmenityTag(icon: Icons.usb_rounded, label: 'USB'),
              _AmenityTag(icon: Icons.bolt_rounded, label: '220V'),
              _AmenityTag(icon: Icons.luggage_rounded, label: 'Багаж'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Итог выбора мест
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: _glassCardDecoration(),
          child: Row(
            children: [
              Icon(Icons.person_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$paxLabel • Место $_formattedSeats',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${_baseTotalEur.toStringAsFixed(0)} €',
                style: textTheme.titleMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _GoldCtaButton(
          label: 'Далее: Данные пассажира',
          onTap: _goNextStep,
        ),
      ],
    );
  }

  /// ШАГ 3: Данные пассажира и багаж
  Widget _buildStep3PassengerData() {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Form(
      key: _step3FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: _glassCardDecoration(),
            child: Row(
              children: [
                Icon(Icons.location_on_rounded, size: 17, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$_originShort → $_destShort • Место $_formattedSeats',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          TextFormField(
            controller: _fullNameCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Фамилия и имя',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (v) => _validateRequired(v, 'фамилию и имя'),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _birthDateCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Дата рождения',
              hintText: 'ДД.ММ.ГГГГ',
              prefixIcon: Icon(Icons.cake_outlined),
            ),
            validator: (v) => _validateRequired(v, 'дату рождения', minLen: 6),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Телефон',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: _validatePhone,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'E-mail (для отправки билета)',
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
            validator: _validateEmail,
          ),
          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: Text(
                  'Багаж и кладь',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                'ADDITIONAL',
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: _glassCardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ручная кладь',
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'бесплатно',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: _glassCardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Основной багаж',
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Включено (до 20 кг)',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Переключатель доп. багажа (+15 €)
          Pressable(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _hasExtraLuggage = !_hasExtraLuggage);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _hasExtraLuggage
                    ? AppColors.gold.withValues(alpha: 0.14)
                    : const Color(0xFF151B25),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _hasExtraLuggage
                      ? scheme.primary
                      : AppColors.gold.withValues(alpha: 0.45),
                  width: _hasExtraLuggage ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Дополнительный багаж • +15 €',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: _hasExtraLuggage
                                ? scheme.primary
                                : scheme.onSurface,
                          ),
                        ),
                      ),
                      Icon(
                        _hasExtraLuggage
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        color: scheme.primary,
                      ),
                    ],
                  ),
                  Text(
                    '+1 место до 20 кг',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _hasExtraLuggage
                          ? '✓ Доп. багаж добавлен (+15 €)'
                          : '+ Добавить доп. багаж (+15 €)',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _GoldCtaButton(
            label: 'Далее: Оплата заказа',
            onTap: _goNextStep,
          ),
        ],
      ),
    );
  }

  /// ШАГ 4: Подтверждение, способ оплаты и электронный QR-билет
  Widget _buildStep4PaymentAndTicket() {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final luggageSummary = _hasExtraLuggage
        ? '1 место + 1 доп. место (до 40 кг)'
        : 'Ручная кладь + 1 место (до 20 кг)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Карточка электронного билета
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFF151C27),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _isPaid
                  ? scheme.primary.withValues(alpha: 0.7)
                  : Colors.white.withValues(alpha: 0.13),
            ),
            boxShadow: [
              BoxShadow(
                color: (_isPaid ? AppColors.gold : Colors.black)
                    .withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 18,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Электронный билет №$_ticketNumber',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (_isPaid)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A4231),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'АКТИВЕН',
                        style: TextStyle(
                          color: Color(0xFF7DDCB0),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              Divider(
                height: 20,
                color: Colors.white.withValues(alpha: 0.10),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _originShort,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$_departureDate, 07:30',
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: scheme.primary,
                    size: 18,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _destShort,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          textAlign: TextAlign.right,
                        ),
                        Text(
                          'Прибытие · VIP',
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _TicketInfoLine(
                icon: Icons.person_outline_rounded,
                text: _fullNameCtrl.text.trim(),
              ),
              const SizedBox(height: 4),
              _TicketInfoLine(
                icon: Icons.event_seat_outlined,
                text: 'Место $_formattedSeats · Mercedes Sprinter VIP',
              ),
              const SizedBox(height: 4),
              _TicketInfoLine(
                icon: Icons.luggage_outlined,
                text: 'Багаж: $luggageSummary',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (!_isPaid) ...[
          // Выбор способа оплаты
          _PaymentOptionTile(
            title: 'Visa / Mastercard',
            selected: _paymentMethod == 'card',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'VISA',
                  style: textTheme.labelMedium?.copyWith(
                    color: const Color(0xFF7FA6FF),
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 24,
                  height: 14,
                  child: Stack(
                    children: [
                      const Positioned(
                        left: 0,
                        child: CircleAvatar(
                          radius: 7,
                          backgroundColor: Color(0xFFEB001B),
                        ),
                      ),
                      Positioned(
                        left: 9,
                        child: CircleAvatar(
                          radius: 7,
                          backgroundColor:
                              const Color(0xFFF79E1B).withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            onTap: () => setState(() => _paymentMethod = 'card'),
          ),
          const SizedBox(height: 8),
          _PaymentOptionTile(
            title: 'Apple Pay',
            selected: _paymentMethod == 'apple_pay',
            trailing: const Icon(Icons.apple_rounded, size: 22),
            onTap: () => setState(() => _paymentMethod = 'apple_pay'),
          ),
          const SizedBox(height: 8),
          _PaymentOptionTile(
            title: 'Наличными при посадке',
            selected: _paymentMethod == 'cash',
            trailing: Icon(
              Icons.payments_outlined,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
            onTap: () => setState(() => _paymentMethod = 'cash'),
          ),
          const SizedBox(height: 12),

          // Итого к оплате
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: _glassCardDecoration(),
            child: Row(
              children: [
                Text(
                  'К оплате:',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '${_grandTotalEur.toStringAsFixed(0)} €',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          _GoldCtaButton(
            label: 'Оплатить и получить билет',
            leadingIcon: Icons.check_circle_rounded,
            busy: _busy,
            onTap: _payAndIssueTicket,
          ),
          const SizedBox(height: 16),
        ],

        // Посадочный QR-код (превью до оплаты / активный билет после оплаты)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _glassCardDecoration(),
          child: Column(
            children: [
              Text(
                _isPaid
                    ? 'Ваш посадочный QR-код готов!'
                    : 'Предпросмотр QR-кода билета',
                style: textTheme.labelLarge?.copyWith(
                  color: _isPaid ? scheme.primary : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TicketQrCode(
                data: 'TMD-$_ticketNumber-$_originShort-$_destShort-$_formattedSeats',
                size: _isPaid ? 156 : 112,
              ),
              const SizedBox(height: 10),
              Text(
                'Покажите QR-код водителю при посадке · $_originAddressCtrlText',
                style: textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (_isPaid) ...[
                const SizedBox(height: 14),
                _GoldCtaButton(
                  label: 'К списку заявок',
                  onTap: () => context.pop(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String get _originAddressCtrlText => _originAddressCtrl.text.trim();

  /// Форма для Посылок / Трала / Трансфера (с живой картой и вводом адресов отправки/прибытия)
  Widget _buildCargoOrTransferForm() {
    final weightLabel = switch (_serviceType) {
      'parcels' => 'Вес посылки (кг)',
      'tral' => 'Масса автомобиля (кг)',
      _ => 'Количество пассажиров',
    };
    final originAddrLabel = switch (_serviceType) {
      'parcels' => 'Адрес отправки посылки (улица, дом)',
      'tral' => 'Адрес погрузки автомобиля (улица, дом)',
      _ => 'Адрес подачи трансфера (улица, дом)',
    };
    final destAddrLabel = switch (_serviceType) {
      'parcels' => 'Адрес доставки посылки (улица, дом)',
      'tral' => 'Адрес выгрузки автомобиля (улица, дом)',
      _ => 'Адрес прибытия / терминал аэропорта',
    };

    return Form(
      key: _cargoFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildServiceTabs(),
          const SizedBox(height: 12),
          _buildEmbeddedMap(),
          const SizedBox(height: 12),
          _buildRouteAddressCards(
            originAddrLabel: originAddrLabel,
            destAddrLabel: destAddrLabel,
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _departureDate,
            decoration: const InputDecoration(
              labelText: 'Дата отправки / подачи',
              prefixIcon: Icon(Icons.calendar_today_rounded),
            ),
            items: [
              for (final date in _dateChoices)
                DropdownMenuItem(value: date, child: Text(date)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _departureDate = v);
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _cargoWeightCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: weightLabel,
                    prefixIcon: const Icon(Icons.scale_outlined),
                  ),
                  validator: (v) => _validatePositiveNumber(
                    v,
                    label: weightLabel,
                    max: 3500,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _desiredPriceCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Бюджет (EUR)',
                    prefixIcon: Icon(Icons.euro_rounded),
                  ),
                  validator: (v) => _validatePositiveNumber(
                    v,
                    label: 'бюджет',
                    max: 5000,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Контактный телефон',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: _validatePhone,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _notesCtrl,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Описание груза / марка авто / номер рейса',
              prefixIcon: Icon(Icons.notes_rounded),
            ),
          ),
          const SizedBox(height: 16),
          _GoldCtaButton(
            label: 'Оформить заявку',
            busy: _busy,
            onTap: _submitCargoOrTransferOrder,
          ),
        ],
      ),
    );
  }

  BoxDecoration _glassCardDecoration() {
    return BoxDecoration(
      color: const Color(0xFF141A24).withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withValues(alpha: 0.11)),
    );
  }

  InputDecoration _compactInlineDecoration({
    required IconData icon,
    required Color iconColor,
    required String hint,
  }) {
    return InputDecoration(
      isDense: true,
      filled: false,
      hintText: hint,
      prefixIcon: Icon(icon, size: 17, color: iconColor),
      prefixIconConstraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
    );
  }
}

class _StepProgressBar extends StatelessWidget {
  const _StepProgressBar({
    required this.currentStep,
    required this.onStepTap,
  });

  final int currentStep;
  final ValueChanged<int> onStepTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: List.generate(4, (index) {
        final active = index <= currentStep;
        return Expanded(
          child: Pressable(
            onTap: () => onStepTap(index),
            child: Padding(
              padding: EdgeInsets.only(right: index < 3 ? 6 : 0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                height: 4,
                decoration: BoxDecoration(
                  color: active
                      ? scheme.primary
                      : Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _GoldCtaButton extends StatelessWidget {
  const _GoldCtaButton({
    required this.label,
    required this.onTap,
    this.leadingIcon,
    this.busy = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? leadingIcon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Pressable(
      onTap: busy ? null : onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFE485), Color(0xFFE6A72C)],
          ),
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.goldInk,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leadingIcon != null) ...[
                      Icon(leadingIcon, size: 19, color: AppColors.goldInk),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      label,
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.goldInk,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: AppColors.goldInk,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _AmenityTag extends StatelessWidget {
  const _AmenityTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: AppColors.mist),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.mist,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _TicketInfoLine extends StatelessWidget {
  const _TicketInfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.mist),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _PaymentOptionTile extends StatelessWidget {
  const _PaymentOptionTile({
    required this.title,
    required this.selected,
    required this.trailing,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.gold.withValues(alpha: 0.12)
              : const Color(0xFF141A24),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? scheme.primary
                : Colors.white.withValues(alpha: 0.11),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 20,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}
