import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import 'app.dart';
import 'api/url.dart';
import 'common/service/config/config_environment.dart';
import 'common/service/lang/translation_service.dart';
import 'common/service/logger/http_inspector.dart';
import 'common/theme/app_colors.dart';
import 'common/widgets/error_main.dart';
import 'utils/data_global.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  //
  ErrorWidget.builder = (details) {
    if (kDebugMode) {
      print('❌ Error: ${details.exception}');
    }
    return ErrorMainWidget('${details.exception}');
  };
  //
  // await Firebase.initializeApp(
  //   options: DefaultFirebaseOptions.currentPlatform,
  // );
  //
  await EnvConfiguration.initConfig(environment: 'dev');
  // await EnvConfiguration.initConfig(environment: 'prod');
  // await EnvConfiguration.initConfig(environment: 'stag');
  // await EnvConfiguration.initConfig(environment: 'uat');

  // Bật HTTP Inspector chỉ khi môi trường DEV
  if (AppDataGlobal.environment == 'DEV') {
    HttpInspector.instance.enableShakeToOpen(enable: true);
  }

  if (kDebugMode) {
    print('✅ Environment: ${AppDataGlobal.environment}');
    print('🔗 API URL: $mainURL');
  }

  await CustomLanguage.getCurrentLang();
  runApp(const App());
  configLoading();
}

/// Hiệu ứng loading sẽ hiển thị khi gọi hàm EasyLoading.show
void configLoading() {
  EasyLoading.instance
    ..loadingStyle = EasyLoadingStyle.custom
    ..indicatorSize = 20.0
    ..radius = 16.0
    ..lineWidth = 3.0
    ..progressColor = AppColor.colorLight
    ..backgroundColor = Colors.transparent
    ..indicatorColor = AppColor.colorLight
    ..textColor = AppColor.colorLight
    ..animationStyle = EasyLoadingAnimationStyle.opacity
    ..maskType = EasyLoadingMaskType.clear
    ..boxShadow = <BoxShadow>[]
    ..dismissOnTap = false
    ..userInteractions = false
    ..contentPadding = const EdgeInsets.all(20);

  /// Nếu bạn muốn thay đổi loading thành widget mình muốn
  /// Ví dụ hình logo app hay bất cứ j thì bật cái bên dưới lên và vào đó custom nó
  // ..indicatorWidget = const CustomLoadingWidget(message: 'Đang tải...');
}
