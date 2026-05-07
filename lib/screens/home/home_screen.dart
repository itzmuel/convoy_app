import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme.dart';
import '../../core/models.dart';
import '../../core/convoy_provider.dart';
import '../../widgets/shared_widgets.dart';
import '../map/map_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<ConvoyProvider>();
    if (provider.recentInviteCode != null) {
      final code = provider.recentInviteCode!;
      provider.clearRecentInviteCode();
      // Show after the current frame is done building
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showInviteDialog(context, code);
      });
    }
  }

  void _showInviteDialog(BuildContext context, String code) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: AppColors.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Convoy Created!', style: AppTextStyles.titleLarge),
              const SizedBox(height: 12),
              const Text('Share this code or QR with your crew:',
                  style: AppTextStyles.bodyMedium),
              const SizedBox(height: 16),
              Container(
                width: 184,
                height: 184,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: QrImageView(
                  data: 'convoy:join:$code',
                  version: QrVersions.auto,
                  size: 160,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square, color: Colors.black),
                  dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Colors.black),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.primaryGlow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary),
                ),
                child: Text(
                  code,
                  style: const TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryLight,
                    letterSpacing: 4,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: code)),
                    child: const Text('Copy Code'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(88, 36),
                    ),
                    onPressed: () =>
                        Navigator.of(context, rootNavigator: true).pop(),
                    child: const Text("Let's Go!"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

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

                if (provider.hasSyncIssue)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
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
                                provider.syncIssueMessage ??
                                    'Connection interrupted. Reconnecting...',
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
                              itemCount: convoy.members.length + 1,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 4),
                              itemBuilder: (ctx, i) {
                                if (i == convoy.members.length) {
                                  return _InviteMemberTile(
                                    inviteCode: convoy.inviteCode,
                                  );
                                }
                                return MemberAvatar(
                                  member: convoy.members[i],
                                );
                              },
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

                // ─── Trip Controls ───────────────────────────────────────────
                if (convoy != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: convoy.leadDriverId == provider.currentUserId
                          ? ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.stop_circle_outlined,
                                  size: 18),
                              label: const Text('End Trip'),
                              onPressed: () => _confirmEndTrip(context, provider),
                            )
                          : TextButton.icon(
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

  void _confirmEndTrip(BuildContext context, ConvoyProvider provider) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('End Trip?', style: AppTextStyles.titleLarge),
        content: const Text(
          'This will end the convoy for everyone.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              provider.endTrip();
            },
            child: const Text('End Trip',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}

class _InviteMemberTile extends StatelessWidget {
  final String inviteCode;

  const _InviteMemberTile({required this.inviteCode});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showInviteOptionsSheet(context, inviteCode),
      child: SizedBox(
        width: 60,
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.add,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Invite',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.primary,
              ),
            ),
            Text(
              'People',
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 9,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _showInviteOptionsSheet(BuildContext context, String code) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const Text('Add People to Convoy', style: AppTextStyles.titleLarge),
          const SizedBox(height: 6),
          Text('Invite code: $code', style: AppTextStyles.bodyMedium),
          const SizedBox(height: 20),
          _InviteActionTile(
            icon: Icons.qr_code,
            title: 'Show QR Code',
            subtitle: 'Let nearby drivers scan and join',
            onTap: () {
              Navigator.pop(context);
              showModalBottomSheet(
                context: context,
                backgroundColor: AppColors.surface,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (_) => _InviteQrSheet(code: code),
              );
            },
          ),
          const SizedBox(height: 10),
          _InviteActionTile(
            icon: Icons.copy_outlined,
            title: 'Copy Invite Code',
            subtitle: 'Paste it in chat or any other app',
            onTap: () {
              Clipboard.setData(ClipboardData(text: code));
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Invite code copied!')),
              );
            },
          ),
          const SizedBox(height: 10),
          _InviteActionTile(
            icon: Icons.share_outlined,
            title: 'Share Invite',
            subtitle: 'Send the code through your share sheet',
            onTap: () {
              Share.share(
                'Join my convoy in Convoy with code: $code',
                subject: 'Convoy invite',
              );
              Navigator.pop(context);
            },
          ),
        ],
      ),
    ),
  );
}

class _InviteActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _InviteActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 0),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.primaryGlow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(title, style: AppTextStyles.labelLarge),
      subtitle: Text(subtitle, style: AppTextStyles.bodyMedium),
      trailing: const Icon(
        Icons.chevron_right,
        color: AppColors.textMuted,
        size: 20,
      ),
    );
  }
}

class _InviteQrSheet extends StatelessWidget {
  final String code;

  const _InviteQrSheet({required this.code});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: AppColors.cardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Text('Scan to Join Convoy', style: AppTextStyles.titleLarge),
          const SizedBox(height: 6),
          const Text(
            'Point your camera at this code',
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: 24),
          Container(
            width: 232,
            height: 232,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: QrImageView(
              data: 'convoy:join:$code',
              version: QrVersions.auto,
              size: 200,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: Colors.black,
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: Colors.black,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primaryGlow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary),
            ),
            child: Text(
              code,
              style: const TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryLight,
                letterSpacing: 4,
              ),
            ),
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
