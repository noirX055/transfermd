import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/mapbox_config.dart';
import '../data/trip.dart';
import '../models/trip_model.dart';
import '../theme/app_theme.dart';
import '../widgets/error_view.dart';
import '../widgets/mapbox_route_map.dart';
import '../widgets/motion.dart';
import '../widgets/pressable.dart';

/// Главный экран transfer.md:
/// - живая бесплатная API-карта (CartoDB Dark Matter + OSRM Routing API, без ключа);
/// - карточка быстрого поиска маршрута (меняет линию на карте);
/// - горизонтальная карусель 3D-услуг («Наши услуги»);
/// - «Ближайшие рейсы» (L4: подписан на TripModel через watch, 3 состояния).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _originCity = 'Кишинёв, Молдова';
  String _destinationCity = 'Берлин, Германия';
  int _passengers = 1;

  void _swapCities() {
    setState(() {
      final tmp = _originCity;
      _originCity = _destinationCity;
      _destinationCity = tmp;
    });
  }

  Future<void> _pickCity({required bool isOrigin}) async {
    final allCities = [
      ...MapboxConfig.moldovaCities,
      ...MapboxConfig.europeCities,
    ];
    final current = isOrigin ? _originCity : _destinationCity;
    final customCtrl = TextEditingController(text: current);
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141821),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final scheme = Theme.of(sheetCtx).colorScheme;
        final insetBottom = MediaQuery.viewInsetsOf(sheetCtx).bottom;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(bottom: insetBottom),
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
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      isOrigin
                          ? 'Откуда (город или адрес)'
                          : 'Куда (город или адрес)',
                      style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: customCtrl,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (v) {
                            if (v.trim().isNotEmpty) {
                              Navigator.of(sheetCtx).pop(v.trim());
                            }
                          },
                          decoration: const InputDecoration(
                            hintText: 'Введите город или точный адрес...',
                            prefixIcon: Icon(Icons.edit_location_alt_outlined),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          final txt = customCtrl.text.trim();
                          if (txt.isNotEmpty) {
                            Navigator.of(sheetCtx).pop(txt);
                          }
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                        ),
                        child: const Text('Ок'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: allCities.length,
                    itemBuilder: (_, i) {
                      final city = allCities[i];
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
          ),
        );
      },
    );
    customCtrl.dispose();

    if (selected != null && mounted) {
      setState(() {
        if (isOrigin) {
          _originCity = selected;
        } else {
          _destinationCity = selected;
        }
      });
    }
  }

  void _openServiceOrder(String type) {
    final uri = Uri(
      path: '/orders/new',
      queryParameters: {
        'type': type,
        'from': _originCity,
        'to': _destinationCity,
      },
    );
    context.push(uri.toString());
  }

  String _passengerLabel(int count) {
    if (count == 1) return '1 пассажир';
    if (count >= 2 && count <= 4) return '$count пассажира';
    return '$count пассажиров';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final tripModel = context.watch<TripModel>();
    final upcomingTrips = tripModel.trips.take(3).toList();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: CustomScrollView(
        slivers: [
          // Верхний блок: живая бесплатная API-карта + плавающий хедер + карточка поиска
          SliverToBoxAdapter(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 1. Живая бесплатная API-карта (CartoDB Dark Matter + OSRM Routing API)
                SizedBox(
                  height: 360,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MapboxRouteMap(
                        originCity: _originCity,
                        destinationCity: _destinationCity,
                        bottomSheetPadding: 0,
                        showAttribution: true,
                        latOffsetOverride: 0.4,
                      ),
                      // Верхний градиент для читаемости шапки
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.0, 0.28, 0.72, 1.0],
                              colors: [
                                AppColors.canvas.withValues(alpha: 0.78),
                                Colors.transparent,
                                AppColors.canvas.withValues(alpha: 0.35),
                                AppColors.canvas,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. Плавающая стеклянная шапка + карточка поиска маршрута поверх карты
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Appear(
                          child: _GlassTopBar(
                            onSearchTap: () => context.go('/trips'),
                            onNotifyTap: () {
                              context.read<TripModel>().load();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Расписание рейсов обновлено'),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 174),
                        Appear(
                          index: 1,
                          child: _RouteSearchCard(
                            originCity: _originCity,
                            destinationCity: _destinationCity,
                            passengerText: _passengerLabel(_passengers),
                            onOriginTap: () => _pickCity(isOrigin: true),
                            onDestinationTap: () => _pickCity(isOrigin: false),
                            onSwapTap: _swapCities,
                            onPassengersTap: () => setState(() {
                              _passengers = (_passengers % 4) + 1;
                            }),
                            onFindTap: () => context.go('/trips'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 3. Секция «Наши услуги» (горизонтальная карусель 3D-карточек)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      'Наши услуги',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 158,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _ServiceCard3D(
                          title: 'Пассажиры',
                          subtitle: 'Рейсы в Европу\nБыстро и комфортно',
                          imageAsset: 'assets/images/icon_3d_passengers.png',
                          isPrimary: true,
                          onTap: () => _openServiceOrder('passengers'),
                        ),
                        const SizedBox(width: 11),
                        _ServiceCard3D(
                          title: 'Посылки',
                          subtitle: 'Доставка от\nдвери до двери',
                          imageAsset: 'assets/images/icon_3d_parcels.png',
                          onTap: () => _openServiceOrder('parcels'),
                        ),
                        const SizedBox(width: 11),
                        _ServiceCard3D(
                          title: 'Трал',
                          subtitle: 'Перевозка авто',
                          imageAsset: 'assets/images/icon_3d_tral.png',
                          onTap: () => _openServiceOrder('tral'),
                        ),
                        const SizedBox(width: 11),
                        _ServiceCard3D(
                          title: 'Трансфер',
                          subtitle: 'В аэропорт',
                          imageAsset: 'assets/images/icon_3d_transfer.png',
                          onTap: () => _openServiceOrder('transfer'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4. Секция «Ближайшие рейсы» (L4: loading / error + retry / data)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ближайшие рейсы',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/trips'),
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.primary,
                      textStyle: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('Все рейсы'),
                  ),
                ],
              ),
            ),
          ),

          if (tripModel.isLoading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (tripModel.error != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ErrorView(
                  message: tripModel.error!,
                  onRetry: () => context.read<TripModel>().load(),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 120),
              sliver: SliverList.separated(
                itemCount: upcomingTrips.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final trip = upcomingTrips[index];
                  return Appear(
                    index: 3 + index,
                    child: _UpcomingTripCard(
                      trip: trip,
                      onTap: () => context.push('/trips/${trip.id}'),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Верхняя стеклянная панель поверх живой карты.
class _GlassTopBar extends StatelessWidget {
  const _GlassTopBar({
    required this.onSearchTap,
    required this.onNotifyTap,
  });

  final VoidCallback onSearchTap;
  final VoidCallback onNotifyTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF141923).withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/app_logo.png',
                      width: 30,
                      height: 30,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      flex: 5,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'transfer.md',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              height: 1.05,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Люди • Посылки • Возможности',
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontSize: 8.2,
                              height: 1.05,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 24,
                      margin: const EdgeInsets.symmetric(horizontal: 7),
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            scheme.primary.withValues(alpha: 0.85),
                            AppColors.goldDeep,
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          'А',
                          style: textTheme.labelMedium?.copyWith(
                            color: AppColors.goldInk,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      flex: 3,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Привет,',
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontSize: 9.5,
                              height: 1.05,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Артём! 👋',
                            style: textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              height: 1.1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _CircleGlassButton(
          icon: Icons.search_rounded,
          onTap: onSearchTap,
        ),
        const SizedBox(width: 8),
        _CircleGlassButton(
          icon: Icons.notifications_none_rounded,
          showBadgeDot: true,
          onTap: onNotifyTap,
        ),
      ],
    );
  }
}

class _CircleGlassButton extends StatelessWidget {
  const _CircleGlassButton({
    required this.icon,
    required this.onTap,
    this.showBadgeDot = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool showBadgeDot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF141923).withValues(alpha: 0.72),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 20, color: scheme.onSurface),
                if (showBadgeDot)
                  Positioned(
                    top: 10,
                    right: 11,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.primary,
                        boxShadow: [
                          BoxShadow(
                            color: scheme.primary.withValues(alpha: 0.7),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Карточка быстрого поиска маршрута (стеклянный эффект поверх нижней границы карты).
class _RouteSearchCard extends StatelessWidget {
  const _RouteSearchCard({
    required this.originCity,
    required this.destinationCity,
    required this.passengerText,
    required this.onOriginTap,
    required this.onDestinationTap,
    required this.onSwapTap,
    required this.onPassengersTap,
    required this.onFindTap,
  });

  final String originCity;
  final String destinationCity;
  final String passengerText;
  final VoidCallback onOriginTap;
  final VoidCallback onDestinationTap;
  final VoidCallback onSwapTap;
  final VoidCallback onPassengersTap;
  final VoidCallback onFindTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 15, 14, 14),
          decoration: BoxDecoration(
            color: const Color(0xFF141A25).withValues(alpha: 0.84),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Куда вы планируете поездку или доставку?',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 9,
                    child: _CityPickerField(
                      label: 'Откуда:',
                      value: originCity,
                      onTap: onOriginTap,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Expanded(
                    flex: 11,
                    child: _CityPickerField(
                      label: 'Куда:',
                      value: destinationCity,
                      onTap: onDestinationTap,
                      trailing: InkWell(
                        onTap: onSwapTap,
                        borderRadius: BorderRadius.circular(99),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.swap_horiz_rounded,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  Expanded(
                    child: Pressable(
                      onTap: onPassengersTap,
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E2534).withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 13.5,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Завтра, 07:30 · $passengerText',
                                style: textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurface.withValues(alpha: 0.9),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Pressable(
                    onTap: onFindTap,
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFFE27A), Color(0xFFE6A72C)],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          'Найти рейсы',
                          style: textTheme.labelLarge?.copyWith(
                            color: AppColors.goldInk,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CityPickerField extends StatelessWidget {
  const _CityPickerField({
    required this.label,
    required this.value,
    required this.onTap,
    this.trailing,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1D2432).withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.11),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontSize: 10.5,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    value,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Вертикальная 3D-карточка услуги в горизонтальной карусели.
class _ServiceCard3D extends StatelessWidget {
  const _ServiceCard3D({
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    required this.onTap,
    this.isPrimary = false,
  });

  final String title;
  final String subtitle;
  final String imageAsset;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fg = isPrimary ? AppColors.goldInk : scheme.onSurface;
    final subFg = isPrimary
        ? AppColors.goldInk.withValues(alpha: 0.78)
        : scheme.onSurfaceVariant;

    return Pressable(
      onTap: onTap,
      child: Container(
        width: 118,
        padding: const EdgeInsets.fromLTRB(11, 10, 11, 12),
        decoration: BoxDecoration(
          gradient: isPrimary
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFFE485),
                    Color(0xFFF3BF43),
                    Color(0xFFE3A124),
                  ],
                )
              : null,
          color: isPrimary
              ? null
              : const Color(0xFF151B25).withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isPrimary
                ? Colors.white.withValues(alpha: 0.45)
                : Colors.white.withValues(alpha: 0.11),
          ),
          boxShadow: [
            BoxShadow(
              color: isPrimary
                  ? AppColors.gold.withValues(alpha: 0.30)
                  : Colors.black.withValues(alpha: 0.32),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 74,
              width: double.infinity,
              child: Image.asset(
                imageAsset,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
            const Spacer(),
            Text(
              title,
              style: textTheme.titleSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: textTheme.labelSmall?.copyWith(
                color: subFg,
                fontSize: 10.2,
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Карточка ближайшего рейса с таймлайном, бейджами и кнопкой «Забронировать →».
class _UpcomingTripCard extends StatelessWidget {
  const _UpcomingTripCard({
    required this.trip,
    required this.onTap,
  });

  final Trip trip;
  final VoidCallback onTap;

  static String _seatsWord(int n) {
    final mod100 = n % 100;
    final mod10 = n % 10;
    if (mod100 >= 11 && mod100 <= 14) return 'мест';
    if (mod10 == 1) return 'место';
    if (mod10 >= 2 && mod10 <= 4) return 'места';
    return 'мест';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final originShort = trip.originCity.split(',').first.trim();
    final destShort = trip.destinationCity.split(',').first.trim();

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFF141A24).withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.11),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Заголовок маршрута + плашки длительности и авто
            Row(
              children: [
                Flexible(
                  flex: 4,
                  child: RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                      children: [
                        TextSpan(text: originShort),
                        TextSpan(
                          text: ' → ',
                          style: TextStyle(color: scheme.primary),
                        ),
                        TextSpan(text: destShort),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _MetaPill(
                  icon: Icons.schedule_rounded,
                  label: trip.duration,
                ),
                const SizedBox(width: 6),
                Flexible(
                  flex: 3,
                  child: _MetaPill(label: trip.vehicle),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Временная шкала: 07:30  ●━━━━ → ━━━━●  05:15
            Row(
              children: [
                Text(
                  trip.departureTime,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.primary,
                    boxShadow: [
                      BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.65),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          scheme.primary,
                          scheme.primary.withValues(alpha: 0.5),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 2,
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  trip.arrivalTime,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),

            // Подписи вокзалов
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$originShort (Южный вокзал)',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$destShort (ZOB)',
                    textAlign: TextAlign.right,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),

            // Нижняя строка: места, цена и кнопка бронирования
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.38),
                      ),
                    ),
                    child: Text(
                      '🔥 Свободно ${trip.seatsLeft} ${_seatsWord(trip.seatsLeft)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: const Color(0xFFFFDA75),
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Text(
                    'от €${trip.priceEur.toStringAsFixed(0)}',
                    maxLines: 1,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'Забронировать',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 15,
                          color: scheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.label,
    this.icon,
  });

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11.5, color: scheme.onSurfaceVariant),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
