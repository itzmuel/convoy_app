import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/models.dart';
import '../../core/convoy_provider.dart';
import '../../widgets/shared_widgets.dart';

// Exported so home_screen.dart can embed it
class MapScreenBody extends StatelessWidget {
  const MapScreenBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ConvoyProvider>(
      builder: (context, provider, _) {
        final convoy = provider.activeConvoy;
        return Stack(
          children: [
            // ─── Fake Map Background ─────────────────────────────────────
            _FakeMapCanvas(convoy: convoy),

            // ─── Regroup Alert Banner ────────────────────────────────────
            if (convoy != null)
              _RegroupAlertBanner(convoy: convoy),

            // ─── Top Bar ────────────────────────────────────────────────
            SafeArea(
              child: Padding(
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
                            border:
                                Border.all(color: AppColors.cardBorder),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new,
                              color: AppColors.textPrimary, size: 16),
                        ),
                      ),
                    if (Navigator.of(context).canPop())
                      const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(14),
                          border:
                              Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on,
                                color: AppColors.primary, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    convoy?.name ?? 'No Active Convoy',
                                    style: AppTextStyles.labelLarge,
                                  ),
                                  if (convoy?.destination != null)
                                    Text(
                                      convoy!.destination!,
                                      style: AppTextStyles.bodyMedium
                                          .copyWith(fontSize: 11),
                                    ),
                                ],
                              ),
                            ),
                            if (convoy?.isLive == true)
                              const LiveBadge(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: const Icon(Icons.settings_outlined,
                          color: AppColors.textSecondary, size: 18),
                    ),
                  ],
                ),
              ),
            ),

            // ─── Map Controls ────────────────────────────────────────────
            Positioned(
              right: 16,
              bottom: convoy != null ? 260 : 100,
              child: Column(
                children: [
                  _MapBtn(
                      icon: Icons.add,
                      onTap: () {}),
                  const SizedBox(height: 8),
                  _MapBtn(
                      icon: Icons.remove,
                      onTap: () {}),
                  const SizedBox(height: 8),
                  _MapBtn(
                      icon: Icons.layers_outlined,
                      onTap: () {}),
                ],
              ),
            ),

            // ─── Bottom Sheet ────────────────────────────────────────────
            if (convoy != null)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _ConvoyBottomSheet(convoy: convoy),
              ),
          ],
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

// ─── Fake Map Canvas (Custom Painter) ────────────────────────────────────────
class _FakeMapCanvas extends StatelessWidget {
  final Convoy? convoy;
  const _FakeMapCanvas({this.convoy});

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: CustomPaint(
        painter: _MapPainter(convoy: convoy),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  final Convoy? convoy;
  _MapPainter({this.convoy});

  @override
  void paint(Canvas canvas, Size size) {
    // Dark map base
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..color = const Color(0xFF1A1F2E));

    final gridPaint = Paint()
      ..color = const Color(0xFF242A38)
      ..strokeWidth = 1;

    // Grid lines (streets)
    for (double x = 0; x < size.width; x += 60) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 60) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Major roads
    final roadPaint = Paint()
      ..color = const Color(0xFF2E3547)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
        Offset(0, size.height * 0.45),
        Offset(size.width, size.height * 0.45),
        roadPaint);
    canvas.drawLine(
        Offset(size.width * 0.4, 0),
        Offset(size.width * 0.4, size.height),
        roadPaint);
    canvas.drawLine(
        Offset(size.width * 0.7, 0),
        Offset(size.width * 0.7, size.height),
        roadPaint);

    // Draw trail
    if (convoy != null && convoy!.trail.isNotEmpty) {
      _drawTrail(canvas, size, convoy!.trail);
      _drawCarMarkers(canvas, size, convoy!.members);
    }
  }

  void _drawTrail(Canvas canvas, Size size, List<TrailPoint> trail) {
    if (trail.length < 2) return;

    // Normalize trail coords to canvas
    final lats = trail.map((t) => t.lat).toList();
    final lngs = trail.map((t) => t.lng).toList();
    final minLat = lats.reduce(min);
    final maxLat = lats.reduce(max);
    final minLng = lngs.reduce(min);
    final maxLng = lngs.reduce(max);

    Offset toCanvas(double lat, double lng) {
      final latRange = (maxLat - minLat).abs();
      final lngRange = (maxLng - minLng).abs();
      final nx = latRange < 0.0001
          ? 0.5
          : (lat - minLat) / latRange;
      final ny = lngRange < 0.0001
          ? 0.5
          : (lng - minLng) / lngRange;
      return Offset(
        size.width * 0.1 + ny * size.width * 0.8,
        size.height * 0.2 + (1 - nx) * size.height * 0.5,
      );
    }

    // Shadow glow
    final glowPaint = Paint()
      ..color = AppColors.trailBlue.withValues(alpha: 0.2)
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final trailPaint = Paint()
      ..color = AppColors.trailBlue
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    final first = toCanvas(trail.first.lat, trail.first.lng);
    path.moveTo(first.dx, first.dy);
    for (final pt in trail.skip(1)) {
      final p = toCanvas(pt.lat, pt.lng);
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, trailPaint);

    // Distance markers
    final markerPaint = Paint()
      ..color = AppColors.trailBlue.withValues(alpha: 0.8)
      ..style = PaintingStyle.fill;
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    final step = trail.length ~/ 4;
    for (int i = step; i < trail.length - 1; i += step) {
      final pt = toCanvas(trail[i].lat, trail[i].lng);
      canvas.drawCircle(pt, 4, markerPaint);
      final dist =
          '+${((i / trail.length) * 1.5).toStringAsFixed(1)} km';
      textPainter.text = TextSpan(
        text: dist,
        style: const TextStyle(
            color: Colors.white70, fontSize: 9, fontFamily: 'Urbanist'),
      );
      textPainter.layout();
      textPainter.paint(canvas, pt.translate(6, -6));
    }
  }

  void _drawCarMarkers(
      Canvas canvas, Size size, List<ConvoyMember> members) {
    for (final m in members) {
      if (m.lat == null || m.lng == null) continue;

      // Simple fixed positions for demo
      final dx = size.width * (0.2 + m.position * 0.12);
      final dy = size.height * (0.35 + m.position * 0.04);

      final color = m.isLead
          ? AppColors.primary
          : m.isConnected
              ? Colors.white
              : AppColors.danger;

      // Glow
      canvas.drawCircle(
        Offset(dx, dy),
        18,
        Paint()..color = color.withValues(alpha: 0.15),
      );
      // Marker
      canvas.drawCircle(
        Offset(dx, dy),
        12,
        Paint()..color = color,
      );
      // Number
      final tp = TextPainter(
        text: TextSpan(
          text: '${m.position}',
          style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              fontFamily: 'Urbanist'),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas,
          Offset(dx - tp.width / 2, dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => true;
}

// ─── Map Control Button ───────────────────────────────────────────────────────
class _MapBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _MapBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Icon(icon, color: AppColors.textSecondary, size: 20),
      ),
    );
  }
}

// ─── Bottom Sheet ─────────────────────────────────────────────────────────────
class _ConvoyBottomSheet extends StatelessWidget {
  final Convoy convoy;
  const _ConvoyBottomSheet({required this.convoy});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Center(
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
          // Order header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('CONVOY ORDER',
                    style: AppTextStyles.labelSmall.copyWith(
                        letterSpacing: 1.2,
                        color: AppColors.textMuted)),
                Row(
                  children: [
                    const Icon(Icons.group_outlined,
                        size: 14, color: AppColors.accent),
                    const SizedBox(width: 4),
                    Text(
                      '${convoy.activeMemberCount} Riders Active',
                      style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.accent),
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
                                color: AppColors.primary),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Member strip
          SizedBox(
            height: 90,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: convoy.members.length,
              separatorBuilder: (_, __) => const SizedBox(width: 4),
              itemBuilder: (_, i) {
                final m = convoy.members[i];
                return _BottomMemberTile(member: m);
              },
            ),
          ),
          const SizedBox(height: 12),
          // PTT Button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _PttButton(),
          ),
        ],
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
                        colors: [AppColors.surfaceAlt, AppColors.surface]),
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
                  color: member.isLead
                      ? AppColors.primary
                      : AppColors.surfaceAlt,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.surface, width: 1.5),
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
        Text(
          member.name,
          style: AppTextStyles.labelSmall,
        ),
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
          gradient: _pressed
              ? AppColors.liveGradient
              : AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _pressed
              ? [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  )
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

// ─── Regroup Alert Banner ─────────────────────────────────────────────────────
// Shown at the top of the map when a convoy member is lagging behind.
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
    // Also show for any disconnected member
    final disconnected = widget.convoy.members
        .where((m) => !m.isConnected)
        .toList();

    if (lagging == null && disconnected.isEmpty) return const SizedBox.shrink();

    final isDisconnect = lagging == null && disconnected.isNotEmpty;
    final member = lagging ?? disconnected.first;
    final message = isDisconnect
        ? '${member.name} has disconnected!'
        : '${member.name} is falling behind — Regroup?';
    final color = isDisconnect ? AppColors.danger : AppColors.warning;

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 76),
          child: FadeTransition(
            opacity: _fade,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
      ),
    );
  }
}
