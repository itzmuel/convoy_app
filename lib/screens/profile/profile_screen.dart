import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/auth_provider.dart' as app_auth;
import '../../core/theme.dart';
import '../../core/convoy_provider.dart';
import '../../widgets/shared_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _carCtrl;
  bool _editing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = context.read<ConvoyProvider>();
    _nameCtrl = TextEditingController(text: p.currentUserName);
    _carCtrl = TextEditingController(text: p.currentCarNickname);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _carCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ConvoyProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Profile', style: AppTextStyles.titleLarge),
            actions: [
              TextButton(
                onPressed: () {
                  if (_editing) {
                    provider.updateProfile(
                      name: _nameCtrl.text.trim().isEmpty
                          ? provider.currentUserName
                          : _nameCtrl.text.trim(),
                      carNickname: _carCtrl.text.trim().isEmpty
                          ? provider.currentCarNickname
                          : _carCtrl.text.trim(),
                    );
                  }
                  setState(() => _editing = !_editing);
                },
                child: Text(
                  _editing ? 'Save' : 'Edit',
                  style: const TextStyle(color: AppColors.primary),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // ─── Avatar ───────────────────────────────────────────────
                _AvatarSection(name: provider.currentUserName),
                const SizedBox(height: 28),

                // ─── Info Card ────────────────────────────────────────────
                _InfoCard(
                  nameCtrl: _nameCtrl,
                  carCtrl: _carCtrl,
                  editing: _editing,
                  provider: provider,
                ),
                const SizedBox(height: 20),

                // ─── Stats ────────────────────────────────────────────────
                _StatsCard(provider: provider),
                const SizedBox(height: 20),

                // ─── Trip History ─────────────────────────────────────────
                _TripHistoryCard(provider: provider),
                const SizedBox(height: 20),

                // ─── Settings ────────────────────────────────────────────
                _SettingsCard(),
                const SizedBox(height: 28),

                // ─── Version ─────────────────────────────────────────────
                const Text(
                  'Convoy v1.0.0 — Built for drivers',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AvatarSection extends StatelessWidget {
  final String name;
  const _AvatarSection({required this.name});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.5), width: 3),
              ),
              child: Center(
                child: Text(
                  name.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.background, width: 2),
                ),
                child: const Icon(Icons.edit,
                    color: Colors.white, size: 14),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(name, style: AppTextStyles.displayMedium),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primaryGlow,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'LEAD DRIVER',
            style: TextStyle(
              fontFamily: 'Urbanist',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryLight,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final TextEditingController nameCtrl;
  final TextEditingController carCtrl;
  final bool editing;
  final ConvoyProvider provider;

  const _InfoCard({
    required this.nameCtrl,
    required this.carCtrl,
    required this.editing,
    required this.provider,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Driver Info', style: AppTextStyles.titleMedium),
          const SizedBox(height: 16),
          _InfoRow(
            icon: Icons.person_outline,
            label: 'Name',
            value: provider.currentUserName,
            editing: editing,
            controller: nameCtrl,
          ),
          const SizedBox(height: 12),
          _InfoRow(
            icon: Icons.directions_car_outlined,
            label: 'Car',
            value: provider.currentCarNickname,
            editing: editing,
            controller: carCtrl,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool editing;
  final TextEditingController controller;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.editing,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: editing
              ? TextField(
                  controller: controller,
                  style: AppTextStyles.bodyLarge,
                  decoration: InputDecoration(
                    labelText: label,
                    labelStyle: AppTextStyles.labelSmall,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    isDense: true,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppTextStyles.labelSmall),
                    Text(value, style: AppTextStyles.bodyLarge),
                  ],
                ),
        ),
      ],
    );
  }
}

class _StatsCard extends StatelessWidget {
  final ConvoyProvider provider;
  const _StatsCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    final convoy = provider.activeConvoy;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Current Trip', style: AppTextStyles.titleMedium),
          const SizedBox(height: 16),
          Row(
            children: [
              StatCard(
                icon: Icons.directions_car_outlined,
                value: convoy != null
                    ? '${convoy.members.length}'
                    : '—',
                label: 'Cars',
              ),
              StatCard(
                icon: Icons.route_outlined,
                value: convoy?.distanceRemainingKm != null
                    ? '${convoy!.distanceRemainingKm!.toInt()} km'
                    : '—',
                label: 'Remaining',
              ),
              StatCard(
                icon: Icons.speed_outlined,
                value: convoy != null
                    ? '${convoy.averageSpeedKmh.toInt()}'
                    : '—',
                label: 'km/h avg',
                iconColor: AppColors.accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          _SettingsRow(
            icon: Icons.notifications_outlined,
            label: 'Notifications',
            trailing: Switch(
              value: true,
              onChanged: (_) {},
              activeThumbColor: AppColors.primary,
            ),
          ),
          const Divider(height: 1, indent: 52),
          _SettingsRow(
            icon: Icons.location_on_outlined,
            label: 'Location Sharing',
            trailing: Switch(
              value: true,
              onChanged: (_) {},
              activeThumbColor: AppColors.primary,
            ),
          ),
          const Divider(height: 1, indent: 52),
          _SettingsRow(
            icon: Icons.mic_outlined,
            label: 'Push-to-Talk',
            trailing: Switch(
              value: true,
              onChanged: (_) {},
              activeThumbColor: AppColors.primary,
            ),
          ),
          const Divider(height: 1, indent: 52),
          _SettingsRow(
            icon: Icons.privacy_tip_outlined,
            label: 'Privacy & Safety',
            onTap: () {},
          ),
          const Divider(height: 1, indent: 52),
          _SettingsRow(
            icon: Icons.help_outline,
            label: 'Help & Support',
            onTap: () {},
          ),
          const Divider(height: 1, indent: 52),
          _SettingsRow(
            icon: Icons.logout,
            label: 'Sign Out',
            iconColor: AppColors.danger,
            labelColor: AppColors.danger,
            onTap: () => context.read<app_auth.AuthProvider>().signOut(),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? labelColor;

  const _SettingsRow({
    required this.icon,
    required this.label,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: iconColor ?? AppColors.textSecondary, size: 20),
      title: Text(label,
          style: AppTextStyles.bodyLarge.copyWith(color: labelColor)),
      trailing: trailing ??
          const Icon(Icons.chevron_right,
              color: AppColors.textMuted, size: 20),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    );
  }
}

// ─── Trip History Card ────────────────────────────────────────────────────────
class _TripHistoryCard extends StatelessWidget {
  final ConvoyProvider provider;
  const _TripHistoryCard({required this.provider});

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return '$diff days ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final history = provider.tripHistory;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Trip History', style: AppTextStyles.titleMedium),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryGlow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${provider.totalConvoys} convoys  •  '
                  '${provider.totalDistanceKm.toStringAsFixed(0)} km',
                  style: const TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (history.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No trips yet. Start your first convoy!',
                style: AppTextStyles.bodyMedium,
              ),
            )
          else
            ...history.take(5).map((trip) => _TripRow(
                  trip: trip,
                  formatDuration: _formatDuration,
                  formatDate: _formatDate,
                )),
        ],
      ),
    );
  }
}

class _TripRow extends StatelessWidget {
  final TripRecord trip;
  final String Function(Duration) formatDuration;
  final String Function(DateTime) formatDate;

  const _TripRow({
    required this.trip,
    required this.formatDuration,
    required this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primaryGlow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.directions_car,
                color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(trip.convoyName,
                    style: AppTextStyles.labelLarge,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(
                  '${trip.memberCount} cars  •  '
                  '${trip.distanceKm.toStringAsFixed(1)} km  •  '
                  '${formatDuration(trip.duration)}',
                  style: AppTextStyles.bodyMedium.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            formatDate(trip.date),
            style: AppTextStyles.labelSmall,
          ),
        ],
      ),
    );
  }
}
