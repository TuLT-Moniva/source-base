# Hướng dẫn sử dụng Flutter base

Nếu bạn vừa nhận mã nguồn, hãy [chạy bản DEV](#chạy-bản-dev) và kiểm tra màn hình mở đầu trước. Khi bắt đầu dự án mới, bạn có thể [đổi thông tin ứng dụng](#đổi-thông-tin-ứng-dụng), [thêm màn hình đầu tiên](#thêm-màn-hình-đơn-hàng) rồi [kết nối API](#kết-nối-api).

Chạy các lệnh từ thư mục chứa `pubspec.yaml`. Hướng dẫn dùng tên package Dart hiện tại là `sourcebase`.

## Chạy bản DEV

Kiểm tra phiên bản Flutter, công cụ của nền tảng và thiết bị đang kết nối.

```sh
flutter --version
flutter doctor
flutter devices
```

Chọn một trong các quy trình dưới đây. Khi đổi SDK, chạy lại lệnh cài dependency tương ứng.

### Android

Dùng Flutter **3.47.9** (Dart 3.13.7) với Gradle 8.14 của dự án. Cần Android SDK, JDK 17 và thiết bị Android hoặc máy ảo đang chạy.

```sh
flutter pub get
dart tool/doctor.dart
flutter run --flavor dev -t lib/main_dev.dart
```

Flutter 3.47.x dùng phiên bản `test_api` khác nên có thể thay đổi `pubspec.lock`. Kiểm tra `git diff -- pubspec.lock` và giữ riêng thay đổi do chuyển SDK.

### iOS

Trên macOS, cài Xcode và CocoaPods. Mở Simulator hoặc kết nối iPhone. Với máy thật, chọn team ký cho target **Runner** trong Xcode.

```sh
flutter pub get
(cd ios && pod install)
dart tool/doctor.dart
flutter run --flavor dev -t lib/main_dev.dart
```

Nếu có nhiều thiết bị, thêm `-d` và ID tương ứng từ `flutter devices` vào lệnh chạy. Trong Android Studio, có thể chọn cấu hình [dev](../.run/dev.run.xml) rồi nhấn **Run**.

**Kết quả mong đợi** là [màn hình mở đầu](../lib/features/splash/view/splash_screen.dart) với tên ứng dụng và phiên bản kèm số build. Base chỉ đăng ký route `/splash`. Màn hình này chưa tự chuyển sang đăng nhập và có thể hiển thị khi chưa có backend.

### Phân tích mã và chạy test

Dùng Flutter **3.50.2** (Dart 3.14.2) với `pubspec.lock` gốc của repository. Nếu vừa chạy Android bằng SDK khác, kiểm tra lại lockfile trước khi chạy nhóm lệnh này.

```sh
flutter pub get --enforce-lockfile
flutter analyze
flutter test
```

## Đổi thông tin ứng dụng

Lưu công việc đang làm trước khi chạy [trình cấu hình](../tool/setup.dart). Công cụ ghi lần lượt từng thay đổi vào dự án. Nếu một bước lỗi, những bước trước đó vẫn có hiệu lực.

```sh
dart tool/setup.dart
```

1. Chọn **1. Setup app lần đầu**. Dùng các mục **2–5** nếu chỉ cần đổi một thông tin.
2. Nhập tên hiển thị, ví dụ `Moniva Shop`.
3. Chọn ảnh PNG có sẵn trong `assets/logo/`, nhập đường dẫn tới ảnh khác hoặc nhập `0` để giữ logo hiện tại. Ảnh này dùng cho biểu tượng ứng dụng. Hình trên màn hình mở đầu được vẽ riêng bằng `CustomPaint`.
4. Nhập ID của dự án, ví dụ `com.example.shop`. Công cụ đồng bộ Android, `MainActivity`, các target iOS và ID chính trong cấu hình bảo mật nếu có.
5. Ở menu phiên bản, chọn **3** để nhập đủ `X.Y.Z+BUILD` hoặc nhấn **Enter** để giữ giá trị hiện tại. Với app đã phát hành, chọn số build lớn hơn bản đã tải lên.
6. Kiểm tra danh sách thay đổi. Nhập `:back` để sửa hoặc `y` để ghi.

```sh
git status --short
dart tool/doctor.dart
```

Xử lý từng dòng `[FAIL]` rồi chạy lại đến khi có **0 lỗi**. Đọc cả `[WARN]` vì cảnh báo có thể ảnh hưởng đến nền tảng sắp build. Xem [các lệnh đổi từng mục](../README.md#hướng-dẫn-cấu-hình) khi cần chạy riêng một bước.

## Chọn môi trường

Trong [url.dart](../lib/api/url.dart), thay các URL mẫu của `urlConnectAPI` bằng địa chỉ HTTPS của backend trước khi gọi API. Ví dụ, nếu endpoint là `https://api.example.com/orders`, dùng `https://api.example.com` làm URL gốc và `/orders` làm đường dẫn.

| Mục đích | Khóa URL | Lệnh chạy |
| --- | --- | --- |
| Phát triển | `DEV` | `flutter run --flavor dev -t lib/main_dev.dart` |
| Kiểm tra cấu hình production | `PROD` | `flutter run --flavor prod -t lib/main_prod.dart` |

Cả hai lệnh đều chạy **debug**. Bản `prod` có thể gửi dữ liệu thật tới backend production. Hai flavor dùng chung ID ứng dụng nên có thể cài đè nhau. Chỉ DEV debug bật HTTP Inspector. UAT và STAG có cấu hình Dart nhưng chưa có flavor và entrypoint riêng.

## Thêm màn hình đơn hàng

Ví dụ này dùng dữ liệu mẫu để kiểm tra điều hướng, binding và cập nhật giao diện trước khi kết nối backend. Tạo ba file trong `lib/features/orders/`.

### 1. Quản lý dữ liệu trong `controller/orders_controller.dart`

```dart
import 'package:get/get.dart';
import 'package:sourcebase/common/widgets/common_ui_state.dart';

class OrdersController extends GetxController {
  final items = <String>[].obs;
  final state = UiState.loading.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  void load() {
    items.assignAll(['Đơn #001', 'Đơn #002']);
    state.value = items.isEmpty ? UiState.empty : UiState.success;
  }
}
```

### 2. Đăng ký controller trong `binding/orders_binding.dart`

```dart
import 'package:get/get.dart';
import '../controller/orders_controller.dart';

class OrdersBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<OrdersController>(() => OrdersController());
  }
}
```

### 3. Hiển thị danh sách trong `view/orders_screen.dart`

```dart
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sourcebase/common/widgets/common_ui_state.dart';
import '../controller/orders_controller.dart';

class OrdersScreen extends GetView<OrdersController> {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final items = controller.items.toList();
          return CommonUiState(
            state: controller.state.value,
            onRetry: controller.load,
            builder: (_) => ListView(
              children: [for (final item in items) ListTile(title: Text(item))],
            ),
          );
        }),
      ),
    );
  }
}
```

Đọc danh sách ngay trong `Obx` để giao diện cập nhật cả khi `state` vẫn là `success`. [CommonUiState](../lib/common/widgets/common_ui_state.dart) chỉ gọi `builder` ở trạng thái này. Nút thử lại xuất hiện khi có `onRetry` và trạng thái là `error` hoặc `offline`.

### 4. Mở màn hình và kiểm tra

1. Trong lớp `Routes` ở [app_routes.dart](../lib/routes/app_routes.dart), thêm `static const orders = '/orders';`.
2. Trong [app_pages.dart](../lib/routes/app_pages.dart), thêm hai import sau trước dòng `part`.

   ```dart
   import '../features/orders/binding/orders_binding.dart';
   import '../features/orders/view/orders_screen.dart';
   ```

3. Thêm phần tử sau vào danh sách `routePages`, giữ nguyên trang splash.

   ```dart
   GetPage(
     name: Routes.orders,
     page: () => const OrdersScreen(),
     binding: OrdersBinding(),
   ),
   ```

4. Để thử ngay, tạm đổi `initialRoute: Routes.splash` thành `initialRoute: Routes.orders` trong [app.dart](../lib/app.dart) rồi hot restart. Bạn sẽ thấy **Đơn #001** và **Đơn #002**. Thử thay danh sách mẫu bằng `[]` và khởi động lại để kiểm tra trạng thái trống.
5. Khôi phục dữ liệu mẫu và `Routes.splash`. Khi tích hợp vào luồng thật, gọi `Get.toNamed(Routes.orders)` trong callback của nút mở danh sách.

## Kết nối API

Ví dụ dưới đây giả định `GET /orders` trả HTTP 200 với một mảng chuỗi như `["Đơn #001", "Đơn #002"]`. Thay đường dẫn và cách đọc dữ liệu theo phản hồi thực tế của dự án.

Thêm hai import vào `orders_controller.dart`.

```dart
import 'package:dio/dio.dart';
import 'package:sourcebase/api/setup_dio/dio_setup.dart';
```

Trong `OrdersController`, thay phương thức `load()` bằng đoạn sau, bao gồm cả khai báo `client`. Controller được tạo sau khi [bootstrap](../lib/bootstrap.dart) đã chọn URL gốc.

```dart
final client = DioClient(Dio());

Future<void> load() async {
  state.value = UiState.loading;
  final response = await client.get('/orders');
  final data = response.data;
  if (response.statusCode != 200 || data is! List || !data.every((v) => v is String)) {
    state.value = UiState.error;
    return;
  }
  items.assignAll(data.cast<String>());
  state.value = items.isEmpty ? UiState.empty : UiState.success;
}
```

[DioClient](../lib/api/setup_dio/dio_setup.dart) trả `Response` cho lỗi HTTP. Nếu không nhận được phản hồi, mã trạng thái là `0`. Xem `response.extra[DioClient.errorTypeKey]` để phân biệt timeout, hủy yêu cầu và lỗi kết nối. Chỉ chọn `UiState.offline` khi đã xác định thiết bị mất mạng.

Base chưa tự gắn token hoặc làm mới phiên. Với API yêu cầu xác thực, thêm header hoặc interceptor theo quy ước của backend. Truyền `errorActions` cho `DioClient` để xử lý 401 và 5xx trong [ApiErrorActions](../lib/api/setup_dio/api_error_actions.dart).

### Khi nào request được gửi lại?

[RetryInterceptor](../lib/api/setup_dio/dio_retry.dart) mặc định chỉ gửi lại **GET**, tối đa **3 lần** sau lần đầu. Khi dùng cấu hình mặc định, lỗi được thử lại gồm HTTP 408, 429, 502, 503, 504 hoặc hết thời gian kết nối hay nhận dữ liệu khi chưa có phản hồi. HTTP 500 và 401 không được thử lại.

- Để tắt retry cho một GET, import `package:sourcebase/api/setup_dio/dio_retry.dart` và truyền `options: Options(extra: {RetryInterceptor.allowRetry: false})`.
- Với POST, PUT, PATCH hoặc DELETE, chỉ đặt cờ trên thành `true` khi backend chống được thao tác trùng. Cờ này vẫn áp dụng danh sách lỗi cho phép.
- Request bị hủy, gặp lỗi chứng chỉ hoặc có body là `Stream` chỉ gửi tối đa một lần. Nếu `Retry-After` yêu cầu chờ hơn 30 giây, client trả lỗi hiện tại.

## Dùng các thành phần có sẵn

| Nhu cầu | Cách dùng |
| --- | --- |
| Lưu tùy chọn | Gọi `await SetDataToLocal.setString(key: 'filter', data: 'active')` rồi đọc bằng `GetDataFromLocal.getString(key: 'filter')`. Chỉ lưu dữ liệu thông thường trong preferences. |
| Lưu phiên | Dùng [saveSession](../README.md#lưu-phiên-đăng-nhập). Access token nằm trong bộ nhớ, refresh token ở kho bảo mật của hệ điều hành. Bỏ qua `refreshToken` khi lưu sẽ xóa refresh token cũ. Khi đăng xuất, gọi `await SetDataToLocal.clearSession()`. |
| Xin quyền | [Khai báo quyền trên từng nền tảng](../README.md#quyền-thiết-bị) rồi gọi `if (!await AppPermission.camera(context)) return;` khi người dùng chọn chụp ảnh. |
| Đổi ngôn ngữ | Gọi `await CustomLanguage.setLocale(const Locale('en', 'US'))` và dùng `Text('state.loading'.tr)`. Xem [cách thêm ngôn ngữ](them-ngon-ngu.md). |
| Hiện thông báo | Gọi [CustomPopup.onlyText](../lib/common/widgets/popup/custom_popup.dart) với `title`, `message`, `titleButton` sau khi có giao diện. Xử lý thao tác xác nhận trong `onTap`. |
| Xử lý liên kết mở app | [HandleDeeplink.handle](../lib/common/service/deeplinks/handle_deeplink.dart) đang để trống. Cấu hình scheme và host cho từng nền tảng, kiểm tra URL và quyền truy cập trước khi chuyển trang. |

## Chuẩn bị bản phát hành

Kiểm tra URL PROD, ID, tên, biểu tượng và số build. Nếu dùng freeRASP, cấu hình [SecurityConfig](../lib/common/service/security/security_config.dart) **trước khi build**. Điền `watcherMail` và kiểm tra thông tin tương ứng với nền tảng. Android cần hash SHA-256 dạng Base64 của chứng chỉ ký bản phân phối. iOS cần bundle ID và Team ID. SDK chỉ khởi tạo trong PROD release khi đủ cấu hình và có kiểm tra đang bật.

### Tạo Android App Bundle

Dùng SDK ở [phần Android](#chạy-bản-dev). Chuẩn bị [upload keystore và android/key.properties](../README.md#tạo-keystore-và-ký-bản-android-release). Chạy bản debug một lần để có Gradle wrapper và `android/local.properties` nếu còn thiếu.

```sh
dart tool/doctor.dart --release
```

Khi không còn lỗi, tạo Android App Bundle (AAB).

```sh
flutter build appbundle --release --flavor prod -t lib/main_prod.dart \
  --obfuscate --split-debug-info=build/symbols
```

Kiểm tra chữ ký AAB theo README. Lưu riêng `build/symbols/` và `build/app/outputs/mapping/prodRelease/mapping.txt` theo phiên bản và số build trước khi dọn hoặc build lại.

### Tạo IPA cho iOS

Kiểm tra signing của **Runner** trong `ios/Runner.xcworkspace`. Chọn scheme **prod** rồi dùng **Product → Archive** hoặc chạy lệnh sau trên macOS.

```sh
flutter build ipa --release --flavor prod -t lib/main_prod.dart
```

Kiểm thử bản phát hành trên thiết bị thật, gồm khởi động, kết nối đúng backend và các tính năng cần quyền thiết bị.

## Xử lý lỗi thường gặp

| Dấu hiệu | Kiểm tra |
| --- | --- |
| Gradle 8.14 bị Flutter từ chối | Xem `flutter --version` và đường dẫn Flutter SDK trong IDE. Chọn Flutter 3.47.9 cho Android rồi chạy lại `flutter pub get`. |
| Doctor báo thiếu `android/key.properties` | Bản debug vẫn chạy được. Bản release cần khóa ký hợp lệ trước khi chạy `--release`. |
| Ứng dụng chỉ hiện tên và phiên bản | Kiểm tra `initialRoute` và `routePages`. Base mặc định dừng ở `/splash`. |
| Không thấy dữ liệu đơn hàng | Kiểm tra URL theo flavor, mã HTTP và cấu trúc JSON. Ví dụ trên yêu cầu mảng chuỗi ở cấp ngoài cùng. |
| Android chặn chụp màn hình | [Chế độ riêng tư](../README.md#privacy-mode-khi-chuyển-ứng-dụng) mặc định bật ở lần đầu. Kiểm tra `PrivacyMode.isEnabled` sau khi khởi tạo. |
| Quyền mới chưa có hiệu lực | Dừng ứng dụng và build lại sau khi sửa cấu hình native. Với CocoaPods, chạy lại `(cd ios && pod install)`. |
