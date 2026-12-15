// ignore_for_file: avoid_relative_lib_imports

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/utils/stored/shared_preferences/get.dart';
import '../lib/utils/stored/shared_preferences/set.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'reads existing refresh tokens and keeps logout after a pending save',
    () async {
      FlutterSecureStorage.setMockInitialValues({'session.refresh': 'old'});
      expect(await GetDataFromLocal.getRefreshToken(), 'old');
      await SetDataToLocal.saveSession(
        accessToken: 'access',
        refreshToken: 'new',
      );
      expect(GetDataFromLocal.accessToken, 'access');
      expect(await GetDataFromLocal.getRefreshToken(), 'new');

      await Future.wait([
        SetDataToLocal.saveSession(accessToken: 'next', refreshToken: 'next'),
        SetDataToLocal.clearSession(),
      ]);
      expect(GetDataFromLocal.accessToken, isNull);
      expect(await GetDataFromLocal.getRefreshToken(), isNull);
    },
  );
}
