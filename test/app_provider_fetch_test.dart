import 'package:flutter_test/flutter_test.dart';
import 'package:inverter_app/models/inverter_data.dart';
import 'package:inverter_app/providers/app_provider.dart';
import 'package:inverter_app/services/inverter_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ThrowingService extends InverterService {
  @override
  Future<bool> ensureDeviceSelected() async => true;

  @override
  Future<InverterData?> getRealTimeData() async =>
      throw StateError('simulated failure inside the fetch cycle');
}

class _Provider extends AppStateProvider {
  @override
  // ignore: overridden_fields
  final InverterService service = _ThrowingService();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a failing fetch cycle does not block later refreshes', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = _Provider();

    await provider.fetchData();

    expect(provider.isDataLoading, isFalse);
  });
}
