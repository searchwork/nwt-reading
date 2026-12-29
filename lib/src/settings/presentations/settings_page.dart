import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:nwt_reading/src/localization/app_localizations_getter.dart';
import 'package:nwt_reading/src/settings/stories/settings_story.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  static const routeName = '/settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode =
        ref.watch(settingsProvider).value?.themeMode ?? ThemeMode.system;

    return Scaffold(
      appBar: AppBar(title: Text(context.loc.settingsPageTitle)),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: <ButtonSegment<ThemeMode>>[
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          label: Text(context.loc.settingsPageSystemLabel),
                          icon: Icon(Icons.auto_mode),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          label: Text(context.loc.settingsPageLightLabel),
                          icon: Icon(Icons.light_mode),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          label: Text(context.loc.settingsPageDarkLabel),
                          icon: Icon(Icons.dark_mode),
                        ),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (Set<ThemeMode> newSelection) => ref
                          .read(settingsProvider.notifier)
                          .updateThemeMode(newSelection.single),
                    ),
                  ),
                  ListTile(
                    leading: SvgPicture.asset(
                      Theme.of(context).brightness == Brightness.dark
                          ? 'assets/images/whats_new/github_mark_white.svg'
                          : 'assets/images/whats_new/github_mark.svg',
                      semanticsLabel: 'GitHub Logo',
                      width: 30,
                      height: 30,
                    ),
                    title: Text(
                      context.loc.settingsPageContributeOnGitHubTitle,
                    ),
                    subtitle: Text(
                      context.loc.settingsPageContributeOnGitHubSubtitle,
                    ),
                    onTap: () {
                      final url = Uri.parse(
                        'https://github.com/searchwork/nwt-reading',
                      );
                      launchUrl(url);
                    },
                    key: const Key('contribute-on-github'),
                  ),
                  ListTile(
                    title: Text(context.loc.settingsPageGettingSupportTitle),
                    onTap: () {
                      final url = Uri.parse(
                        'https://github.com/searchwork/nwt-reading/discussions',
                      );
                      launchUrl(url);
                    },
                    key: const Key('getting-support'),
                  ),
                  ListTile(
                    title: Text(context.loc.settingsPagePrivacyPolicyTitle),
                    onTap: () {
                      final url = Uri.parse(
                        'https://searchwork.org/nwtreading-privacy.html',
                      );
                      launchUrl(url);
                    },
                    key: const Key('privacy-policy'),
                  ),
                  ListTile(
                    title: FutureBuilder<PackageInfo>(
                      future: PackageInfo.fromPlatform(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return CircularProgressIndicator();
                        } else {
                          return Text(
                            '${context.loc.settingsPageVersionLabel}: ${snapshot.data?.version}',
                            key: const Key('version'),
                          );
                        }
                      },
                    ),
                    subtitle: Text(
                      '${context.loc.settingsPageCopyrightLabel} © 2025 SearchWork.org',
                      key: const Key('copyright'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
