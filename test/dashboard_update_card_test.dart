import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inverter_app/l10n/app_localizations.dart';
import 'package:inverter_app/models/inverter_data.dart';
import 'package:inverter_app/providers/app_provider.dart';
import 'package:inverter_app/screens/dashboard/dashboard_tab.dart';
import 'package:inverter_app/services/update_service.dart';
import 'package:inverter_app/theme/app_theme.dart';

class _Provider extends AppStateProvider {
  _Provider(this.pending);
  final bool pending;

  @override
  bool get hasPendingUpdate => pending;

  @override
  UpdateInfo? get updateInfo => const UpdateInfo(
        hasUpdate: true,
        currentVersion: '1.0.0',
        latestVersion: '9.9.9',
      );
}

Future<void> _pump(WidgetTester tester, bool pending) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.lightTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: DashboardTab(
        provider: _Provider(pending),
        data: InverterData.fromCacheMap({}),
      ),
    ),
  ));
  await tester.pump();
}

void main() {
  testWidgets('update card sits above the plant status card', (tester) async {
    await _pump(tester, true);
    final card = find.text('New update 9.9.9 is available');
    expect(card, findsOneWidget);
    expect(
      tester.getTopLeft(card).dy,
      lessThan(tester.getTopLeft(find.text('Equipment status')).dy),
    );

    // No installer in the release: the button reports it, no crash.
    await tester.tap(find.text('Download and install'));
    await tester.pump();
    expect(find.text('No compatible installer was found in this release.'),
        findsOneWidget);
  });

  testWidgets('no update card without a pending update', (tester) async {
    await _pump(tester, false);
    expect(find.text('Download and install'), findsNothing);
  });
}
