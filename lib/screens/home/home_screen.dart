import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/models.dart';
import '../../core/convoy_provider.dart';
import '../../widgets/shared_widgets.dart';
import '../map/map_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ConvoyProvider>(
      builder: (context, provider, _) {
        final convoy = provider.activeConvoy;
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                // ─── App Bar ────────────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Row(
                      children: [
                        // Logo
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.directions_car,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('CONVOY',
                                style: TextStyle(
                                  fontFamily: 'Urbanist',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                  letterSpacing: 2,
                                )),
                            Text('REAL-TIME SYNC',
                                style: TextStyle(
                                  fontFamily: 'Urbanist',
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                  letterSpacing: 1.5,
                                )),
                          ],
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.notifications_outlined,
                              color: AppColors.textSecondary),
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 20)),

                // ─── Active Convoy Card ──────────────────────────────────────
                if (convoy != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _ActiveConvoyCard(convoy: convoy),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 20)),

                // ─── Members ────────────────────────────────────────────────
                if (convoy != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SectionHeader(
                            title: 'Convoy Members',
                            trailing:
                                '${convoy.activeMemberCount} active',
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 100,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: convoy.members.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 4),
                              itemBuilder: (ctx, i) => MemberAvatar(
                                member: convoy.members[i],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 20)),

                // ─── Quick Actions ───────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(title: 'Quick Actions'),
                        const SizedBox(height: 12),
                        _QuickActionsGrid(provider: provider),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 20)),

                // ─── Open Map Button ────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: GradientButton(
                      label: 'Open Map View',
                      icon: Icons.map_outlined,
                      onTap: () {
                        // Switch to map tab via parent — use a simple nav push
                        Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const _FullMapPushPage()),
                        );
                      },
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 12)),

                // ─── Leave Convoy ────────────────────────────────────────────
                if (convoy != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextButton.icon(
                        icon: const Icon(Icons.logout,
                            color: AppColors.danger, size: 16),
                        label: const Text(
                          'Leave Convoy',
                          style: TextStyle(color: AppColors.danger),
                        ),
                        onPressed: () => _confirmLeave(context, provider),
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmLeave(BuildContext context, ConvoyProvider provider) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Leave Convoy?',
            style: AppTextStyles.titleLarge),
        content: const Text(
            'You will be removed from the active convoy.',
            style: AppTextStyles.bodyMedium),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              provider.leaveConvoy();
            },
            child: const Text('Leave',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}

// ─── Active Convoy Card ───────────────────────────────────────────────────────
class _ActiveConvoyCard extends StatelessWidget {
  final Convoy convoy;

  const _ActiveConvoyCard({required this.convoy});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryGlow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'ACTIVE CONVOY',
                  style: TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryLight,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const Spacer(),
              if (convoy.isLive) const LiveBadge(),
            ],
          ),
          const SizedBox(height: 14),
          Text(convoy.name, style: AppTextStyles.displayMedium),
          const SizedBox(height: 16),
          Container(
            height: 1,
            color: AppColors.cardBorder,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              StatCard(
                icon: Icons.directions_car_outlined,
                value: '${convoy.members.length}',
                label: 'Cars',
                iconColor: AppColors.primary,
              ),
              _vDivider(),
              StatCard(
                icon: Icons.speed_outlined,
                value: '${convoy.averageSpeedKmh.toInt()}',
                label: 'km/h Avg',
                iconColor: AppColors.accent,
              ),
              _vDivider(),
              StatCard(
                icon: Icons.route_outlined,
                value: convoy.distanceRemainingKm != null
                    ? '${convoy.distanceRemainingKm!.toInt()}'
                    : '—',
                label: 'km Left',
                iconColor: AppColors.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _vDivider() => Container(
        width: 1,
        height: 48,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        color: AppColors.cardBorder,
      );
}

// ─── Quick Actions Grid ───────────────────────────────────────────────────────
class _QuickActionsGrid extends StatelessWidget {
  final ConvoyProvider provider;

  static const _actions = [
    QuickAction(
        label: 'Fuel Stop',
        icon: Icons.local_gas_station_outlined,
        color: AppColors.warning),
    QuickAction(
        label: 'Pull Over',
        icon: Icons.pause_circle_outline,
        color: AppColors.danger),
    QuickAction(
        label: 'Slow Down',
        icon: Icons.arrow_downward,
        color: AppColors.accent),
    QuickAction(
        label: 'Road Hazard',
        icon: Icons.warning_amber_outlined,
        color: AppColors.warning),
  ];

  const _QuickActionsGrid({required this.provider});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 2.8,
      children: _actions
          .map((a) => QuickActionButton(
                action: a,
                onTap: () {
                  provider.sendQuickAction('${_iconEmoji(a.label)} ${a.label}');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Sent: ${a.label}',
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.textPrimary)),
                      backgroundColor: AppColors.surface,
                      duration: const Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                },
              ))
          .toList(),
    );
  }

  String _iconEmoji(String label) {
    switch (label) {
      case 'Fuel Stop': return '⛽';
      case 'Pull Over': return '🚨';
      case 'Slow Down': return '🐢';
      case 'Road Hazard': return '⚠️';
      default: return '📣';
    }
  }
}

// Push map as full page from home
class _FullMapPushPage extends StatelessWidget {
  const _FullMapPushPage();
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: MapScreenBody(),
    );
  }
}
