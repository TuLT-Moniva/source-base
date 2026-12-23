import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';

import 'app.dart';
import 'api/url.dart';
import 'common/service/config/config_environment.dart';
import 'common/service/error/global_exception_handler.dart';
import 'common/service/lang/translation_service.dart';
import 'common/service/logger/http_inspector.dart';
import 'common/theme/app_colors.dart';
import 'common/widgets/error_main.dart';
import 'routes/app_pages.dart';
import 'utils/data_global.dart';

Future<void> bootstrap(String environment) => GlobalExceptionHandler.run(
  () => _startApp(environment),
  onStartupFailure: () => runApp(const ErrorMainWidget()),
);

Future<void> _startApp(String environment) async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  ErrorWidget.builder = (_) {
    return ErrorMainWidget(
      onReturnHome: Get.key.currentState == null
          ? null
          : () => Get.offAllNamed(Routes.splash),
    );
  };
  //
  // await Firebase.initializeApp(
  //   options: DefaultFirebaseOptions.currentPlatform,
  // );
  //
  await EnvConfiguration.initConfig(environment: environment);

  // Bật HTTP Inspector chỉ khi môi trường DEV
  if (kDebugMode && AppDataGlobal.environment == 'DEV') {
    HttpInspector.instance.enableShakeToOpen(enable: true);
  }

  if (kDebugMode) {
    debugPrint('✅ Environment: ${AppDataGlobal.environment}');
    debugPrint('🔗 API URL: $mainURL');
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
    ..backgroundColor = const Color(0x00000000)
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
