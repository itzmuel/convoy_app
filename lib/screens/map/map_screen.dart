import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/convoy_provider.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';

class MapScreenBody extends StatefulWidget {
  const MapScreenBody({super.key});

  @override
  State<MapScreenBody> createState() => _MapScreenBodyState();
}

class _MapScreenBodyState extends State<MapScreenBody> {
  static const LatLng _fallbackCenter = LatLng(43.6532, -79.3832);
  static const Duration _signalStaleAfter = Duration(seconds: 45);

  final MapController _mapController = MapController();
  bool _darkLayer = false;
  bool _followMode = true;
  double _zoomOffset = 0;
  LatLng _cameraCenter = _fallbackCenter;
  double _cameraZoom = 13.5;
  LatLng? _lastCameraTarget;
  double? _lastCameraZoom;
  bool _mapReady = false;
  String? _selectedMemberId;
  bool _orderPanelCollapsed = false;

  void _zoomIn() {
    setState(() {
      _zoomOffset = (_zoomOffset + 0.6).clamp(-3.0, 4.0);
      _mapController.move(
        _cameraCenter,
        (_cameraZoom + _zoomOffset).clamp(4.0, 19.0),
      );
    });
  }

  void _zoomOut() {
    setState(() {
      _zoomOffset = (_zoomOffset - 0.6).clamp(-3.0, 4.0);
      _mapController.move(
        _cameraCenter,
        (_cameraZoom + _zoomOffset).clamp(4.0, 19.0),
      );
    });
  }

  void _toggleLayer() {
    setState(() => _darkLayer = !_darkLayer);
  }

  void _showMapSettingsSheet() {
    final provider = context.read<ConvoyProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final maxHeight = MediaQuery.of(sheetContext).size.height * 0.8;
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text('Map Settings', style: AppTextStyles.titleLarge),
              const SizedBox(height: 6),
              const Text(
                'Quick controls for the current map view.',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 16),
              _SettingsTile(
                icon: _darkLayer ? Icons.dark_mode_outlined : Icons.map_outlined,
                title: 'Map style',
                subtitle: _darkLayer ? 'Dark street map' : 'Light street map',
                trailing: Switch.adaptive(
                  value: _darkLayer,
                  onChanged: (_) {
                    Navigator.pop(sheetContext);
                    _toggleLayer();
                  },
                  activeThumbColor: AppColors.primary,
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _toggleLayer();
                },
              ),
              const SizedBox(height: 10),
              _SettingsTile(
                icon: _followMode ? Icons.gps_fixed : Icons.gps_not_fixed,
                title: _followMode ? 'Pause follow' : 'Resume follow',
                subtitle: _followMode
                    ? 'Letting the map stay where you drag it.'
                    : 'Center back on the convoy.',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _toggleFollowMode();
                },
              ),
              const SizedBox(height: 10),
              _SettingsTile(
                icon: Icons.my_location,
                title: 'Recenter convoy',
                subtitle: 'Snap the map back to the current convoy view.',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _recenterMap();
                },
              ),
              const SizedBox(height: 10),
              _SettingsTile(
                icon: Icons.sync,
                title: 'Retry sync now',
                subtitle: provider.hasSyncIssue
                    ? 'Reconnect Firestore listeners and location updates.'
                    : 'Sync is healthy right now.',
                onTap: provider.hasSyncIssue
                    ? () {
                        Navigator.pop(sheetContext);
                        provider.retrySync();
                      }
                    : null,
              ),
              const SizedBox(height: 10),
              _SettingsTile(
                icon: Icons.highlight_off_outlined,
                title: 'Clear selected marker',
                subtitle: 'Hide the member info card on the map.',
                onTap: _selectedMemberId == null
                    ? null
                    : () {
                        Navigator.pop(sheetContext);
                        _clearSelectedMember();
                      },
              ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _toggleFollowMode() {
    setState(() {
      _followMode = !_followMode;
      _lastCameraTarget = null;
      _lastCameraZoom = null;
    });
  }

  void _recenterMap() {
    setState(() {
      _followMode = true;
      _zoomOffset = 0;
      _lastCameraTarget = null;
      _lastCameraZoom = null;
    });
  }

  void _setFreeViewFromGesture() {
    if (!_followMode) return;
    setState(() {
      _followMode = false;
      _lastCameraTarget = null;
      _lastCameraZoom = null;
    });
  }

  void _selectMember(String memberId) {
    setState(() {
      _selectedMemberId = memberId;
    });
  }

  void _clearSelectedMember() {
    if (_selectedMemberId == null) return;
    setState(() {
      _selectedMemberId = null;
    });
  }

  void _setOrderPanelCollapsed(bool value) {
    if (_orderPanelCollapsed == value) return;
    setState(() {
      _orderPanelCollapsed = value;
    });
  }

  List<LatLng> _allCoords(Convoy? convoy) {
    if (convoy == null) return const [];

    final points = <LatLng>[];
    for (final member in convoy.members) {
      if (member.lat != null && member.lng != null) {
        points.add(LatLng(member.lat!, member.lng!));
      }
    }
    for (final trailPoint in convoy.trail) {
      points.add(LatLng(trailPoint.lat, trailPoint.lng));
    }
    return points;
  }

  LatLng? _memberLocation(Convoy? convoy, String memberId) {
    if (convoy == null) return null;
    try {
      final member = convoy.members.firstWhere((m) => m.id == memberId);
      if (member.lat == null || member.lng == null) return null;
      return LatLng(member.lat!, member.lng!);
    } catch (_) {
      return null;
    }
  }

  LatLng _followTarget(Convoy? convoy) {
    if (convoy == null) return _fallbackCenter;

    final lead = convoy.members.where((m) => m.isLead).toList();
    final preferred = lead.isNotEmpty ? lead.first : null;
    if (preferred?.lat != null && preferred?.lng != null) {
      return LatLng(preferred!.lat!, preferred.lng!);
    }

    final selfLocation = _memberLocation(convoy, context.read<ConvoyProvider>().currentUserId);
    if (selfLocation != null) return selfLocation;

    for (final member in convoy.members) {
      if (member.lat != null && member.lng != null) {
        return LatLng(member.lat!, member.lng!);
      }
    }

    return _centerFor(convoy);
  }

  List<LatLng> _followFocusPoints(Convoy? convoy) {
    if (convoy == null) return const [];

    final points = <LatLng>[];
    final lead = convoy.members.where((m) => m.isLead).toList();
    if (lead.isNotEmpty && lead.first.lat != null && lead.first.lng != null) {
      points.add(LatLng(lead.first.lat!, lead.first.lng!));
    }

    if (convoy.trail.isNotEmpty) {
      final recentTrail = convoy.trail.length > 10
          ? convoy.trail.sublist(convoy.trail.length - 10)
          : convoy.trail;
      points.addAll(
        recentTrail.map((trailPoint) => LatLng(trailPoint.lat, trailPoint.lng)),
      );
    }

    final target = _followTarget(convoy);
    if (target != _fallbackCenter || points.isEmpty) {
      points.add(target);
    }

    return points;
  }

  double _zoomForPoints(
    List<LatLng> points, {
    required double fallbackZoom,
    double minZoom = 4.0,
    double maxZoom = 19.0,
  }) {
    if (points.length <= 1) {
      return fallbackZoom.clamp(minZoom, maxZoom);
    }

    final lats = points.map((p) => p.latitude).toList();
    final lngs = points.map((p) => p.longitude).toList();
    final latSpan = (lats.reduce(max) - lats.reduce(min)).abs();
    final lngSpan = (lngs.reduce(max) - lngs.reduce(min)).abs();
    final span = max(latSpan, lngSpan);

    if (span < 0.001) return fallbackZoom.clamp(minZoom, maxZoom);
    if (span < 0.003) return 17.2.clamp(minZoom, maxZoom);
    if (span < 0.008) return 16.4.clamp(minZoom, maxZoom);
    if (span < 0.02) return 15.5.clamp(minZoom, maxZoom);
    if (span < 0.05) return 14.5.clamp(minZoom, maxZoom);
    return 13.4.clamp(minZoom, maxZoom);
  }

  void _syncCamera(Convoy? convoy, double displayZoom) {
    if (!_mapReady) return;

    final target = _followMode ? _followTarget(convoy) : _centerFor(convoy);
    final targetZoom = _followMode
        ? _zoomForPoints(
            _followFocusPoints(convoy),
            fallbackZoom: max(displayZoom, 15.8),
            minZoom: 14.2,
            maxZoom: 17.8,
          )
        : displayZoom;

    final shiftedTarget = _followMode && convoy != null
        ? _leadFirstTarget(convoy, targetZoom)
        : target;

    final shouldMove = _lastCameraTarget == null ||
      (_lastCameraTarget!.latitude - shiftedTarget.latitude).abs() > 0.00001 ||
      (_lastCameraTarget!.longitude - shiftedTarget.longitude).abs() > 0.00001 ||
        (_lastCameraZoom == null || (_lastCameraZoom! - targetZoom).abs() > 0.01);

    if (!shouldMove) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady) return;
      _mapController.move(shiftedTarget, targetZoom);
      _lastCameraTarget = shiftedTarget;
      _lastCameraZoom = targetZoom;
    });
  }

  LatLng _leadFirstTarget(Convoy convoy, double zoom) {
    final lead = convoy.members.where((m) => m.isLead).toList();
    final leadLocation = lead.isNotEmpty && lead.first.lat != null && lead.first.lng != null
        ? LatLng(lead.first.lat!, lead.first.lng!)
        : _followTarget(convoy);

    final leadShift = zoom >= 16.8 ? 0.0022 : zoom >= 15.6 ? 0.0014 : 0.0008;
    return LatLng(leadLocation.latitude + leadShift, leadLocation.longitude);
  }

  LatLng _centerFor(Convoy? convoy) {
    final points = _allCoords(convoy);
    if (points.isEmpty) return _fallbackCenter;

    final lat = points.map((p) => p.latitude).reduce((a, b) => a + b) /
        points.length;
    final lng = points.map((p) => p.longitude).reduce((a, b) => a + b) /
        points.length;
    return LatLng(lat, lng);
  }

  double _baseZoomFor(Convoy? convoy) {
    final points = _allCoords(convoy);
    if (points.length <= 1) return 15.0;

    final lats = points.map((p) => p.latitude).toList();
    final lngs = points.map((p) => p.longitude).toList();
    final latSpan = (lats.reduce(max) - lats.reduce(min)).abs();
    final lngSpan = (lngs.reduce(max) - lngs.reduce(min)).abs();
    final span = max(latSpan, lngSpan);

    if (span < 0.002) return 15.6;
    if (span < 0.01) return 14.6;
    if (span < 0.03) return 13.5;
    if (span < 0.08) return 12.4;
    return 11.3;
  }

  List<Marker> _buildMarkers(Convoy? convoy) {
    if (convoy == null) return const [];

    return convoy.members
        .where((m) => m.lat != null && m.lng != null)
        .map(
          (member) => Marker(
            point: LatLng(member.lat!, member.lng!),
            width: 84,
            height: 84,
            child: GestureDetector(
              onTap: () => _selectMember(member.id),
              child: _MapMarker(member: member, darkLayer: _darkLayer),
            ),
          ),
        )
        .toList();
  }

  ConvoyMember? _selectedMember(Convoy? convoy) {
    if (convoy == null || _selectedMemberId == null) return null;
    try {
      return convoy.members.firstWhere((m) => m.id == _selectedMemberId);
    } catch (_) {
      return null;
    }
  }

  bool _hasStaleSignal(Convoy? convoy) {
    if (convoy == null) return true;
    final connectedCount = convoy.members.where((m) => m.isConnected).length;
    if (connectedCount == 0) return true;
    if (convoy.members.length <= 1) return false;
    if (convoy.trail.isEmpty) return false;
    final latest = convoy.trail.last.timestamp;
    return DateTime.now().difference(latest) > _signalStaleAfter;
  }

  List<Marker> _buildTrailMarkers(Convoy? convoy) {
    if (convoy?.trail.isEmpty != false) return const [];
    final trail = convoy!.trail;
    final markers = <Marker>[];

    for (var index = 1; index < trail.length; index += 4) {
      final previous = trail[index - 1];
      final current = trail[index];
      final bearing = _bearingBetween(
        LatLng(previous.lat, previous.lng),
        LatLng(current.lat, current.lng),
      );

      markers.add(
        Marker(
          point: LatLng(current.lat, current.lng),
          width: 28,
          height: 28,
          child: Transform.rotate(
            angle: bearing * pi / 180,
            child: const Icon(
              Icons.navigation_rounded,
              size: 18,
              color: AppColors.trailBlue,
            ),
          ),
        ),
      );
    }

    final latest = trail.last;
    final leadBearing = trail.length > 1
        ? _bearingBetween(
            LatLng(trail[trail.length - 2].lat, trail[trail.length - 2].lng),
            LatLng(latest.lat, latest.lng),
          )
        : 0.0;

    markers.add(
      Marker(
        point: LatLng(latest.lat, latest.lng),
        width: 46,
        height: 46,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary.withValues(alpha: 0.22),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Center(
            child: Transform.rotate(
              angle: leadBearing * pi / 180,
              child: const Icon(
                Icons.navigation_rounded,
                size: 20,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ),
    );

    return markers;
  }

  List<Polyline> _buildTrailPolylines(List<TrailPoint> trail) {
    if (trail.length < 2) return const [];

    final segments = <Polyline>[];
    final lastIndex = trail.length - 1;

    for (var index = 1; index < trail.length; index++) {
      final progress = index / lastIndex;
      final fade = 0.08 + (0.92 * progress);
      final baseColor = AppColors.trailBlue.withValues(alpha: fade);
      final segmentWidth = index == lastIndex ? 6.5 : 4.5;

      segments.add(
        Polyline(
          points: [
            LatLng(trail[index - 1].lat, trail[index - 1].lng),
            LatLng(trail[index].lat, trail[index].lng),
          ],
          strokeWidth: segmentWidth,
          color: baseColor,
        ),
      );
    }

    return segments;
  }

  double _bearingBetween(LatLng from, LatLng to) {
    final fromLat = from.latitude * pi / 180;
    final toLat = to.latitude * pi / 180;
    final deltaLng = (to.longitude - from.longitude) * pi / 180;

    final y = sin(deltaLng) * cos(toLat);
    final x = cos(fromLat) * sin(toLat) -
        sin(fromLat) * cos(toLat) * cos(deltaLng);
    final bearing = atan2(y, x) * 180 / pi;
    return (bearing + 360) % 360;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ConvoyProvider>(
      builder: (context, provider, _) {
        final convoy = provider.activeConvoy;
        _cameraCenter = _centerFor(convoy);
        _cameraZoom = _baseZoomFor(convoy);
        final displayZoom = (_cameraZoom + _zoomOffset).clamp(4.0, 19.0);
        final trail = convoy?.trail ?? const <TrailPoint>[];
        final signalStale = _hasStaleSignal(convoy);
        final hasSyncIssue = provider.hasSyncIssue;
        final modeLabel = _followMode ? 'FOLLOW MODE' : 'FREE VIEW';
        final floatingBottom = convoy != null
          ? (_orderPanelCollapsed ? 124.0 : 314.0)
          : 100.0;
        final memberCardBottom = convoy != null
          ? (_orderPanelCollapsed ? 156.0 : 228.0)
          : 120.0;
        _syncCamera(convoy, displayZoom);
        final tileUrl = _darkLayer
            ? 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
            : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
        final selectedMember = _selectedMember(convoy);

        return SafeArea(
          top: true,
          bottom: false,
          left: false,
          right: false,
          child: SizedBox.expand(
            child: Stack(
              children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _cameraCenter,
                  initialZoom: displayZoom,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all,
                  ),
                  onTap: (_, __) => _clearSelectedMember(),
                  onPositionChanged: (_, hasGesture) {
                    if (hasGesture) {
                      _setFreeViewFromGesture();
                    }
                  },
                  onMapReady: () {
                    _mapReady = true;
                    _mapController.move(_cameraCenter, displayZoom);
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate: tileUrl,
                    userAgentPackageName: 'com.convoy.convoy_app',
                    tileProvider: NetworkTileProvider(),
                  ),
                  if (trail.isNotEmpty)
                    PolylineLayer(
                      polylines: [
                        ..._buildTrailPolylines(trail).map(
                          (segment) => Polyline(
                            points: segment.points,
                            strokeWidth: segment.strokeWidth + 3,
                            color:
                                AppColors.surface.withValues(alpha: 0.28),
                          ),
                        ),
                        ..._buildTrailPolylines(trail),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      ..._buildMarkers(convoy),
                      ..._buildTrailMarkers(convoy),
                    ],
                  ),
                ],
              ),
            ),
            if (convoy != null)
              Consumer<ConvoyProvider>(
                builder: (context, provider, _) {
                  if (!provider.notificationsEnabled) {
                    return const SizedBox.shrink();
                  }
                  return _RegroupAlertBanner(convoy: convoy);
                },
              ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                  children: [
                    if (Navigator.of(context).canPop())
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.surface.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new,
                            color: AppColors.textPrimary,
                            size: 16,
                          ),
                        ),
                      ),
                    if (Navigator.of(context).canPop()) const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Stack(
                          alignment: Alignment.centerRight,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 40),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.location_on,
                                    color: AppColors.primary,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          convoy?.name ?? 'No Active Convoy',
                                          style: AppTextStyles.labelLarge,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (convoy?.destination != null &&
                                            convoy!.destination!.trim().isNotEmpty)
                                          Text(
                                            convoy.destination!,
                                            style: AppTextStyles.bodyMedium.copyWith(
                                              fontSize: 11,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (convoy?.isLive == true) const LiveBadge(),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: signalStale
                                          ? AppColors.warning.withValues(alpha: 0.14)
                                          : hasSyncIssue
                                          ? AppColors.warning.withValues(alpha: 0.14)
                                          : _followMode
                                          ? AppColors.primary.withValues(alpha: 0.16)
                                          : AppColors.surfaceAlt.withValues(alpha: 0.9),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: signalStale
                                            ? AppColors.warning.withValues(alpha: 0.6)
                                            : hasSyncIssue
                                            ? AppColors.warning.withValues(alpha: 0.6)
                                            : _followMode
                                            ? AppColors.primary.withValues(alpha: 0.55)
                                            : AppColors.cardBorder,
                                      ),
                                    ),
                                    child: Text(
                                      signalStale
                                          ? 'SIGNAL STALE'
                                          : hasSyncIssue
                                          ? 'RECONNECTING'
                                          : modeLabel,
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: signalStale
                                            ? AppColors.warning
                                            : hasSyncIssue
                                            ? AppColors.warning
                                            : _followMode
                                            ? AppColors.primary
                                            : AppColors.textSecondary,
                                        letterSpacing: 0.9,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: _showMapSettingsSheet,
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceAlt.withValues(alpha: 0.7),
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(color: AppColors.cardBorder),
                                ),
                                child: const Icon(
                                  Icons.settings_outlined,
                                  color: AppColors.textSecondary,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  ),
                ),
            Positioned(
              right: 16,
              bottom: floatingBottom,
              child: Column(
                children: [
                  _MapBtn(icon: Icons.add, onTap: _zoomIn),
                  const SizedBox(height: 6),
                  _MapBtn(icon: Icons.remove, onTap: _zoomOut),
                  const SizedBox(height: 6),
                  _MapBtn(icon: Icons.layers_outlined, onTap: _toggleLayer),
                  if (!_orderPanelCollapsed) ...[
                    const SizedBox(height: 6),
                    _MapBtn(
                      icon: _followMode ? Icons.gps_fixed : Icons.gps_not_fixed,
                      onTap: _toggleFollowMode,
                      active: _followMode && !signalStale,
                    ),
                  ],
                ],
              ),
            ),
            if (!_followMode)
              Positioned(
                right: 16,
                top: 90,
                child: GestureDetector(
                  onTap: _recenterMap,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.primary),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.gps_fixed,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Resume Follow',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (hasSyncIssue)
              Positioned(
                left: 16,
                right: 16,
                top: 90,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.wifi_off_rounded,
                        color: AppColors.warning,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          provider.syncIssueDisplayMessage,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              left: 16,
              bottom: floatingBottom,
              child: _TrailLegend(darkLayer: _darkLayer),
            ),
            if (selectedMember != null)
              Positioned(
                left: 16,
                right: 16,
                bottom: memberCardBottom,
                child: _MemberInfoCard(member: selectedMember),
              ),
            if (convoy != null && _orderPanelCollapsed)
              Consumer<ConvoyProvider>(
                builder: (context, provider, _) {
                  if (!provider.pttEnabled) return const SizedBox.shrink();
                  return Positioned(
                    left: 0,
                    right: 0,
                    bottom: floatingBottom + 6,
                    child: Align(
                      alignment: Alignment.center,
                      child: _RoundPttButton(),
                    ),
                  );
                },
              ),
                if (convoy != null)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: GestureDetector(
                      onVerticalDragEnd: (details) {
                        final velocity = details.primaryVelocity ?? 0;
                        if (velocity > 150) {
                          _setOrderPanelCollapsed(true);
                        } else if (velocity < -150) {
                          _setOrderPanelCollapsed(false);
                        }
                      },
                      child: _ConvoyBottomSheet(
                        convoy: convoy,
                        collapsed: _orderPanelCollapsed,
                        onToggleCollapsed: () =>
                            _setOrderPanelCollapsed(!_orderPanelCollapsed),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: MapScreenBody(),
    );
  }
}

class _MapBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool active;

  const _MapBtn({
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.18)
              : AppColors.surface.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: active
                ? AppColors.primary.withValues(alpha: 0.65)
                : AppColors.cardBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(
          icon,
          color: active ? AppColors.primary : AppColors.textSecondary,
          size: 18,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.labelLarge),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
          if (trailing != null) trailing!,
          if (trailing == null)
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
        ],
      ),
    );

    if (onTap == null) return Opacity(opacity: 0.5, child: tile);

    return GestureDetector(
      onTap: onTap,
      child: tile,
    );
  }
}

class _TrailLegend extends StatelessWidget {
  final bool darkLayer;

  const _TrailLegend({required this.darkLayer});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_rounded, size: 12, color: AppColors.primary),
              const SizedBox(width: 5),
              Text(
                'Lead',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 16,
                height: 3,
                decoration: BoxDecoration(
                  color: darkLayer
                      ? const Color(0xFFFBBF24)
                      : AppColors.trailBlue,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                'Trail',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.rotate(
                angle: pi / 4,
                child: Icon(
                  Icons.navigation_rounded,
                  size: 12,
                  color: darkLayer
                      ? const Color(0xFFFBBF24)
                      : AppColors.primary,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                'Direction',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MapMarker extends StatelessWidget {
  final ConvoyMember member;
  final bool darkLayer;

  const _MapMarker({required this.member, required this.darkLayer});

  @override
  Widget build(BuildContext context) {
    final color = member.isLead
        ? (darkLayer ? const Color(0xFFFBBF24) : AppColors.primary)
        : member.isConnected
            ? Colors.white
            : AppColors.danger;
    final isLead = member.isLead;

    return Center(
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: isLead ? 52 : 38,
            height: isLead ? 52 : 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isLead
                  ? (darkLayer
                    ? const Color(0xFFFBBF24).withValues(alpha: 0.28)
                    : AppColors.primary.withValues(alpha: 0.28))
                  : color.withValues(alpha: 0.18),
              border: isLead
                  ? Border.all(color: Colors.white, width: 2)
                  : null,
            ),
          ),
          Container(
            width: isLead ? 28 : 20,
            height: isLead ? 28 : 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              border: Border.all(color: AppColors.surface, width: 2),
              boxShadow: isLead
                  ? [
                      BoxShadow(
                        color: (darkLayer
                                ? const Color(0xFFFBBF24)
                                : AppColors.primary)
                            .withValues(alpha: 0.45),
                        blurRadius: 14,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
          ),
              Center(
                child: Transform.rotate(
                  angle: member.isLead ? 0 : 0,
                  child: Icon(
                    isLead ? Icons.shield_rounded : Icons.navigation_rounded,
                    size: isLead ? 22 : 20,
                    color: isLead ? Colors.white : AppColors.primary,
                  ),
                ),
              ),
          if (isLead)
            Positioned(
              top: -6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Text(
                  'LEAD',
                  style: TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 0,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isLead ? 8 : 6,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Text(
                member.position.toString(),
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontFamily: 'Urbanist',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberInfoCard extends StatelessWidget {
  final ConvoyMember member;

  const _MemberInfoCard({required this.member});

  @override
  Widget build(BuildContext context) {
    final speed = member.speedKmh?.toInt() ?? 0;
    final statusColor = member.isConnected ? AppColors.accent : AppColors.danger;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: member.isLead ? AppColors.primary : AppColors.cardBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: member.isLead
                  ? AppColors.primaryGradient
                  : const LinearGradient(
                      colors: [AppColors.surfaceAlt, AppColors.surface],
                    ),
              shape: BoxShape.circle,
              border: Border.all(
                color: member.isLead ? AppColors.primary : AppColors.cardBorder,
              ),
            ),
            child: Center(
              child: Text(
                member.name.substring(0, 1),
                style: const TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(member.name, style: AppTextStyles.labelLarge),
                    if (member.isLead) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGlow,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'LEAD',
                          style: TextStyle(
                            fontFamily: 'Urbanist',
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryLight,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(member.carNickname, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                member.isConnected ? '$speed km/h' : 'Offline',
                style: AppTextStyles.labelLarge.copyWith(color: statusColor),
              ),
              const SizedBox(height: 2),
              Text(
                member.isConnected ? 'Connected' : 'Signal Lost',
                style: AppTextStyles.labelSmall.copyWith(color: statusColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConvoyBottomSheet extends StatelessWidget {
  final Convoy convoy;
  final bool collapsed;
  final VoidCallback onToggleCollapsed;

  const _ConvoyBottomSheet({
    required this.convoy,
    required this.collapsed,
    required this.onToggleCollapsed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: GestureDetector(
              onTap: onToggleCollapsed,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 10),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'CONVOY ORDER',
                  style: AppTextStyles.labelSmall.copyWith(
                    letterSpacing: 1.2,
                    color: AppColors.textMuted,
                  ),
                ),
                Row(
                  children: [
                    const Icon(Icons.group_outlined,
                        size: 14, color: AppColors.accent),
                    const SizedBox(width: 4),
                    Text(
                      '${convoy.activeMemberCount} Riders Active',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: onToggleCollapsed,
                      child: Icon(
                        collapsed
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (convoy.distanceRemainingKm != null)
                      Row(
                        children: [
                          const Icon(Icons.refresh,
                              size: 14, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(
                            'Regroup ${convoy.distanceRemainingKm!.toStringAsFixed(1)}km',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (collapsed) const SizedBox(height: 10),
          if (!collapsed) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 90,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: convoy.members.length,
              separatorBuilder: (_, __) => const SizedBox(width: 4),
              itemBuilder: (_, i) {
                final member = convoy.members[i];
                return _BottomMemberTile(member: member);
              },
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Consumer<ConvoyProvider>(
              builder: (context, provider, _) {
                if (!provider.pttEnabled) return const SizedBox.shrink();
                return _PttButton();
              },
            ),
          ),
          ],
        ],
      ),
    );
  }
}

class _RoundPttButton extends StatefulWidget {
  @override
  State<_RoundPttButton> createState() => _RoundPttButtonState();
}

class _RoundPttButtonState extends State<_RoundPttButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: _pressed ? AppColors.liveGradient : AppColors.primaryGradient,
          border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Icon(
          _pressed ? Icons.mic : Icons.mic_none,
          color: Colors.white,
          size: 22,
        ),
      ),
    );
  }
}

class _BottomMemberTile extends StatelessWidget {
  final ConvoyMember member;

  const _BottomMemberTile({required this.member});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: member.isLead
                    ? AppColors.primaryGradient
                    : const LinearGradient(
                        colors: [AppColors.surfaceAlt, AppColors.surface],
                      ),
                border: Border.all(
                  color: member.isConnected
                      ? (member.isLead
                          ? AppColors.primary
                          : AppColors.cardBorder)
                      : AppColors.danger,
                  width: 2,
                ),
              ),
              child: Center(
                child: Text(
                  member.name.substring(0, 1),
                  style: const TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            Positioned(
              top: -6,
              right: -6,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: member.isLead ? AppColors.primary : AppColors.surfaceAlt,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 1.5),
                ),
                child: Center(
                  child: Text(
                    '${member.position}',
                    style: const TextStyle(
                      fontFamily: 'Urbanist',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(member.name, style: AppTextStyles.labelSmall),
      ],
    );
  }
}

class _PttButton extends StatefulWidget {
  @override
  State<_PttButton> createState() => _PttButtonState();
}

class _PttButtonState extends State<_PttButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        height: 52,
        decoration: BoxDecoration(
          gradient: _pressed ? AppColors.liveGradient : AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _pressed
              ? [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _pressed ? Icons.mic : Icons.mic_none,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              _pressed ? 'TALKING...' : 'HOLD TO TALK',
              style: const TextStyle(
                fontFamily: 'Urbanist',
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: Colors.white,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RegroupAlertBanner extends StatefulWidget {
  final Convoy convoy;

  const _RegroupAlertBanner({required this.convoy});

  @override
  State<_RegroupAlertBanner> createState() => _RegroupAlertBannerState();
}

class _RegroupAlertBannerState extends State<_RegroupAlertBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _fade = Tween(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  ConvoyMember? _laggingMember() {
    final avg = widget.convoy.averageSpeedKmh;
    if (avg < 60) return null;
    try {
      return widget.convoy.members.firstWhere(
        (m) => m.isConnected && (m.speedKmh ?? avg) < avg * 0.65,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lagging = _laggingMember();
    final disconnected = widget.convoy.members.where((m) => !m.isConnected).toList();

    if (lagging == null && disconnected.isEmpty) {
      return const SizedBox.shrink();
    }

    final isDisconnect = lagging == null && disconnected.isNotEmpty;
    final member = lagging ?? disconnected.first;
    final message = isDisconnect
        ? '${member.name} has disconnected!'
        : '${member.name} is falling behind — Regroup?';
    final color = isDisconnect ? AppColors.danger : AppColors.warning;

    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: 76),
        child: FadeTransition(
          opacity: _fade,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.6)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDisconnect
                      ? Icons.wifi_off_rounded
                      : Icons.warning_amber_rounded,
                  color: color,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    message,
                    style: TextStyle(
                      fontFamily: 'Urbanist',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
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
