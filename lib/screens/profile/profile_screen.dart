import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  File? _avatarFile;

  static const _avatarPrefKey = 'profile_avatar_path';

  @override
  void initState() {
    super.initState();
    _loadSavedAvatar();
  }

  Future<void> _loadSavedAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_avatarPrefKey);
    if (path != null && File(path).existsSync() && mounted) {
      setState(() => _avatarFile = File(path));
    }
  }

  Future<void> _saveAvatar(String sourcePath) async {
    final dir = await getApplicationDocumentsDirectory();
    final dest = '${dir.path}/profile_avatar.jpg';
    await File(sourcePath).copy(dest);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_avatarPrefKey, dest);
    if (mounted) setState(() => _avatarFile = File(dest));
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (picked == null) return;
    await _saveAvatar(picked.path);
  }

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
                _AvatarSection(
                  name: provider.currentUserName,
                  avatarFile: _avatarFile,
                  onEditTap: _pickAvatar,
                ),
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
  final File? avatarFile;
  final VoidCallback onEditTap;
  const _AvatarSection({
    required this.name,
    required this.avatarFile,
    required this.onEditTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onEditTap,
          child: Stack(
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  gradient: avatarFile == null ? AppColors.primaryGradient : null,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.5), width: 3),
                ),
                child: avatarFile != null
                    ? ClipOval(
                        child: Image.file(
                          avatarFile!,
                          width: 90,
                          height: 90,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Center(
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

class _SettingsCard extends StatefulWidget {
  @override
  State<_SettingsCard> createState() => _SettingsCardState();
}

class _SettingsCardState extends State<_SettingsCard> {
  @override
  Widget build(BuildContext context) {
    return Consumer<ConvoyProvider>(
      builder: (context, provider, _) {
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
                  value: provider.notificationsEnabled,
                  onChanged: (v) => provider.setNotificationsEnabled(v),
                  activeThumbColor: AppColors.primary,
                ),
              ),
              const Divider(height: 1, indent: 52),
              _SettingsRow(
                icon: Icons.location_on_outlined,
                label: 'Location Sharing',
                trailing: Switch(
                  value: provider.locationSharingEnabled,
                  onChanged: (v) => provider.setLocationSharingEnabled(v),
                  activeThumbColor: AppColors.primary,
                ),
              ),
              const Divider(height: 1, indent: 52),
              _SettingsRow(
                icon: Icons.mic_outlined,
                label: 'Push-to-Talk',
                trailing: Switch(
                  value: provider.pttEnabled,
                  onChanged: (v) => provider.setPttEnabled(v),
                  activeThumbColor: AppColors.primary,
                ),
              ),
              const Divider(height: 1, indent: 52),
              _SettingsRow(
                icon: Icons.privacy_tip_outlined,
                label: 'Privacy & Safety',
                onTap: () => _showPrivacySheet(context),
              ),
              const Divider(height: 1, indent: 52),
              _SettingsRow(
                icon: Icons.help_outline,
                label: 'Help & Support',
                onTap: () => _showHelpSheet(context),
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
      },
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
              Row(
                children: [
                  const Text('Trip History', style: AppTextStyles.titleMedium),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        backgroundColor: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        title: const Text('Trip History',
                            style: AppTextStyles.titleMedium),
                        content: const Text(
                          'Trip summary shows your convoy size, total distance, and trip duration for that run.',
                          style: AppTextStyles.bodyMedium,
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Got it'),
                          ),
                        ],
                      ),
                    ),
                    child: const Icon(
                      Icons.help_outline,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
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
                  onTap: () => _showTripSummarySheet(
                    context,
                    trip,
                    _formatDuration(trip.duration),
                    _formatDate(trip.date),
                  ),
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
  final VoidCallback onTap;

  const _TripRow({
    required this.trip,
    required this.formatDuration,
    required this.formatDate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatDate(trip.date),
                  style: AppTextStyles.labelSmall,
                ),
                const SizedBox(height: 6),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textMuted,
                  size: 18,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void _showTripSummarySheet(
  BuildContext context,
  TripRecord trip,
  String durationLabel,
  String dateLabel,
) {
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
          Text(trip.convoyName, style: AppTextStyles.titleLarge),
          const SizedBox(height: 6),
          Text(dateLabel, style: AppTextStyles.bodyMedium),
          const SizedBox(height: 20),
          Row(
            children: [
              StatCard(
                icon: Icons.group_outlined,
                value: '${trip.memberCount}',
                label: 'Cars',
              ),
              StatCard(
                icon: Icons.route_outlined,
                value: '${trip.distanceKm.toStringAsFixed(1)} km',
                label: 'Distance',
              ),
              StatCard(
                icon: Icons.schedule_outlined,
                value: durationLabel,
                label: 'Duration',
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

// ─── Privacy & Safety Bottom Sheet ───────────────────────────────────────────
void _showPrivacySheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _PrivacySheet(),
  );
}

class _PrivacySheet extends StatefulWidget {
  const _PrivacySheet();

  @override
  State<_PrivacySheet> createState() => _PrivacySheetState();
}

class _PrivacySheetState extends State<_PrivacySheet> {
  bool _showInPublic = true;
  bool _shareLocation = true;
  bool _allowDirectJoin = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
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
          Row(
            children: [
              const Icon(Icons.privacy_tip_outlined,
                  color: AppColors.primary, size: 22),
              const SizedBox(width: 10),
              const Text('Privacy & Safety',
                  style: AppTextStyles.titleLarge),
            ],
          ),
          const SizedBox(height: 20),
          _PrivacyToggle(
            icon: Icons.public,
            title: 'Appear in public convoys',
            subtitle: 'Others can discover and request to join your convoy',
            value: _showInPublic,
            onChanged: (v) => setState(() => _showInPublic = v),
          ),
          const Divider(height: 24, color: AppColors.cardBorder),
          _PrivacyToggle(
            icon: Icons.location_on_outlined,
            title: 'Share live location',
            subtitle: 'Convoy members can see your position on the map',
            value: _shareLocation,
            onChanged: (v) => setState(() => _shareLocation = v),
          ),
          const Divider(height: 24, color: AppColors.cardBorder),
          _PrivacyToggle(
            icon: Icons.person_add_outlined,
            title: 'Allow direct join without approval',
            subtitle: 'Anyone with your code can join without confirmation',
            value: _allowDirectJoin,
            onChanged: (v) => setState(() => _allowDirectJoin = v),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(88, 48),
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Save Preferences',
                  style: TextStyle(
                      fontFamily: 'Urbanist', fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyToggle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _PrivacyToggle({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.bodyLarge),
              Text(subtitle, style: AppTextStyles.bodyMedium),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.primary,
        ),
      ],
    );
  }
}

// ─── Help & Support Bottom Sheet ─────────────────────────────────────────────
void _showHelpSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _HelpSheet(),
  );
}

class _HelpSheet extends StatelessWidget {
  const _HelpSheet();

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      builder: (_, controller) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
        child: ListView(
          controller: controller,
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
            Row(
              children: [
                const Icon(Icons.help_outline,
                    color: AppColors.primary, size: 22),
                const SizedBox(width: 10),
                const Text('Help & Support',
                    style: AppTextStyles.titleLarge),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Frequently Asked Questions',
                style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            ..._faqs.map((faq) => _FaqTile(
                  question: faq['q']!,
                  answer: faq['a']!,
                )),
            const SizedBox(height: 24),
            const Divider(color: AppColors.cardBorder),
            const SizedBox(height: 16),
            const Text('Contact Us', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            _HelpActionTile(
              icon: Icons.email_outlined,
              label: 'Email Support',
              subtitle: 'support@convoy-app.com',
              onTap: () {},
            ),
            const SizedBox(height: 8),
            _HelpActionTile(
              icon: Icons.bug_report_outlined,
              label: 'Report a Bug',
              subtitle: 'Help us improve the app',
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }
}

const _faqs = [
  {
    'q': 'How do I create a convoy?',
    'a':
        'Tap the Convoy tab, enter a name and optional destination, then tap "Create & Start Convoy". Share the invite code or QR with your group.',
  },
  {
    'q': 'How does my group join?',
    'a':
        'Share your invite code (shown on the Home screen after creating). Others enter it in the "Join Convoy" tab.',
  },
  {
    'q': 'Why is my location not updating?',
    'a':
        'Ensure location permission is set to "Allow all the time" in your device settings for Convoy.',
  },
  {
    'q': 'How do I end a convoy?',
    'a':
        'The lead driver can tap "End Trip" on the Home screen. Members can leave individually using "Leave Convoy".',
  },
  {
    'q': 'Does Convoy work without internet?',
    'a':
        'An internet connection is required for real-time location sharing and convoy coordination.',
  },
];

class _FaqTile extends StatefulWidget {
  final String question;
  final String answer;
  const _FaqTile({required this.question, required this.answer});

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            title: Text(widget.question, style: AppTextStyles.bodyLarge),
            trailing: Icon(
              _expanded ? Icons.expand_less : Icons.expand_more,
              color: AppColors.textMuted,
            ),
            onTap: () => setState(() => _expanded = !_expanded),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Text(widget.answer, style: AppTextStyles.bodyMedium),
            ),
        ],
      ),
    );
  }
}

class _HelpActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _HelpActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTextStyles.bodyLarge),
                  Text(subtitle, style: AppTextStyles.bodyMedium),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}
