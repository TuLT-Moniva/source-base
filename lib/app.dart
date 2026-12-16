import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'common/service/connectivity/wifi.dart';
import 'common/service/deeplinks/handle_deeplink.dart';
import 'common/service/lang/translation_service.dart';
import 'common/service/privacy/privacy_mode.dart';
import 'common/service/notification/notification_service.dart';
import 'common/service/security/security_service.dart';
import 'common/theme/app_text_styles.dart';
import 'routes/app_pages.dart';
import 'utils/data_global.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  // Xử lý deeplink cho ứng dụng
  final appLinks = AppLinks();

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    handleInit();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    GlobalNetworkMonitor.instance.stop();
    AppDataGlobal.log.dispose();
  }

  void handleInit() {
    unawaited(initSecurity());
    // Nếu dự án không dùng chế độ riêng tư, comment dòng dưới rồi chạy lại app.
    _initPrivacyMode();
    notificationService();
    wifiCheckConnection();
    loadAppIdentity();
    handleDeepLink();
  }

  void _initPrivacyMode() {
    unawaited(
      PrivacyMode.init().catchError((Object error, StackTrace stackTrace) {
        AppDataGlobal.log.logger.e(
          'Không thể khởi tạo chế độ riêng tư',
          error: error,
          stackTrace: stackTrace,
        );
      }),
    );
  }

  // Khởi tạo dịch vụ thông báo.
  void notificationService() async {
    await NotificationService.instance.init();
  }

  // Kiểm tra trạng thái kết nối mạng khi đang dùng app
  void wifiCheckConnection() {
    // Hàm sẽ tự động mở stream chạy để kiểm tra trong suốt quá trình dùng App
    GlobalNetworkMonitor.instance.start();
  }

  // Xử lý deeplink
  void handleDeepLink() {
    appLinks.uriLinkStream.listen((uri) async {
      await HandleDeeplink.handle(url: uri.toString());
    });
  }

  void loadAppIdentity() async {
    final packageInfo = await PackageInfo.fromPlatform();
    AppDataGlobal.appName.value = packageInfo.appName;
    AppDataGlobal.version.value =
        "${packageInfo.version}+${packageInfo.buildNumber}";
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: GetMaterialApp(
        debugShowCheckedModeBanner: false,
        locale: TranslationService.locale,
        fallbackLocale: TranslationService.fallbackLocaleVi,
        supportedLocales: TranslationService.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        translations: TranslationService(),
        initialRoute: Routes.splash,
        defaultTransition: Transition.fadeIn,
        getPages: routePages,
        title: AppDataGlobal.appVerWithEnv,
        builder: EasyLoading.init(
          builder: (context, child) => TextAppStyle.responsiveBuilder(
            context,
            SecurityAction.accessGate(child),
          ),
        ),
      ),
    );
  }
}
