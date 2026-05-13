import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/theme.dart';
import '../../core/models.dart';
import '../../core/convoy_provider.dart';
import '../../widgets/shared_widgets.dart';

class ConvoyScreen extends StatelessWidget {
  const ConvoyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ConvoyProvider>(
      builder: (context, provider, _) {
        if (!provider.inConvoy) {
          return const _NoConvoyView();
        }
        return _ActiveConvoyView(provider: provider);
      },
    );
  }
}

// ─── No Convoy ────────────────────────────────────────────────────────────────
class _NoConvoyView extends StatelessWidget {
  const _NoConvoyView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF101420), AppColors.background],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      if (Navigator.of(context).canPop())
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new,
                              color: AppColors.textSecondary, size: 18),
                          onPressed: () => Navigator.of(context).pop(),
                        )
                      else
                        const SizedBox(width: 48),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Start a Convoy',
                                style: AppTextStyles.displayMedium),
                            SizedBox(height: 4),
                            Text('Lead your group or join an existing convoy',
                                style: AppTextStyles.bodyMedium),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.help_outline,
                            color: AppColors.textMuted),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const _CreateJoinToggle(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Create / Join Toggle ─────────────────────────────────────────────────────
class _CreateJoinToggle extends StatefulWidget {
  const _CreateJoinToggle();

  @override
  State<_CreateJoinToggle> createState() => _CreateJoinToggleState();
}

class _CreateJoinToggleState extends State<_CreateJoinToggle> {
  bool _isCreate = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tab buttons
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isCreate = true),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      gradient: _isCreate ? AppColors.primaryGradient : null,
                      color: _isCreate ? null : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add,
                          color: _isCreate ? Colors.white : AppColors.textSecondary,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Create Convoy',
                          style: AppTextStyles.labelLarge.copyWith(
                            color: _isCreate
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isCreate = false),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: !_isCreate ? AppColors.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: !_isCreate ? AppColors.primary : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.login,
                          color: !_isCreate
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Join Convoy',
                          style: AppTextStyles.labelLarge.copyWith(
                            color: !_isCreate
                                ? AppColors.textPrimary
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Form
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _isCreate
              ? const _CreateConvoyForm(key: ValueKey('create'))
              : const _JoinConvoyForm(key: ValueKey('join')),
        ),
      ],
    );
  }
}

// ─── Create Form ──────────────────────────────────────────────────────────────
class _CreateConvoyForm extends StatefulWidget {
  const _CreateConvoyForm({super.key});

  @override
  State<_CreateConvoyForm> createState() => _CreateConvoyFormState();
}

class _CreateConvoyFormState extends State<_CreateConvoyForm> {
  final _nameCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  bool _isPublic = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ConvoyProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Convoy Name
        const _FieldLabel(label: 'Convoy Name'),
        const SizedBox(height: 8),
        TextField(
          controller: _nameCtrl,
          style: AppTextStyles.bodyLarge,
          decoration: const InputDecoration(
            hintText: 'e.g. Toronto Night Cruise',
            prefixIcon: Icon(Icons.flag_outlined,
                color: AppColors.textMuted, size: 18),
          ),
        ),
        const SizedBox(height: 16),
        // Car Nickname
        const _FieldLabel(label: 'Your Car Nickname'),
        const SizedBox(height: 8),
        TextField(
          style: AppTextStyles.bodyLarge,
          decoration: InputDecoration(
            hintText: 'e.g. ${provider.currentUserName} — BMW M340i',
            prefixIcon: const Icon(Icons.directions_car_outlined,
                color: AppColors.textMuted, size: 18),
          ),
        ),
        const SizedBox(height: 16),
        // Destination
        const _FieldLabel(label: 'Set Destination'),
        const SizedBox(height: 8),
        TextField(
          controller: _destCtrl,
          style: AppTextStyles.bodyLarge,
          decoration: const InputDecoration(
            hintText: 'Search destination...',
            prefixIcon: Icon(Icons.location_on_outlined,
                color: AppColors.textMuted, size: 18),
          ),
        ),
        const SizedBox(height: 16),
        // Convoy Type
        const _FieldLabel(label: 'Convoy Type'),
        const SizedBox(height: 8),
        Row(
          children: [
            _TypeChip(
              label: 'Private',
              icon: Icons.lock_outline,
              selected: !_isPublic,
              onTap: () => setState(() => _isPublic = false),
            ),
            const SizedBox(width: 10),
            _TypeChip(
              label: 'Public',
              icon: Icons.public,
              selected: _isPublic,
              onTap: () => setState(() => _isPublic = true),
            ),
          ],
        ),
        const SizedBox(height: 28),
        // Create Button
        GradientButton(
          label: 'Create & Start Convoy  →',
          icon: Icons.directions_car,
          onTap: () async {
            if (_nameCtrl.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Enter a convoy name')),
              );
              return;
            }
            await provider.createConvoy(
              name: _nameCtrl.text.trim(),
              destination: _destCtrl.text.trim().isEmpty
                  ? null
                  : _destCtrl.text.trim(),
              isPublic: _isPublic,
            );
            // HomeScreen will show automatically since inConvoy is now true.
            // The invite code dialog is shown from HomeScreen via recentInviteCode.
          },
        ),
      ],
    );
  }
}

// ─── Join Form ────────────────────────────────────────────────────────────────
class _JoinConvoyForm extends StatefulWidget {
  const _JoinConvoyForm({super.key});

  @override
  State<_JoinConvoyForm> createState() => _JoinConvoyFormState();
}

class _JoinConvoyFormState extends State<_JoinConvoyForm> {
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ConvoyProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FieldLabel(label: 'Enter Invite Code'),
        const SizedBox(height: 8),
        TextField(
          controller: _codeCtrl,
          style: AppTextStyles.bodyLarge.copyWith(
            letterSpacing: 2,
            fontWeight: FontWeight.w600,
          ),
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            hintText: 'e.g. TNC-2847',
            prefixIcon: Icon(Icons.tag,
                color: AppColors.textMuted, size: 18),
          ),
        ),
        const SizedBox(height: 20),
        // Or scan QR
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
            gradient: const LinearGradient(
              colors: [Color(0xFF1A2035), Color(0xFF161A22)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              const Icon(Icons.qr_code_scanner,
                  color: AppColors.primary, size: 40),
              const SizedBox(height: 10),
              const Text('Scan QR Code',
                  style: AppTextStyles.titleMedium),
              const SizedBox(height: 4),
              const Text(
                'Point your camera at the host\'s QR code',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                label: const Text('Open Scanner'),
                onPressed: () {},
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        GradientButton(
          label: 'Join Convoy',
          icon: Icons.login,
          onTap: () async {
            final ok = await provider.joinConvoy(_codeCtrl.text);
            if (!ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Invalid or expired convoy code')),
              );
            }
          },
        ),
      ],
    );
  }
}

// ─── Active Convoy View ───────────────────────────────────────────────────────
class _ActiveConvoyView extends StatelessWidget {
  final ConvoyProvider provider;
  const _ActiveConvoyView({required this.provider});

  @override
  Widget build(BuildContext context) {
    final convoy = provider.activeConvoy!;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(convoy.name,
                              style: AppTextStyles.displayMedium),
                          if (convoy.destination != null)
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined,
                                    size: 12,
                                    color: AppColors.textSecondary),
                                const SizedBox(width: 4),
                                Text(convoy.destination!,
                                    style: AppTextStyles.bodyMedium),
                              ],
                            ),
                        ],
                      ),
                    ),
                    if (convoy.isLive) const LiveBadge(),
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
                            provider.syncIssueDisplayMessage,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontSize: 12,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: provider.retrySync,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.warning,
                            minimumSize: const Size(0, 28),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            // Invite code card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _InviteCodeCard(code: convoy.inviteCode),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
            // Convoy order list
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SectionHeader(
                  title: 'Convoy Order',
                  trailing: '${convoy.members.length} cars',
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _ReorderableConvoyList(
                  members: convoy.members,
                  onReorder: (oldIndex, newIndex) =>
                      provider.reorderMembers(oldIndex, newIndex),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

// ─── Invite Code Card ─────────────────────────────────────────────────────────
class _InviteCodeCard extends StatelessWidget {
  final String code;
  const _InviteCodeCard({required this.code});

  void _showQrSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _QrSheet(code: code),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primaryGlow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              code,
              style: const TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryLight,
                letterSpacing: 3,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Invite Code', style: AppTextStyles.labelLarge),
                Text('Share to let others join',
                    style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.qr_code,
                color: AppColors.primary, size: 20),
            onPressed: () => _showQrSheet(context),
            tooltip: 'Show QR',
          ),
          IconButton(
            icon: const Icon(Icons.copy_outlined,
                color: AppColors.primary, size: 20),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Code copied!')),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─── QR Code Bottom Sheet ─────────────────────────────────────────────────────
class _QrSheet extends StatelessWidget {
  final String code;
  const _QrSheet({required this.code});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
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
          SizedBox(
            width: 232,
            height: 232,
            child: Container(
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
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.copy_outlined, size: 16),
              label: const Text('Copy Code'),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invite code copied!')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Reorderable Convoy Order List ───────────────────────────────────────────
class _ReorderableConvoyList extends StatelessWidget {
  final List<ConvoyMember> members;
  final void Function(int oldIndex, int newIndex) onReorder;

  const _ReorderableConvoyList({
    required this.members,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: members.length,
      onReorder: onReorder,
      proxyDecorator: (child, index, animation) => Material(
        color: Colors.transparent,
        child: child,
      ),
      itemBuilder: (_, i) {
        final m = members[i];
        return Padding(
          key: ValueKey(m.id),
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(child: ConvoyOrderRow(member: m)),
              const SizedBox(width: 8),
              ReorderableDragStartListener(
                index: i,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: const Icon(Icons.drag_handle,
                      color: AppColors.textMuted, size: 18),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────
class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(label,
        style: AppTextStyles.labelLarge.copyWith(
            color: AppColors.textSecondary, fontSize: 12));
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.primaryGradient : null,
          color: selected ? null : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.cardBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 14,
                color: selected
                    ? Colors.white
                    : AppColors.textMuted),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


