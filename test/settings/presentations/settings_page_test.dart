import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nwt_reading/generated/gen_l10n/app_localizations.dart';
import 'package:nwt_reading/src/settings/presentations/settings_page.dart';
import 'package:nwt_reading/src/settings/stories/settings_story.dart';
import 'package:package_info_plus/package_info_plus.dart';

class _SeededSettingsNotifier extends SettingsNotifier {
  @override
  Future<Settings> build() async => const Settings(themeMode: ThemeMode.system);
}

Widget _buildSettingsApp({required Size size, required EdgeInsets padding}) {
  return ProviderScope(
    overrides: [settingsProvider.overrideWith(_SeededSettingsNotifier.new)],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: const [Locale('en')],
      home: MediaQuery(
        data: MediaQueryData(size: size, padding: padding),
        child: const SettingsPage(),
      ),
    ),
  );
}

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'NWT Reading',
      packageName: 'org.searchwork.nwt_reading',
      version: '6.4.2',
      buildNumber: '60402',
      buildSignature: '',
    );
  });

  testWidgets(
    'clears bottom and horizontal safe-area insets without doubling top padding',
    (tester) async {
      const viewportSize = Size(800, 520);
      const insets = EdgeInsets.only(top: 24, left: 48, right: 32, bottom: 34);

      tester.view.physicalSize = viewportSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _buildSettingsApp(size: viewportSize, padding: EdgeInsets.zero),
      );
      await tester.pumpAndSettle();

      final zeroTopAppBarBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
      final zeroTopControlTop = tester
          .getTopLeft(find.byType(SegmentedButton<ThemeMode>))
          .dy;
      final zeroTopGap = zeroTopControlTop - zeroTopAppBarBottom;

      await tester.pumpWidget(
        _buildSettingsApp(size: viewportSize, padding: insets),
      );
      await tester.pumpAndSettle();

      final appBarBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
      final controlRect = tester.getRect(
        find.byType(SegmentedButton<ThemeMode>),
      );
      final copyrightRect = tester.getRect(find.byKey(const Key('copyright')));
      final githubTileRect = tester.getRect(
        find.byKey(const Key('contribute-on-github')),
      );

      // Top padding is handled by the AppBar and not doubled inside the body.
      expect(controlRect.top - appBarBottom, equals(zeroTopGap));

      // Horizontal cutouts are respected.
      expect(githubTileRect.left, greaterThanOrEqualTo(insets.left));
      expect(
        githubTileRect.right,
        lessThanOrEqualTo(viewportSize.width - insets.right),
      );

      // Bottom version/copyright tile and body column clear the bottom inset.
      final bodyColumnRect = tester.getRect(find.byType(Column).first);
      expect(
        bodyColumnRect.bottom,
        lessThanOrEqualTo(viewportSize.height - insets.bottom),
      );
      expect(
        copyrightRect.bottom,
        lessThanOrEqualTo(viewportSize.height - insets.bottom),
      );
    },
  );
}
