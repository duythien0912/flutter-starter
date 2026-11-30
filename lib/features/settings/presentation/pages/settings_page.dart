import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:app_starter/core/constants/app_constants.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/core/services/language_service.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:app_starter/features/settings/presentation/cubit/settings_state.dart';
import 'package:app_starter/features/settings/presentation/widgets/delete_account_sheet.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/utils/toast_utils.dart';
import 'package:app_starter/shared/widgets/w_appbar.dart';

abstract final class SettingsKeys {
  static const languageVi = 'settings-language-vi';
  static const languageEn = 'settings-language-en';
  static const notificationsSwitch = 'settings-notifications-switch';
  static const deleteAccount = 'settings-delete-account';
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<SettingsCubit>()..checkNotificationStatus(),
      child: const _SettingsView(),
    );
  }
}

class _SettingsView extends StatefulWidget {
  const _SettingsView();

  @override
  State<_SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<_SettingsView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The user may have changed the permission in the system settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<SettingsCubit>().checkNotificationStatus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final padding = MediaQuery.paddingOf(context);
    final languageService = getIt<LanguageService>();

    return BlocListener<SettingsCubit, SettingsState>(
      listenWhen: (_, current) => current is SettingsToggleError,
      listener: (context, _) =>
          ToastUtils.showError(l10n.settingsNotificationsError),
      child: Scaffold(
        backgroundColor: WColors.orange10,
        appBar: WAppBar(title: l10n.settingsTitle),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16.fw,
            16.fw,
            16.fw,
            padding.bottom + 24.fw,
          ),
          children: [
            _SectionTitle(l10n.profileLanguage),
            ListenableBuilder(
              listenable: languageService,
              builder: (context, _) => SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'vi',
                    label: Semantics(
                      identifier: SettingsKeys.languageVi,
                      child: Text(l10n.profileLanguageVietnamese),
                    ),
                  ),
                  ButtonSegment(
                    value: 'en',
                    label: Semantics(
                      identifier: SettingsKeys.languageEn,
                      child: Text(l10n.profileLanguageEnglish),
                    ),
                  ),
                ],
                selected: {languageService.locale.languageCode},
                onSelectionChanged: (selection) =>
                    languageService.setLocale(Locale(selection.first)),
              ),
            ),
            SizedBox(height: 24.fw),
            _SectionTitle(l10n.settingsNotifications),
            BlocBuilder<SettingsCubit, SettingsState>(
              builder: (context, state) {
                final loaded = state is SettingsLoaded ? state : null;
                return Container(
                  decoration: BoxDecoration(
                    color: WColors.white,
                    borderRadius: BorderRadius.circular(24.fr),
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 16.fw),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.settingsNotificationsToggle,
                          style: WTextStyle.bodyLarge.figma,
                        ),
                      ),
                      Semantics(
                        identifier: SettingsKeys.notificationsSwitch,
                        child: Switch(
                          value: loaded?.notificationsEnabled ?? false,
                          onChanged: loaded == null || loaded.isProcessing
                              ? null
                              : context
                                  .read<SettingsCubit>()
                                  .toggleNotification,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            SizedBox(height: 24.fw),
            Container(
              decoration: BoxDecoration(
                color: WColors.white,
                borderRadius: BorderRadius.circular(24.fr),
              ),
              clipBehavior: Clip.antiAlias,
              child: Semantics(
                identifier: SettingsKeys.deleteAccount,
                button: true,
                container: true,
                child: InkWell(
                  onTap: () => showDeleteAccountSheet(
                    context,
                    authCubit: context.read<AuthCubit>(),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.fw,
                      vertical: 14.fw,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded,
                            size: 24.fw, color: WColors.red600),
                        SizedBox(width: 12.fw),
                        Expanded(
                          child: Text(
                            l10n.settingsDeleteAccount,
                            style: WTextStyle.bodyLarge.figma
                                .copyWith(color: WColors.red600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 24.fw),
            Center(
              child: Text(
                l10n.profileVersion(AppConstants.fullVersion ?? ''),
                style:
                    WTextStyle.caption.figma.copyWith(color: WColors.neutral50),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.fw),
      child: Text(text, style: WTextStyle.titleLg.figma),
    );
  }
}
