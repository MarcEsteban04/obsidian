import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/reveal.dart';
import '../../auth/application/auth_controller.dart';
import '../../face_unlock/presentation/face_unlock_actions.dart';
import '../../files/application/files_controller.dart';
import '../../links/application/links_controller.dart';
import '../../assistant/presentation/widgets/ask_obsidia_card.dart';
import '../../memories/application/memories_controller.dart';
import '../../notes/application/notes_controller.dart';
import '../../passwords/application/passwords_controller.dart';
import '../../wallet/application/wallet_controller.dart';
import '../../wallet/domain/wallet_card.dart';
import '../../wallet/presentation/widgets/expiry_banner.dart';
import 'widgets/protection_card.dart';
import 'widgets/search_pill.dart';
import 'widgets/space_card.dart';
import 'widgets/vault_status_card.dart';

/// Vault dashboard: status, spaces, and live protections.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..forward();

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  static String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  static String _count(int n, String noun) => '$n $noun${n == 1 ? '' : 's'}';

  /// "3 cards · 1 expiring soon", or an invitation to start.
  static String _walletCaption(List<WalletCard> cards) {
    if (cards.isEmpty) return 'IDs, licences and cards';
    final now = DateTime.now();
    final expired = cards.where((c) => c.expiryAt(now) == CardExpiry.expired);
    final soon = cards.where((c) => c.expiryAt(now) == CardExpiry.soon);
    return [
      _count(cards.length, 'card'),
      if (expired.isNotEmpty) '${expired.length} expired',
      if (soon.isNotEmpty) '${soon.length} expiring soon',
    ].join(' · ');
  }

  Widget _reveal(double start, Widget child) => Reveal(
    animation: _entrance,
    start: start,
    end: (start + 0.45).clamp(0, 1),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final auth = ref.watch(authControllerProvider);
    // PIN, auto-lock and offline storage are always on; Face unlock is opt-in.
    final activeProtections = 3 + (auth.faceUnlockEnabled ? 1 : 0);
    final linkCount = ref.watch(linksControllerProvider).value?.length ?? 0;
    final passwordCount =
        ref.watch(passwordsControllerProvider).value?.length ?? 0;
    final memoryCount =
        ref.watch(memoriesControllerProvider).value?.length ?? 0;
    final noteCount = ref.watch(notesControllerProvider).value?.length ?? 0;
    final cards = ref.watch(walletControllerProvider).value ?? const [];
    final fileCount = ref.watch(filesControllerProvider).value?.length ?? 0;
    final totalItems =
        linkCount +
        passwordCount +
        memoryCount +
        noteCount +
        cards.length +
        fileCount;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.navClearance,
          ),
          children: [
            _reveal(
              0,
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(),
                          style: text.labelLarge?.copyWith(
                            color: AppColors.textSecondary,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Your vault',
                          style: text.headlineMedium?.copyWith(fontSize: 32),
                        ),
                      ],
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.settings_outlined,
                    tooltip: 'Settings',
                    onPressed: () => context.push(AppRoutes.settings),
                  ),
                  const SizedBox(width: AppSpacing.sm + 2),
                  CircleIconButton(
                    icon: Icons.lock_outline_rounded,
                    tooltip: 'Lock vault',
                    onPressed: ref.read(authControllerProvider.notifier).lock,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _reveal(
              0.05,
              SearchPill(onTap: () => context.push(AppRoutes.search)),
            ),
            const SizedBox(height: AppSpacing.md),
            _reveal(
              0.1,
              VaultStatusCard(
                activeProtections: activeProtections,
                totalProtections: 4,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _reveal(0.16, const AskObsidiaCard()),
            _reveal(0.18, const ExpiryBanner()),
            const SizedBox(height: AppSpacing.xxl),
            _reveal(
              0.22,
              _SectionTitle(
                'Your spaces',
                trailing: _count(totalItems, 'item'),
              ),
            ),
            const SizedBox(height: 14),
            _reveal(
              0.28,
              Row(
                children: [
                  Expanded(
                    child: SpaceCard(
                      icon: Icons.link_rounded,
                      title: 'Links',
                      caption: linkCount == 0
                          ? 'Nothing saved yet'
                          : '${_count(linkCount, 'link')} saved',
                      onTap: () => context.go(AppRoutes.links),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: SpaceCard(
                      icon: Icons.photo_library_rounded,
                      title: 'Photos',
                      caption: memoryCount == 0
                          ? 'Nothing saved yet'
                          : '${_count(memoryCount, 'photo')} saved',
                      onTap: () => context.go(AppRoutes.memories),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _reveal(
              0.34,
              Row(
                children: [
                  Expanded(
                    child: SpaceCard(
                      icon: Icons.key_rounded,
                      title: 'Passwords',
                      caption: passwordCount == 0
                          ? 'Nothing saved yet'
                          : '${_count(passwordCount, 'login')} saved',
                      onTap: () => context.go(AppRoutes.passwords),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: SpaceCard(
                      icon: Icons.sticky_note_2_rounded,
                      title: 'Notes',
                      caption: noteCount == 0
                          ? 'Nothing saved yet'
                          : '${_count(noteCount, 'note')} saved',
                      onTap: () => context.push(AppRoutes.notes),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _reveal(
              0.38,
              Row(
                children: [
                  Expanded(
                    child: SpaceCard(
                      icon: Icons.wallet_rounded,
                      title: 'Wallet',
                      caption: _walletCaption(cards),
                      onTap: () => context.push(AppRoutes.wallet),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: SpaceCard(
                      icon: Icons.folder_copy_rounded,
                      title: 'Files',
                      caption: fileCount == 0
                          ? 'PDFs, sheets, docs'
                          : '${_count(fileCount, 'file')} saved',
                      onTap: () => context.push(AppRoutes.files),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            _reveal(0.42, const _SectionTitle('Protection')),
            const SizedBox(height: 14),
            _reveal(
              0.48,
              ProtectionCard(
                faceUnlockEnabled: auth.faceUnlockEnabled,
                onFaceUnlockChanged: (on) =>
                    FaceUnlockActions.setEnabled(context, ref, on),
                autoLockAfter: auth.autoLockAfter,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Text(
          title,
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const Spacer(),
        if (trailing != null)
          Text(
            trailing!,
            style: text.labelLarge?.copyWith(color: AppColors.textMuted),
          ),
      ],
    );
  }
}
