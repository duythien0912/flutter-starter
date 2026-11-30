import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/core/config/environment_config.dart';
import 'package:app_starter/core/constants/app_constants.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/core/router/app_routes.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_state.dart';
import 'package:app_starter/features/notification/domain/constants/notification_constants.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_cubit.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_state.dart';
import 'package:app_starter/features/profile/domain/entities/legal_document.dart';
import 'package:app_starter/features/profile/presentation/cubit/legal_documents_cubit.dart';
import 'package:app_starter/features/profile/presentation/cubit/legal_documents_state.dart';
import 'package:app_starter/features/profile/presentation/widgets/logout_dialog.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/domain/entities/user.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/widgets/w_cached_image.dart';
import 'package:app_starter/shared/widgets/w_shimmer.dart';
import 'package:app_starter/shared/widgets/w_webview.dart';

abstract final class ProfileKeys {
  static const notifications = 'profile-notifications';
  static const settings = 'profile-settings';
  static const logout = 'profile-logout';
  static const legalPrefix = 'profile-legal-';
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LegalDocumentsCubit>(),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView();

  Future<void> _refresh(BuildContext context) async {
    final legal = context.read<LegalDocumentsCubit>();
    await Future.wait([
      context.read<AuthCubit>().refreshCurrentUser(),
      legal.loadDocuments(),
    ]);
  }

  Future<void> _logout(BuildContext context) async {
    final authCubit = context.read<AuthCubit>();
    if (await showLogoutDialog(context)) await authCubit.logout();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final padding = MediaQuery.paddingOf(context);

    return ColoredBox(
      color: WColors.orange10,
      child: RefreshIndicator(
        onRefresh: () => _refresh(context),
        color: WColors.primary,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                16.fw,
                padding.top + 16.fw,
                16.fw,
                padding.bottom + 120.fw,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Text(
                    l10n.profileTitle,
                    style: WTextStyle.headingLarge.figma,
                  ),
                  SizedBox(height: 16.fw),
                  BlocBuilder<AuthCubit, AuthState>(
                    builder: (context, state) => _IdentityCard(
                      user: state is AuthAuthenticated ? state.user : null,
                    ),
                  ),
                  SizedBox(height: 16.fw),
                  _MenuCard(
                    children: [
                      _NotificationsRow(
                        onTap: () => context.push(AppRoutes.notifications),
                      ),
                      _MenuRow(
                        identifier: ProfileKeys.settings,
                        icon: Icons.settings_outlined,
                        label: l10n.profileSettings,
                        onTap: () => context.push(AppRoutes.settings),
                      ),
                    ],
                  ),
                  const _LegalSection(),
                  SizedBox(height: 16.fw),
                  _MenuCard(
                    children: [
                      _MenuRow(
                        identifier: ProfileKeys.logout,
                        icon: Icons.logout_rounded,
                        label: l10n.profileLogout,
                        color: WColors.red600,
                        showChevron: false,
                        onTap: () => _logout(context),
                      ),
                    ],
                  ),
                  SizedBox(height: 24.fw),
                  Center(
                    child: Text(
                      l10n.profileVersion(AppConstants.fullVersion ?? ''),
                      style: WTextStyle.caption.figma
                          .copyWith(color: WColors.neutral50),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.user});

  final User? user;

  @override
  Widget build(BuildContext context) {
    final user = this.user;
    final name = [user?.firstname, user?.lastname]
        .whereType<String>()
        .where((part) => part.isNotEmpty)
        .join(' ');
    final phone = user?.localPhone;
    final size = 56.fw;
    final avatarUrl = user?.avatarUrl;

    return Container(
      padding: EdgeInsets.all(16.fw),
      decoration: BoxDecoration(
        color: WColors.white,
        borderRadius: BorderRadius.circular(24.fr),
      ),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox.square(
              dimension: size,
              child: avatarUrl != null && avatarUrl.isNotEmpty
                  ? WImage(
                      imageUrl: avatarUrl,
                      width: size,
                      height: size,
                      isCircle: true,
                      errorWidget: _avatarFallback(size),
                    )
                  : _avatarFallback(size),
            ),
          ),
          SizedBox(width: 12.fw),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (name.isNotEmpty)
                  Text(
                    name,
                    style: WTextStyle.titleLg.semiBold.figma,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (phone != null && phone.isNotEmpty)
                  Text(
                    phone,
                    style: WTextStyle.bodyMedium.figma
                        .copyWith(color: WColors.neutral50),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _avatarFallback(double size) => ColoredBox(
        color: WColors.orange20,
        child: Icon(Icons.person_outline_rounded,
            size: size / 2, color: WColors.primary),
      );
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: WColors.white,
        borderRadius: BorderRadius.circular(24.fr),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.identifier,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.trailing,
    this.showChevron = true,
  });

  final String identifier;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final Widget? trailing;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? WColors.textPrimary;
    return Semantics(
      identifier: identifier,
      button: true,
      container: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.fw, vertical: 14.fw),
          child: Row(
            children: [
              Icon(icon, size: 24.fw, color: foreground),
              SizedBox(width: 12.fw),
              Expanded(
                child: Text(
                  label,
                  style: WTextStyle.bodyLarge.figma.copyWith(color: foreground),
                ),
              ),
              if (trailing != null) trailing!,
              if (showChevron)
                Icon(Icons.chevron_right_rounded,
                    size: 24.fw, color: WColors.neutral50),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationsRow extends StatelessWidget {
  const _NotificationsRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<NotificationCubit, NotificationState>(
      builder: (context, state) {
        final count = state.unreadCount;
        return _MenuRow(
          identifier: ProfileKeys.notifications,
          icon: Icons.notifications_none_rounded,
          label: l10n.notificationsTitle,
          onTap: onTap,
          trailing: count <= 0
              ? null
              : Padding(
                  padding: EdgeInsets.only(right: 4.fw),
                  child: _CountBadge(count: count),
                ),
        );
      },
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final text = count > NotificationConstants.maxBadgeCount
        ? '${NotificationConstants.maxBadgeCount}+'
        : '$count';
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.fw, vertical: 2.fw),
      decoration: BoxDecoration(
        color: WColors.primary,
        borderRadius: BorderRadius.circular(12.fr),
      ),
      child: Text(text, style: WTextStyle.bodySmallWhite.bold.figma),
    );
  }
}

/// Legal documents block; it hides itself when its own API fails or is empty.
class _LegalSection extends StatelessWidget {
  const _LegalSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LegalDocumentsCubit, LegalDocumentsState>(
      builder: (context, state) {
        if (state is LegalDocumentsLoading || state is LegalDocumentsInitial) {
          return Padding(
            padding: EdgeInsets.only(top: 16.fw),
            child: WShimmer(
              height: 56.fw,
              borderRadius: BorderRadius.circular(24.fr),
            ),
          );
        }
        if (state is! LegalDocumentsLoaded || state.documents.isEmpty) {
          return const SizedBox.shrink();
        }
        final baseUrl = EnvironmentManager.config.landingPageUrl;
        return Padding(
          padding: EdgeInsets.only(top: 16.fw),
          child: _MenuCard(
            children: [
              for (final LegalDocument doc in state.documents)
                _MenuRow(
                  identifier: '${ProfileKeys.legalPrefix}${doc.slug}',
                  icon: Icons.description_outlined,
                  label: doc.name,
                  onTap: () => context.pushWebview(
                    url: doc.urlFor(baseUrl),
                    title: doc.name,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
