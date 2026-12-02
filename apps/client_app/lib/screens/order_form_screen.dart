import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/mapbox_config.dart';
import '../data/transfer_order.dart';
import '../data/trip.dart';
import '../models/order_model.dart';
import '../models/trip_model.dart';
import '../widgets/brand_header.dart';
import '../widgets/detail_info_row.dart';
import '../widgets/mapbox_route_map.dart';
import '../widgets/pressable.dart';

/// Экран оформления заявки поверх карты Mapbox (L4 Задание 6: пишет в OrderModel через repository).
class OrderFormScreen extends StatefulWidget {
  const OrderFormScreen({
    super.key,
    this.initialServiceType = 'passengers',
  });

  final String initialServiceType;

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  final _step1FormKey = GlobalKey<FormState>();
  final _step3FormKey = GlobalKey<FormState>();
  final _step4FormKey = GlobalKey<FormState>();
  final _cargoFormKey = GlobalKey<FormState>();

  late String _serviceType = widget.initialServiceType;
  int _step = 0;
  bool _isConfirmed = false;
  bool _busy = false;

  String _originCity = MapboxConfig.moldovaCities.first;
  String _destinationCity = MapboxConfig.europeCities.first;
  String _departureDate = 'Пт, 16 окт';

  final _originAddressCtrl = TextEditingController(
    text: 'бул. Штефан чел Маре 128',
  );
  final _destAddressCtrl = TextEditingController(
    text: 'Hauptbahnhof, Центральный терминал',
  );
  final _phoneCtrl = TextEditingController(text: '+37369123456');
  final _extraLuggageCtrl = TextEditingController(text: '15');
  final _desiredPriceCtrl = TextEditingController(text: '95');
  final _cargoWeightCtrl = TextEditingController(text: '18');
  final _notesCtrl = TextEditingController();

  int _seats = 1;
  bool _hasExtraLuggage = false;
  String _bookingMode = 'publish_order';
  int _selectedCarrierIdx = 0;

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
    'Пассажирские места',
    'Дополнительный багаж',
    'Ордер или быстрая бронь',
    'Подтверждение выбора',
  ];

  @override
  void dispose() {
    _originAddressCtrl.dispose();
    _destAddressCtrl.dispose();
    _phoneCtrl.dispose();
    _extraLuggageCtrl.dispose();
    _desiredPriceCtrl.dispose();
    _cargoWeightCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _swapRoute() {
    HapticFeedback.mediumImpact();
    setState(() {
      final tmpCity = _originCity;
      _originCity = _destinationCity;
      _destinationCity = tmpCity;

      final tmpAddr = _originAddressCtrl.text;
      _originAddressCtrl.text = _destAddressCtrl.text;
      _destAddressCtrl.text = tmpAddr;
    });
  }

  String? _validateRequiredAddress(String? value, String label) {
    if (value == null || value.trim().length < 4) {
      return 'Укажите $label (минимум 4 символа)';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final raw = value?.trim() ?? '';
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 8) {
      return 'Введите корректный телефон (минимум 8 цифр)';
    }
    return null;
  }

  String? _validatePositiveNumber(
    String? value, {
    required String label,
    double max = 5000,
  }) {
    final parsed = double.tryParse(value?.trim() ?? '');
    if (parsed == null) return 'Введите число для поля «$label»';
    if (parsed <= 0) return 'Значение «$label» должно быть больше 0';
    if (parsed > max) return 'Максимум для «$label»: ${max.toStringAsFixed(0)}';
    return null;
  }

  void _nextPassengerStep() {
    FocusScope.of(context).unfocus();
    if (_step == 0 && !_step1FormKey.currentState!.validate()) return;
    if (_step == 2 &&
        _hasExtraLuggage &&
        !_step3FormKey.currentState!.validate()) {
      return;
    }
    if (_step == 3 &&
        _bookingMode == 'publish_order' &&
        !_step4FormKey.currentState!.validate()) {
      return;
    }
    setState(() => _step = (_step + 1).clamp(0, 4));
  }

  void _handleBack() {
    if (_isConfirmed) {
      context.pop();
      return;
    }
    if (_serviceType == 'passengers' && _step > 0) {
      setState(() => _step--);
      return;
    }
    context.pop();
  }

  Future<void> _savePassengerOrder(Trip? selectedTrip) async {
    final isPublish = _bookingMode == 'publish_order';
    final extraKg =
        _hasExtraLuggage ? (int.tryParse(_extraLuggageCtrl.text.trim()) ?? 0) : 0;
    final unitPrice = isPublish
        ? (double.tryParse(_desiredPriceCtrl.text.trim()) ?? 95)
        : (selectedTrip?.priceEur ?? 110);

    final draft = TransferOrder(
      id: 0,
      serviceType: 'passengers',
      originCity: _originCity,
      originAddress: _originAddressCtrl.text.trim(),
      destinationCity: _destinationCity,
      destinationAddress: _destAddressCtrl.text.trim(),
      departureDate: _departureDate,
      seats: _seats,
      hasExtraLuggage: _hasExtraLuggage,
      extraLuggageKg: extraKg,
      bookingMode: _bookingMode,
      carrierName: isPublish
          ? 'Открытый тендер перевозчиков'
          : (selectedTrip?.carrierName ?? 'Региональный перевозчик'),
      priceEur: unitPrice * _seats,
      contactPhone: _phoneCtrl.text.trim(),
      notes: _hasExtraLuggage
          ? '2 чемодана (40 кг) + доп. багаж $extraKg кг'
          : 'Стандарт: 2 чемодана до 40 кг',
      status: isPublish ? 'Ожидает предложений' : 'Подтверждена',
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
    setState(() => _isConfirmed = true);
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
          ? 'Заявка оформлена через карту Mapbox'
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Заявка сохранена в «Мои заявки»!')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final allTrips = context.watch<TripModel>().trips;
    final regionalTrips =
        allTrips.where((t) => t.serviceType == 'passengers').toList();
    final Trip? selectedTrip = regionalTrips.isEmpty
        ? null
        : regionalTrips[_selectedCarrierIdx.clamp(0, regionalTrips.length - 1)];

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: MapboxRouteMap(
              originCity: _originCity,
              destinationCity: _destinationCity,
              bottomSheetPadding: 390,
            ),
          ),

          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  CircleActionButton(
                    icon: Icons.chevron_left_rounded,
                    iconSize: 26,
                    onTap: _handleBack,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _serviceType == 'passengers'
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'ШАГ ${_step + 1} ИЗ 5',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: scheme.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _stepTitles[_step],
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _FiveStepProgressBar(
                                currentStep: _step,
                                onStepTap: (idx) {
                                  if (idx < _step && !_isConfirmed) {
                                    setState(() => _step = idx);
                                  }
                                },
                              ),
                            ],
                          )
                        : Text(
                            switch (_serviceType) {
                              'parcels' => 'Отправка посылки',
                              'tral' => 'Трал · Перевозка авто',
                              _ => 'Трансфер в аэропорт',
                            },
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(30),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.74,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer.withValues(alpha: 0.96),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(30),
                    ),
                    border: Border(
                      top: BorderSide(
                        color: scheme.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 42,
                              height: 4,
                              decoration: BoxDecoration(
                                color: scheme.outlineVariant,
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (!_isConfirmed) ...[
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final item in const [
                                    ('passengers', 'Пассажиры'),
                                    ('parcels', 'Посылки'),
                                    ('tral', 'Трал'),
                                    ('transfer', 'Трансфер'),
                                  ]) ...[
                                    ChoiceChip(
                                      label: Text(item.$2),
                                      selected: _serviceType == item.$1,
                                      onSelected: (_) => setState(() {
                                        _serviceType = item.$1;
                                        _step = 0;
                                      }),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (_serviceType == 'passengers')
                            _buildPassengerStep(selectedTrip, regionalTrips)
                          else
                            _buildCargoOrTransferForm(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPassengerStep(Trip? selectedTrip, List<Trip> regionalTrips) {
    return switch (_step) {
      0 => _buildStep1RouteAndDate(),
      1 => _buildStep2Seats(),
      2 => _buildStep3Luggage(),
      3 => _buildStep4OrderOrRegional(regionalTrips),
      _ => _buildStep5Confirmation(selectedTrip),
    };
  }

  Widget _buildStep1RouteAndDate() {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Form(
      key: _step1FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Откуда, куда и дата',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton.filledTonal(
                onPressed: _swapRoute,
                tooltip: 'Поменять города местами',
                icon: Icon(Icons.swap_vert_rounded, color: scheme.primary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _originCity,
            decoration: const InputDecoration(
              labelText: 'Город отправления (Откуда)',
              prefixIcon: Icon(Icons.trip_origin_rounded),
            ),
            items: [
              for (final city in _allCities)
                DropdownMenuItem(value: city, child: Text(city)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _originCity = v);
            },
            validator: (v) =>
                v == _destinationCity ? 'Города не должны совпадать' : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _originAddressCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Адрес посадки (улица, дом)',
              prefixIcon: Icon(Icons.my_location_rounded),
            ),
            validator: (v) => _validateRequiredAddress(v, 'адрес посадки'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _destinationCity,
            decoration: const InputDecoration(
              labelText: 'Город назначения (Куда)',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            items: [
              for (final city in _allCities)
                DropdownMenuItem(value: city, child: Text(city)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _destinationCity = v);
            },
            validator: (v) =>
                v == _originCity ? 'Выберите другой город назначения' : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _destAddressCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Адрес высадки',
              prefixIcon: Icon(Icons.flag_outlined),
            ),
            validator: (v) => _validateRequiredAddress(v, 'адрес высадки'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _departureDate,
                  decoration: const InputDecoration(
                    labelText: 'Дата выезда',
                    prefixIcon: Icon(Icons.calendar_today_rounded),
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
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Телефон',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: _validatePhone,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _nextPassengerStep,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Далее: Выбор мест'),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2Seats() {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Количество пассажирских мест',
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Укажите, сколько мест нужно забронировать в салоне',
          style: textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          color: scheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton.filled(
                  onPressed:
                      _seats > 1 ? () => setState(() => _seats--) : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                Column(
                  children: [
                    Text(
                      '$_seats',
                      style: textTheme.displaySmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _seats == 1
                          ? '1 пассажирское место'
                          : _seats <= 4
                              ? '$_seats пассажирских места'
                              : '$_seats пассажирских мест',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                IconButton.filled(
                  onPressed:
                      _seats < 8 ? () => setState(() => _seats++) : null,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final count in [1, 2, 3, 4]) ...[
              Expanded(
                child: ChoiceChip(
                  label: Center(child: Text('$count')),
                  selected: _seats == count,
                  onSelected: (_) => setState(() => _seats = count),
                ),
              ),
              if (count < 4) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _nextPassengerStep,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: const Text('Далее: Багаж'),
        ),
      ],
    );
  }

  Widget _buildStep3Luggage() {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Form(
      key: _step3FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Имеется ли доп. багаж?',
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Icon(Icons.luggage_rounded, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'В стоимость билета входит 2 чемодана общим весом 40 кг.',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.check_circle_outline_rounded),
                label: Text('Нет (до 40 кг)'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.add_box_outlined),
                label: Text('Да, имеется'),
              ),
            ],
            selected: {_hasExtraLuggage},
            onSelectionChanged: (s) =>
                setState(() => _hasExtraLuggage = s.first),
          ),
          if (_hasExtraLuggage) ...[
            const SizedBox(height: 14),
            TextFormField(
              controller: _extraLuggageCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Общий вес доп. багажа (кг)',
                suffixText: 'кг',
                prefixIcon: Icon(Icons.scale_outlined),
              ),
              validator: (v) => _validatePositiveNumber(
                v,
                label: 'вес доп. багажа',
                max: 200,
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _nextPassengerStep,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Далее: Способ бронирования'),
          ),
        ],
      ),
    );
  }

  Widget _buildStep4OrderOrRegional(List<Trip> regionalTrips) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isPublish = _bookingMode == 'publish_order';

    return Form(
      key: _step4FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Публикация ордера или быстрая бронь',
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            color: isPublish
                ? scheme.primaryContainer.withValues(alpha: 0.4)
                : scheme.surfaceContainerHigh,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: isPublish ? scheme.primary : scheme.outlineVariant,
                width: isPublish ? 1.6 : 1,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => setState(() => _bookingMode = 'publish_order'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.gavel_rounded, color: scheme.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Опубликовать свой ордер для лучшей цены',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Icon(
                          isPublish
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: scheme.primary,
                        ),
                      ],
                    ),
                    if (isPublish) ...[
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _desiredPriceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Желаемая цена за место (EUR)',
                          prefixIcon: Icon(Icons.euro_rounded),
                        ),
                        validator: (v) => _validatePositiveNumber(
                          v,
                          label: 'цена ордера',
                          max: 1000,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            margin: EdgeInsets.zero,
            color: !isPublish
                ? scheme.primaryContainer.withValues(alpha: 0.4)
                : scheme.surfaceContainerHigh,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: !isPublish ? scheme.primary : scheme.outlineVariant,
                width: !isPublish ? 1.6 : 1,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => setState(() => _bookingMode = 'instant_regional'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.flash_on_rounded, color: scheme.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Быстрая бронь у перевозчиков из вашего региона',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Icon(
                          !isPublish
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: scheme.primary,
                        ),
                      ],
                    ),
                    if (!isPublish) ...[
                      const SizedBox(height: 10),
                      for (var i = 0;
                          i < regionalTrips.take(3).length;
                          i++) ...[
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: Icon(
                            _selectedCarrierIdx == i
                                ? Icons.check_circle_rounded
                                : Icons.circle_outlined,
                            color: _selectedCarrierIdx == i
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                          onTap: () => setState(() => _selectedCarrierIdx = i),
                          title: Text(regionalTrips[i].carrierName),
                          subtitle: Text(
                            '${regionalTrips[i].vehicle} · €${regionalTrips[i].priceEur.toStringAsFixed(0)}/место',
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _nextPassengerStep,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Далее: Подтверждение'),
          ),
        ],
      ),
    );
  }

  Widget _buildStep5Confirmation(Trip? selectedTrip) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isPublish = _bookingMode == 'publish_order';
    final extraKg = int.tryParse(_extraLuggageCtrl.text.trim()) ?? 0;

    if (_isConfirmed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: CircleAvatar(
              radius: 34,
              backgroundColor: scheme.primary,
              child: Icon(
                Icons.favorite_rounded,
                size: 34,
                color: scheme.onPrimary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Спасибо, что выбрали нашу команду!',
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            isPublish
                ? 'Ваш ордер опубликован и уже появился в «Мои заявки»! Перевозчики региона скоро предложат лучшую цену.'
                : 'Быстрая бронь у перевозчика «${selectedTrip?.carrierName ?? "transfer.md"}» подтверждена и сохранена в «Мои заявки»!',
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => context.pop(),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('К списку заявок'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Подтверждение выбора',
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          color: scheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                DetailInfoRow(
                  icon: Icons.route_rounded,
                  label: 'Маршрут и дата',
                  value:
                      '${_originCity.split(',').first} → ${_destinationCity.split(',').first} · $_departureDate',
                  subValue:
                      '${_originAddressCtrl.text.trim()} → ${_destAddressCtrl.text.trim()}',
                ),
                const Divider(height: 20),
                DetailInfoRow(
                  icon: Icons.airline_seat_recline_normal_rounded,
                  label: 'Места и багаж',
                  value: _hasExtraLuggage
                      ? 'Мест: $_seats · 2 чемодана (40 кг) + доп. $extraKg кг'
                      : 'Мест: $_seats · 2 чемодана общим весом до 40 кг',
                ),
                const Divider(height: 20),
                DetailInfoRow(
                  icon: isPublish ? Icons.gavel_rounded : Icons.flash_on_rounded,
                  label: 'Способ оформления',
                  value: isPublish
                      ? 'Публикация ордера (€${_desiredPriceCtrl.text.trim()}/место)'
                      : 'Быстрая бронь · ${selectedTrip?.carrierName ?? "Регион"} (€${(selectedTrip?.priceEur ?? 110).toStringAsFixed(0)}/место)',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : () => _savePassengerOrder(selectedTrip),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: _busy
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  isPublish
                      ? 'Опубликовать ордер'
                      : 'Подтвердить быструю бронь',
                ),
        ),
      ],
    );
  }

  Widget _buildCargoOrTransferForm() {
    final weightLabel = switch (_serviceType) {
      'parcels' => 'Вес посылки (кг)',
      'tral' => 'Масса автомобиля (кг)',
      _ => 'Количество пассажиров',
    };

    return Form(
      key: _cargoFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _originCity,
            decoration: const InputDecoration(
              labelText: 'Откуда (город)',
              prefixIcon: Icon(Icons.trip_origin_rounded),
            ),
            items: [
              for (final city in _allCities)
                DropdownMenuItem(value: city, child: Text(city)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _originCity = v);
            },
            validator: (v) =>
                v == _destinationCity ? 'Города не должны совпадать' : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _originAddressCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Адрес подачи / забора',
              prefixIcon: Icon(Icons.my_location_rounded),
            ),
            validator: (v) => _validateRequiredAddress(v, 'адрес подачи'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _destinationCity,
            decoration: const InputDecoration(
              labelText: 'Куда (город / аэропорт)',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            items: [
              for (final city in _allCities)
                DropdownMenuItem(value: city, child: Text(city)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _destinationCity = v);
            },
            validator: (v) =>
                v == _originCity ? 'Выберите другой пункт назначения' : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _destAddressCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Адрес доставки / терминал',
              prefixIcon: Icon(Icons.flag_outlined),
            ),
            validator: (v) => _validateRequiredAddress(v, 'адрес доставки'),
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
          FilledButton(
            onPressed: _busy ? null : _submitCargoOrTransferOrder,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Оформить заявку'),
          ),
        ],
      ),
    );
  }
}

class _FiveStepProgressBar extends StatelessWidget {
  const _FiveStepProgressBar({
    required this.currentStep,
    required this.onStepTap,
  });

  final int currentStep;
  final ValueChanged<int> onStepTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: List.generate(5, (index) {
        final active = index <= currentStep;
        return Expanded(
          child: Pressable(
            onTap: () => onStepTap(index),
            child: Padding(
              padding: EdgeInsets.only(right: index < 4 ? 6 : 0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 5,
                decoration: BoxDecoration(
                  color: active
                      ? scheme.primary
                      : scheme.outlineVariant.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
