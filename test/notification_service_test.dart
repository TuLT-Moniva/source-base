import 'package:flutter_test/flutter_test.dart';

// The project package name can change when adopting this starter.
// ignore: avoid_relative_lib_imports
import '../lib/common/service/notification/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('notification startup succeeds without Firebase', () async {
    await expectLater(NotificationService.instance.init(), completes);
  });
}
