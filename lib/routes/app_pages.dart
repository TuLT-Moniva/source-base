import 'package:get/get.dart';

import '../features/splash/binding/splash_binding.dart';
import '../features/splash/view/splash_screen.dart';

part 'app_routes.dart';

final routePages = [
  GetPage(
    name: Routes.splash,
    page: () => const SplashScreen(),
    binding: SplashBinding(),
  ),
];
