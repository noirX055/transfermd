import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' hide Path;

import '../data/mapbox_config.dart';

/// Интерактивная живая API-карта маршрута (Web Mercator, панорамирование и pinch-to-zoom):
/// - по умолчанию использует бесплатные тёмные тайлы CartoDB Dark Matter (OpenStreetMap, без ключа)
///   и бесплатный OSRM Routing API для построения реального автомаршрута;
/// - при наличии публичного ключа Mapbox (`pk.*`) автоматически переключается на Mapbox Dark v11.
class MapboxRouteMap extends StatefulWidget {
  const MapboxRouteMap({
    super.key,
    required this.originCity,
    required this.destinationCity,
    this.customAccessToken,
    this.bottomSheetPadding = 320,
    this.interactive = true,
    this.showAttribution = true,
    this.latOffsetOverride,
  });

  final String originCity;
  final String destinationCity;
  final String? customAccessToken;
  final double bottomSheetPadding;
  final bool interactive;
  final bool showAttribution;
  final double? latOffsetOverride;

  @override
  State<MapboxRouteMap> createState() => _MapboxRouteMapState();
}

class _MapboxRouteMapState extends State<MapboxRouteMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  )..repeat();

  List<LatLng> _routePoints = const [];
  late LatLng _cameraCenter;
  double _zoom = 4.6;

  Offset? _lastFocalPoint;
  double _baseZoom = 4.6;

  String get _effectiveToken {
    final custom = widget.customAccessToken?.trim() ?? '';
    if (custom.startsWith('pk.')) return custom;
    return MapboxConfig.effectiveToken;
  }

  bool get _hasMapboxToken => _effectiveToken.startsWith('pk.');

  @override
  void initState() {
    super.initState();
    _fitToCurrentRoute();
    _rebuildRoute();
  }

  @override
  void didUpdateWidget(covariant MapboxRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.originCity != widget.originCity ||
        oldWidget.destinationCity != widget.destinationCity ||
        oldWidget.customAccessToken != widget.customAccessToken) {
      _fitToCurrentRoute();
      _rebuildRoute();
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _fitToCurrentRoute() {
    final origin = MapboxConfig.coordsForCity(widget.originCity);
    final destination = MapboxConfig.coordsForCity(widget.destinationCity);

    final latOffset =
        widget.latOffsetOverride ?? (widget.bottomSheetPadding > 120 ? 2.4 : 0.0);
    final midLat = (origin.latitude + destination.latitude) / 2 - latOffset;
    final midLng = (origin.longitude + destination.longitude) / 2;

    final dLat = (origin.latitude - destination.latitude).abs();
    final dLng = (origin.longitude - destination.longitude).abs();
    final span = math.max(dLat * 1.4, dLng);

    if (span < 2.5) {
      _zoom = 7.0;
    } else if (span < 6.0) {
      _zoom = 5.6;
    } else if (span < 14.0) {
      _zoom = 4.6;
    } else {
      _zoom = 4.1;
    }
    _cameraCenter = LatLng(
      midLat.clamp(-75.0, 75.0),
      midLng.clamp(-179.0, 179.0),
    );
  }

  Future<void> _rebuildRoute() async {
    final start = MapboxConfig.coordsForCity(widget.originCity);
    final end = MapboxConfig.coordsForCity(widget.destinationCity);

    // 1. Мгновенная плавная кривая до ответа сети
    const segments = 40;
    final midLat = (start.latitude + end.latitude) / 2;
    final midLng = (start.longitude + end.longitude) / 2;
    final dLng = (end.longitude - start.longitude).abs();
    final controlLat = midLat + (dLng * 0.14).clamp(0.5, 2.3);

    final fallback = <LatLng>[];
    for (var i = 0; i <= segments; i++) {
      final t = i / segments;
      final u = 1 - t;
      fallback.add(
        LatLng(
          u * u * start.latitude + 2 * u * t * controlLat + t * t * end.latitude,
          u * u * start.longitude + 2 * u * t * midLng + t * t * end.longitude,
        ),
      );
    }
    if (mounted) {
      setState(() => _routePoints = fallback);
    }

    // 2. Бесплатный расчёт реального автомаршрута через OSRM Public API (без ключа)
    //    или Mapbox Directions API v5 (если указан токен pk.*)
    try {
      final coords =
          '${start.longitude},${start.latitude};${end.longitude},${end.latitude}';
      final uri = _hasMapboxToken
          ? Uri.parse(
              'https://api.mapbox.com/directions/v5/mapbox/driving/$coords'
              '?geometries=geojson&overview=simplified&access_token=$_effectiveToken',
            )
          : Uri.parse(
              'https://router.project-osrm.org/route/v1/driving/$coords'
              '?overview=simplified&geometries=geojson',
            );
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final routes = data['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          final geometry = routes.first['geometry'] as Map<String, dynamic>?;
          final raw = geometry?['coordinates'] as List<dynamic>?;
          if (raw != null && raw.length >= 2 && mounted) {
            final parsed = raw
                .map(
                  (c) => LatLng(
                    (c[1] as num).toDouble(),
                    (c[0] as num).toDouble(),
                  ),
                )
                .toList();
            setState(() => _routePoints = parsed);
          }
        }
      }
    } catch (_) {
      // В оффлайн-режиме и widget-тестах остаётся плавная кривая
    }
  }

  static Offset _latLngToWorld(LatLng pos, double zoom) {
    final worldSize = 256.0 * math.pow(2.0, zoom);
    final x = (pos.longitude + 180.0) / 360.0 * worldSize;
    final sinLat = math.sin(pos.latitude.clamp(-85.0, 85.0) * math.pi / 180.0);
    final y =
        (0.5 - math.log((1.0 + sinLat) / (1.0 - sinLat)) / (4.0 * math.pi)) *
            worldSize;
    return Offset(x, y);
  }

  static LatLng _worldToLatLng(Offset world, double zoom) {
    final worldSize = 256.0 * math.pow(2.0, zoom);
    final lng = (world.dx / worldSize) * 360.0 - 180.0;
    final n = math.pi - 2.0 * math.pi * world.dy / worldSize;
    final lat = 180.0 / math.pi * math.atan(0.5 * (math.exp(n) - math.exp(-n)));
    return LatLng(lat.clamp(-80.0, 80.0), ((lng + 180.0) % 360.0) - 180.0);
  }

  /// URL базового тайла: Mapbox Dark v11 (при наличии токена) или бесплатный Esri World Dark Gray Base (без ключа).
  String _tileUrl(int z, int x, int y) {
    if (_hasMapboxToken) {
      return 'https://api.mapbox.com/styles/v1/${MapboxConfig.darkStyleId}/tiles/512/$z/$x/$y@2x?access_token=$_effectiveToken';
    }
    return 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/$z/$y/$x';
  }

  /// URL слоя подписей городов и границ для Esri Dark Gray (бесплатно, без ключа).
  String _labelTileUrl(int z, int x, int y) {
    return 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/$z/$y/$x';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final origin = MapboxConfig.coordsForCity(widget.originCity);
    final destination = MapboxConfig.coordsForCity(widget.destinationCity);
    final originName = widget.originCity.split(',').first.trim();
    final destName = widget.destinationCity.split(',').first.trim();

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final screenCenter = Offset(size.width / 2, size.height / 2);
        final centerWorld = _latLngToWorld(_cameraCenter, _zoom);

        Offset toScreen(LatLng ll) {
          final w = _latLngToWorld(ll, _zoom);
          return screenCenter + (w - centerWorld);
        }

        final int tileZ = _zoom.floor().clamp(2, 16);
        final double scale = math.pow(2.0, _zoom - tileZ).toDouble();
        final double scaledTileSize = 256.0 * scale;
        final int maxTiles = 1 << tileZ;
        final topLeftWorld = centerWorld - screenCenter;
        final bottomRightWorld = centerWorld + screenCenter;

        final int minTx = (topLeftWorld.dx / scaledTileSize).floor() - 1;
        final int maxTx = (bottomRightWorld.dx / scaledTileSize).ceil() + 1;
        final int minTy =
            (topLeftWorld.dy / scaledTileSize).floor().clamp(0, maxTiles - 1);
        final int maxTy = (bottomRightWorld.dy / scaledTileSize)
            .ceil()
            .clamp(0, maxTiles - 1);

        final tileWidgets = <Widget>[];
        for (int ty = minTy; ty <= maxTy; ty++) {
          for (int tx = minTx; tx <= maxTx; tx++) {
            final wrappedTx = ((tx % maxTiles) + maxTiles) % maxTiles;
            final url = _tileUrl(tileZ, wrappedTx, ty);
            tileWidgets.add(
              Positioned(
                key: ValueKey('tile-$tileZ-$wrappedTx-$ty-$_hasMapboxToken'),
                left: tx * scaledTileSize - topLeftWorld.dx,
                top: ty * scaledTileSize - topLeftWorld.dy,
                width: scaledTileSize + 0.6,
                height: scaledTileSize + 0.6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      url,
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                    if (!_hasMapboxToken)
                      Image.network(
                        _labelTileUrl(tileZ, wrappedTx, ty),
                        fit: BoxFit.fill,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
            );
          }
        }

        final screenRoutePoints = _routePoints.map(toScreen).toList();
        final originScreen = toScreen(origin);
        final destScreen = toScreen(destination);

        final mapStack = Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Мгновенная тёмная подложка до подгрузки тайлов
            Positioned.fill(
              child: CustomPaint(
                painter: _DarkCartographyPainter(
                  topLeftWorld: topLeftWorld,
                  tileSize: scaledTileSize,
                  surfaceColor: scheme.surface,
                  gridColor: scheme.outlineVariant,
                ),
              ),
            ),

            // Живые бесплатные тайлы CartoDB Dark Matter (OSM) / Mapbox Dark v11
            ...tileWidgets,

            // Светящаяся золотая трасса маршрута + движущийся шаттл
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (context, _) => CustomPaint(
                    painter: _RoutePolylinePainter(
                      points: screenRoutePoints,
                      pulse: _pulseCtrl.value,
                      primaryColor: scheme.primary,
                      surfaceColor: scheme.surface,
                    ),
                  ),
                ),
              ),
            ),

            // Маркеры городов Откуда и Куда
            AnimatedBuilder(
              animation: _pulseCtrl,
              builder: (context, _) => Stack(
                children: [
                  Positioned(
                    left: originScreen.dx - 68,
                    top: originScreen.dy - 50,
                    width: 136,
                    child: IgnorePointer(
                      child: _CityPin(
                        label: originName,
                        isOrigin: true,
                        pulse: _pulseCtrl.value,
                      ),
                    ),
                  ),
                  Positioned(
                    left: destScreen.dx - 68,
                    top: destScreen.dy - 50,
                    width: 136,
                    child: IgnorePointer(
                      child: _CityPin(
                        label: destName,
                        isOrigin: false,
                        pulse: _pulseCtrl.value,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (widget.showAttribution)
              Positioned(
                left: 14,
                bottom: widget.bottomSheetPadding > 0
                    ? widget.bottomSheetPadding + 10
                    : 12,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      _hasMapboxToken
                          ? '© Mapbox · © OpenStreetMap'
                          : '© Esri Dark Gray · OSRM',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                    ),
                  ),
                ),
              ),
          ],
        );

        if (!widget.interactive) return mapStack;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: (details) {
            _lastFocalPoint = details.localFocalPoint;
            _baseZoom = _zoom;
          },
          onScaleUpdate: (details) {
            setState(() {
              if (_lastFocalPoint != null) {
                final delta = details.localFocalPoint - _lastFocalPoint!;
                final updated = _latLngToWorld(_cameraCenter, _zoom) - delta;
                _cameraCenter = _worldToLatLng(updated, _zoom);
                _lastFocalPoint = details.localFocalPoint;
              }
              if ((details.scale - 1.0).abs() > 0.01) {
                _zoom = (_baseZoom + math.log(details.scale) / math.ln2)
                    .clamp(3.0, 15.0);
              }
            });
          },
          child: mapStack,
        );
      },
    );
  }
}

class _DarkCartographyPainter extends CustomPainter {
  const _DarkCartographyPainter({
    required this.topLeftWorld,
    required this.tileSize,
    required this.surfaceColor,
    required this.gridColor,
  });

  final Offset topLeftWorld;
  final double tileSize;
  final Color surfaceColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = surfaceColor);

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.22)
      ..strokeWidth = 1.0;

    final step = (tileSize / 2).clamp(48.0, 160.0);
    final startX = -(topLeftWorld.dx % step);
    final startY = -(topLeftWorld.dy % step);

    for (double x = startX; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = startY; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DarkCartographyPainter oldDelegate) =>
      oldDelegate.topLeftWorld != topLeftWorld ||
      oldDelegate.tileSize != tileSize;
}

class _RoutePolylinePainter extends CustomPainter {
  const _RoutePolylinePainter({
    required this.points,
    required this.pulse,
    required this.primaryColor,
    required this.surfaceColor,
  });

  final List<Offset> points;
  final double pulse;
  final Color primaryColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = primaryColor.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = primaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final idx =
        (pulse * (points.length - 1)).round().clamp(0, points.length - 1);
    final pos = points[idx];
    canvas.drawCircle(
      pos,
      11,
      Paint()..color = primaryColor.withValues(alpha: 0.28),
    );
    canvas.drawCircle(pos, 6, Paint()..color = surfaceColor);
    canvas.drawCircle(
      pos,
      6,
      Paint()
        ..color = primaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }

  @override
  bool shouldRepaint(covariant _RoutePolylinePainter oldDelegate) =>
      oldDelegate.pulse != pulse || oldDelegate.points != points;
}

class _CityPin extends StatelessWidget {
  const _CityPin({
    required this.label,
    required this.isOrigin,
    required this.pulse,
  });

  final String label;
  final bool isOrigin;
  final double pulse;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final wave = (math.sin(pulse * 2 * math.pi) + 1) / 2;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isOrigin ? scheme.primary : scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: isOrigin ? scheme.onPrimary : scheme.primary,
              width: 1.2,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: isOrigin ? scheme.onPrimary : scheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 15 + wave * 4,
          height: 15 + wave * 4,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (isOrigin ? scheme.primary : scheme.onSurface)
                .withValues(alpha: 0.24),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOrigin ? scheme.primary : scheme.onSurface,
              border: Border.all(color: scheme.surface, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}
