# Flutter Base Structure (GetX – Easy Clean)

> Base Flutter dùng cho các dự án nội bộ – tối ưu cho tốc độ phát triển, dễ bảo trì và mở rộng lâu dài.

## Khởi tạo từ bản sao Git

Để chạy `flutter analyze` và `flutter test` với đúng `pubspec.lock`, dùng Flutter 3.50.2 (Dart 3.14.2) và chạy `flutter pub get --enforce-lockfile`.

Khi build Android với Gradle 8.14 của dự án, dùng Flutter 3.47.9 (Dart 3.13.7). Chạy `flutter pub get` vì Flutter 3.47.x yêu cầu phiên bản `test_api` khác và sẽ cập nhật lockfile trên máy.

## Kiểm tra dự án sau khi copy

Chạy tại thư mục gốc sau khi cài dependency và đổi thông tin app.

```sh
dart tool/doctor.dart
```

Lệnh đối chiếu danh sách package đã cài với lockfile, hiển thị phiên bản SDK, kiểm tra ID Android/iOS, MainActivity, tên app, version, file logo, entrypoint và scheme DEV/PROD. Lệnh không sửa mã nguồn. Các module tùy chọn đã tắt được bỏ qua. Thiếu khóa ký trên máy dev chỉ tạo cảnh báo.

Trước khi phát hành Android, chạy thêm lệnh sau để yêu cầu khóa hợp lệ và gọi Gradle kiểm tra chữ ký.

```sh
dart tool/doctor.dart --release
```

**Trong Android Studio**, chọn `doctor-release` ở menu cạnh nút Run rồi nhấn **Run**. Xem kết quả trong cửa sổ **Run**. Cấu hình này nằm trong nhóm **Dart Command Line App**, chạy độc lập với `dev` và `prod`, không cần thiết bị hay máy ảo. Khi copy base, mang theo thư mục `.run/`.

Cần có Gradle wrapper và `android/local.properties` như hướng dẫn tạo keystore bên dưới. Chế độ này không ký hay upload ứng dụng. Với CI, mã thoát `0` nghĩa là không có lỗi, `1` là có lỗi và `64` là sai tham số. Xem các dòng `[WARN]` để biết cấu hình còn thiếu. Vẫn cần build và kiểm thử trên thiết bị trước khi phát hành.

## Chạy theo môi trường

Chọn môi trường khi chạy từ terminal:

```sh
flutter run --flavor dev -t lib/main_dev.dart
flutter run --flavor prod -t lib/main_prod.dart
flutter build appbundle --release --flavor prod -t lib/main_prod.dart
flutter build ipa --release --flavor prod -t lib/main_prod.dart
```

Dùng cùng môi trường cho `--flavor` và `-t` trên cả Android và iOS. Cập nhật URL cho từng môi trường trong `lib/api/url.dart`.

**Chạy trong Android Studio**

Mở thư mục gốc có `pubspec.yaml` với plugin Flutter đã bật. Chọn `dev` hoặc `prod` trong nhóm Flutter, chọn thiết bị Android hoặc iOS và nhấn Run hoặc Debug. Cả hai cấu hình tự chọn flavor và entrypoint tương ứng. Hai môi trường dùng chung ID ứng dụng, nên khi chuyển môi trường trên cùng một thiết bị, bản mới sẽ thay thế bản cũ.

**Chạy trực tiếp trong Xcode:** Sau khi chạy `flutter pub get` và `(cd ios && pod install)`, mở `ios/Runner.xcworkspace`. Trên thanh công cụ cạnh nút Run, chọn scheme `dev` hoặc `prod`, rồi chọn thiết bị. Nhấn **Run** (⌘R) để chạy. Khi phát hành, chọn `prod` và **Product → Archive**. Run, Test, Profile và Archive của mỗi scheme đều dùng cùng entrypoint: `lib/main_dev.dart` cho `dev`, `lib/main_prod.dart` cho `prod`.

## Xử lý lỗi toàn ứng dụng

Cả DEV và PROD khởi động qua [bootstrap](lib/bootstrap.dart). [GlobalExceptionHandler](lib/common/service/error/global_exception_handler.dart) giữ việc tạo Flutter binding và gọi `runApp` trong cùng một zone. Khi thêm bước khởi tạo, đặt trong `_startApp` và `await` trước `runApp` nếu ứng dụng cần bước đó để hoạt động.

- Nếu khởi tạo thất bại, ứng dụng hiện hướng dẫn đóng và mở lại.
- Lỗi Flutter đi qua `FlutterError.onError`. Với lỗi dựng widget, `ErrorWidget.builder` hiển thị giao diện dự phòng.
- Lỗi chưa xử lý trong zone của ứng dụng và trên isolate chính đi qua `runZonedGuarded` và `PlatformDispatcher.instance.onError`. Các lỗi này không khởi động lại giao diện.

Bản debug dùng chẩn đoán của Flutter. Với profile và release, bộ xử lý mặc định chỉ in nguồn và kiểu lỗi, bỏ qua lỗi có cờ `silent`. Không gửi dữ liệu ra ngoài. Nếu cần tích hợp dịch vụ báo lỗi, truyền hàm đồng bộ `report` vào `GlobalExceptionHandler.run` và lọc thông tin nhạy cảm trước khi gửi. Các isolate riêng và lỗi native cần cơ chế thu thập riêng.

## Quyền thiết bị

Dùng [AppPermission](lib/common/service/permission/app_permission.dart) ngay khi người dùng chọn tính năng cần quyền. Không cần gọi hàm khởi tạo.

```dart
import 'package:sourcebase/common/service/permission/app_permission.dart';

if (!await AppPermission.camera(context)) return;
// Tiếp tục mở camera. Kiểm tra context.mounted nếu cần dùng lại context.
```

Truyền `context` để hiện hộp thoại tiếng Việt hoặc tiếng Anh khi quyền bị từ chối vĩnh viễn. Ứng dụng chỉ mở Cài đặt nếu người dùng đồng ý. Bỏ `context` để chỉ dùng lời nhắc của hệ điều hành. Sau khi mở Cài đặt, lần gọi hiện tại vẫn trả về `false`. Khi trở lại app, đọc lại `isAllowed` hoặc thử lại thao tác.

```dart
final allowed = await AppPermission.camera.isAllowed; // Chỉ kiểm tra
final status = await AppPermission.camera.status;     // Trạng thái chi tiết
final result = await AppPermission.photos.request(); // Xin quyền, trả về PermissionStatus
await AppPermission.openSettings();                 // Chỉ gọi khi người dùng yêu cầu
```

Ảnh giới hạn và thông báo tạm thời được tính là có thể sử dụng trong phạm vi đã cấp. Nếu cần toàn quyền, kiểm tra `result.isGranted`. Trên Android, trạng thái từ chối vĩnh viễn có thể chỉ được xác định sau khi gọi `request()`.

### Bật từng quyền khi copy base

Base đã khai báo thông báo. Với các quyền khác, chỉ thêm dòng tương ứng vào `android/app/src/main/AndroidManifest.xml` trước thẻ `<application>` và khai báo khóa cùng lý do sử dụng trong `ios/Runner/Info.plist`.

| Cách gọi | Android (tên sau `android.permission.`) | iOS |
| --- | --- | --- |
| `AppPermission.camera(context)` | `CAMERA` | `NSCameraUsageDescription` |
| `AppPermission.microphone(context)` | `RECORD_AUDIO` | `NSMicrophoneUsageDescription` |
| `AppPermission.photos(context)` | `READ_MEDIA_IMAGES` từ Android 13, `READ_EXTERNAL_STORAGE` với `android:maxSdkVersion="32"` cho bản cũ | `NSPhotoLibraryUsageDescription` |
| `AppPermission.location(context)` | `ACCESS_COARSE_LOCATION`, thêm `ACCESS_FINE_LOCATION` nếu cần vị trí chính xác | `NSLocationWhenInUseUsageDescription` |
| `AppPermission.notification(context)` | `POST_NOTIFICATIONS` | Không cần khóa mô tả |

Ví dụ khi cần chụp ảnh đại diện, thêm vào Android Manifest

```xml
<uses-permission android:name="android.permission.CAMERA" />
```

Thêm vào phần `<dict>` của Info.plist

```xml
<key>NSCameraUsageDescription</key>
<string>Cho phép chụp ảnh để cập nhật ảnh đại diện.</string>
```

Build lại sau khi đổi cấu hình native. Swift Package Manager đọc quyền từ Info.plist. Nếu Xcode vẫn dùng cấu hình cũ, xem [hướng dẫn làm mới cấu hình iOS](https://pub.dev/packages/permission_handler_apple). Nếu dùng CocoaPods, chạy `(cd ios && pod install)` để cập nhật các macro trong Podfile.

Khi chỉ cần chọn một vài ảnh, ưu tiên trình chọn ảnh của hệ điều hành để tránh yêu cầu đọc cả thư viện. Quyền vị trí chỉ áp dụng trong khi dùng ứng dụng, trạng thái GPS cần được kiểm tra riêng.

Khi Firebase đã khởi tạo, `NotificationService.instance.init()` mặc định xin quyền thông báo. Để hỏi sau, đổi thành `NotificationService.instance.init(requestPermission: false)` trong `lib/app.dart` rồi gọi `AppPermission.notification(context)` khi người dùng bật thông báo.

## Trạng thái tải dữ liệu

Dùng [CommonUiState](lib/common/widgets/common_ui_state.dart) trong phần nội dung của màn hình. Controller chọn một trong năm trạng thái `loading`, `success`, `empty`, `error`, `offline`. Widget chỉ gọi `builder` ở trạng thái `success`.

Ví dụ với GetX, `controller.state` là `UiState.loading.obs` và `controller.items` là `RxList<String>`.

```dart
import 'package:sourcebase/common/widgets/common_ui_state.dart';

Obx(() {
  final items = controller.items.toList();
  return CommonUiState(
    state: controller.state.value,
    onRetry: controller.load,
    builder: (_) => ListView.builder(
      itemCount: items.length,
      itemBuilder: (_, index) => ListTile(title: Text(items[index])),
    ),
  );
})
```

- Trong `load`, chuyển sang `loading` trước khi gọi API. Khi nhận kết quả, cập nhật danh sách rồi chọn `empty` hoặc `success`. Đọc dữ liệu phản ứng ngay trong `Obx` để danh sách cập nhật cả khi trạng thái giữ nguyên.
- Với `error` hoặc `offline`, nút thử lại chỉ hiện khi có `onRetry`. Controller quyết định khi nào gọi lại. Widget không tự kiểm tra mạng hoặc gửi request.
- Nhãn mặc định hỗ trợ tiếng Việt và tiếng Anh. Có thể truyền `emptyTitle`, `emptyMessage` và `errorMessage` đã dịch theo ngữ cảnh. Tránh hiển thị nội dung exception hoặc phản hồi thô từ server.

Xem [HTTP Inspector](lib/common/service/logger/http_inspector.dart) để biết cách phân biệt danh sách trống và bộ lọc không có kết quả.

## Privacy mode khi chuyển ứng dụng

Privacy mode mặc định bật ở lần chạy đầu tiên và khôi phục lựa chọn đã lưu khi mở lại app. `PrivacyMode.init` được gọi một lần trong `lib/app.dart`. Trên iOS, bản xem trước trong màn hình đa nhiệm được che trắng và app hiện lại khi quay về. Trên Android, hệ thống ẩn nội dung trong màn hình đa nhiệm và chặn chụp màn hình cả khi đang dùng app. Màu bản xem trước do thiết bị quyết định.

Để bỏ qua khởi tạo tự động cho cả dự án, comment dòng `_initPrivacyMode();` trong `handleInit()` ở `lib/app.dart`. Để bật lại, bỏ comment. Sau mỗi lần thay đổi, dừng hẳn app rồi chạy lại để áp dụng.

Gọi `await PrivacyMode.on()` hoặc `await PrivacyMode.off()` để đổi và lưu trạng thái trên thiết bị. Đọc `PrivacyMode.isEnabled` để lấy trạng thái hiện tại sau khi khởi tạo. Trong màn hình cài đặt, dùng GetX để cập nhật switch tự động khi trạng thái thay đổi.

```dart
Obx(() => Switch(
  value: PrivacyMode.isEnabled,
  onChanged: (enabled) async {
    try {
      await PrivacyMode.setEnabled(enabled);
    } catch (error, stackTrace) {
      AppDataGlobal.log.logger.e('Không thể đổi chế độ riêng tư',
          error: error, stackTrace: stackTrace);
    }
  },
))
```

## Tổng quan kiến trúc

Luồng xử lý chính trong app:

```
UI (View) → Controller (GetX) → Service / Handle API → API (Dio)
```

Nguyên tắc cốt lõi:
- Phân tách rõ UI – Logic – Data
- Không trộn nghiệp vụ vào UI
- Tối ưu cho teamwork & scale project

## Cấu trúc thư mục

```
lib/
├── api/
├── common/
├── features/
├── models/
├── routes/
├── utils/
├── app.dart
├── bootstrap.dart
├── main_dev.dart
└── main_prod.dart
```

---

## Chi tiết từng thư mục

### api/ – GỌI API THUẦN

Chỉ dùng để cấu hình và gửi request HTTP (Dio).

```
api/
├── setup_dio/
│   ├── dio_setup.dart       (DioClient wrapper: GET, POST, PUT, PATCH, DELETE)
│   ├── dio_retry.dart       (Interceptor tự động retry khi gặp lỗi 500, 525,...)
│   ├── dio_error.dart       (Chuyển DioException thành message tiếng Việt)
│   └── time_interceptor.dart (Đo thời gian request)
└── url.dart                  (Base URL theo môi trường: dev/prod/uat/stag)
```

Nguyên tắc:
- Không xử lý logic
- Không nghiệp vụ
- Chỉ request & response

---

### common/ – DÙNG CHUNG TOÀN APP

```
common/
├── constants/          (Path hình, icon, animation, key local storage)
│   ├── app_animations.dart
│   ├── app_images.dart
│   ├── app_key_local.dart
│   └── app_svg.dart
├── handle_call_api/    (Xử lý logic call API, app gọi từ đây để dùng API)
├── service/
│   ├── config/         (Cấu hình môi trường: Debug, PROD, STAG, UAT)
│   ├── connectivity/   (Tự động theo dõi kết nối internet + hiện popup offline)
│   ├── deeplinks/      (Xử lý deeplink qua app_links)
│   ├── encrypt/        (Mã hoá AES cho log và local storage)
│   ├── lang/           (Đa ngôn ngữ Vi/En qua GetX translations)
│   ├── logger/         (Log ra debug console)
│   ├── notification/   (Thông báo đẩy và thông báo cục bộ)
│   ├── permission/     (Kiểm tra và xin quyền thiết bị)
│   └── privacy/        (Che nội dung trên màn hình đa nhiệm)
├── theme/              (Màu, style chữ, gradient)
│   ├── app_colors.dart
│   ├── app_linear_colors.dart
│   └── app_text_styles.dart
└── widgets/            (Widget dùng chung)
    ├── button/         (CustomButton)
    ├── common_ui_state.dart (Trạng thái tải dữ liệu và thử lại)
    ├── popup/          (CustomPopup – có 3 mức ưu tiên, chống trùng lặp)
    ├── text/           (CustomText)
    └── error_main.dart (Màn hình lỗi ngoài ý muốn -> ErrorWidget.builder)
```

---

### features/ – TÍNH NĂNG / MÀN HÌNH

Mỗi feature là 1 module độc lập gồm 3 phần:

```
features/
└── feature_name/
    ├── binding/        (Inject controller qua Get.lazyPut)
    ├── controller/     (Logic + state với GetxController)
    └── view/           (UI widget)
```

---

### models/ – DỮ LIỆU

Chỉ chứa class dữ liệu, không logic.

---

### routes/ – ĐIỀU HƯỚNG

```
routes/
├── app_routes.dart     (Khai báo tên route)
└── app_pages.dart      (Đăng ký GetPage với binding + view)
```

---

### utils/ – HÀM HỖ TRỢ

```
utils/
├── stored/
│   ├── session_token_store.dart (Access token trong bộ nhớ, refresh token trong kho bảo mật)
│   └── shared_preferences/
│       ├── keys.dart   (Tiền tố lưu trữ và cờ tương thích dữ liệu cũ)
│       ├── init.dart   (StorageService – khởi tạo SharedPreferences)
│       ├── get.dart    (GetDataFromLocal – đọc dữ liệu đã mã hoá)
│       └── set.dart    (SetDataToLocal – ghi dữ liệu có mã hoá)
├── data_global.dart    (Biến dữ liệu dùng chung: environment, language, version,...)
└── utils.dart          (Hàm xử lý logic dùng chung: định dạng ngày, giá tiền,...)
```

---

## Hướng dẫn cấu hình

Từ thư mục gốc của project, chạy `flutter pub get` lần đầu để cài các dependency. Mở menu bằng lệnh sau.

```bash
dart tool/setup.dart
```

Chọn **1** để lần lượt nhập tên app, đường dẫn logo PNG, application/bundle ID và version cho Android/iOS. Mỗi bước hiển thị giá trị sẽ dùng khi nhấn **Enter**. CLI hiển thị các thay đổi trước khi ghi, nhập **y** để áp dụng. Chọn **2–5** để cập nhật riêng từng mục hoặc **0** để thoát.

Chọn **0. Quay lại** trong menu version hoặc nhập `:back` để quay lại bước trước, kể cả ở màn hình xác nhận. Các giá trị vừa nhập được giữ khi di chuyển giữa các bước. Quay lại từ bước đầu sẽ trở về menu chính và bỏ các thay đổi đang chờ.

### Đổi tên App

```bash
dart tool/set_app_name.dart "Moniva Shop"
```

### Đổi Bundle ID cho Android và iOS

Chạy từ thư mục gốc của project và thay `com.moniva.myapp` bằng ID của app mới.

```bash
dart tool/set_bundle_id.dart com.moniva.myapp
```

Trên Android, lệnh cập nhật `applicationId`, `namespace` và khai báo `package` của `MainActivity.kt`, đồng thời chuyển file vào thư mục Kotlin tương ứng (ví dụ `android/app/src/main/kotlin/com/moniva/myapp/MainActivity.kt`). Trên iOS, `Runner` dùng ID mới và `RunnerTests` dùng thêm hậu tố `.RunnerTests` cho cả Debug, Profile và Release.

### Đổi logo App

Trong menu, CLI liệt kê PNG trong `assets/logo/`. Nếu có một ảnh, nhấn **Enter** để chọn. Nếu có nhiều ảnh, chọn theo số. Bạn cũng có thể nhập đường dẫn khác, hoặc chọn **0** để giữ logo hiện tại.

Để dùng lệnh riêng, truyền đường dẫn tới file PNG. Lệnh tạo launcher icon cho Android/iOS và lưu ảnh nguồn vào `image_path` của project.

```bash
dart tool/set_app_logo.dart "/duong dan/logo.png"
```

### Cập nhật version cho Android và iOS

Trong menu setup, chọn **5** (hoặc tới bước version khi chọn **1**). Chọn **Tăng build** để đi từ `1.0.0+10008` lên `1.0.0+10009`. Chọn **Đổi phiên bản app** và nhập `1.0.1` để bắt đầu bản mới ở `1.0.1+10101`. Khi build đã tới đuôi `99`, hãy đổi phiên bản hoặc chọn **Nhập đầy đủ** để đặt build riêng. Nhấn Enter để giữ nguyên.

Từ thư mục gốc của project, chạy lệnh với phiên bản và số build muốn dùng.

```bash
dart tool/set_app_version.dart 1.2.0+10201
```

Lệnh cập nhật trường `version` trong `pubspec.yaml`. Ở lần build Flutter tiếp theo, Android dùng `1.2.0` cho `versionName` và `10201` cho `versionCode`. iOS dùng hai giá trị tương ứng cho `CFBundleShortVersionString` và `CFBundleVersion`. Khi phát hành bản cập nhật, chọn số build lớn hơn bản đã phát hành.

```text
version: 1.0.0+10001
         │       │
         │       └── phiên bản (100) + bản build số (01)
         └── phiên bản app (1.0.0)
```

---

### Tạo keystore và ký bản Android release

Bản debug chạy được khi chưa có keystore. Gradle chỉ ký bản release bằng khóa riêng khai báo trong `android/key.properties`. Thiếu khóa, sai mật khẩu hoặc dùng khóa Android Debug sẽ làm bước kiểm tra thất bại. Khi chuẩn bị đưa **app mới** lên Google Play, thực hiện các bước sau từ thư mục gốc dự án. Nếu app **đã phát hành**, dùng lại upload keystore đã đăng ký với Play Console và bắt đầu từ bước 3. Nếu mất khóa, hãy yêu cầu đặt lại upload key trong Play Console trước khi dùng khóa mới.

**1. Kiểm tra công cụ.** Mở Terminal và chạy `keytool -help`. Nếu máy chưa nhận lệnh, chạy `flutter doctor -v`, tìm dòng `Java binary at` và dùng chương trình `keytool` trong cùng thư mục `bin` với `java`.

**2. Tạo upload keystore riêng cho app.** Ví dụ sau dùng macOS/Linux. Đổi `myapp-upload.jks` thành tên riêng của app và dùng cùng tên đó ở các bước sau.

```sh
mkdir -p "$HOME/.android/keystores"
keytool -genkeypair -v -storetype JKS -keyalg RSA -keysize 2048 \
  -validity 10000 -alias upload \
  -keystore "$HOME/.android/keystores/myapp-upload.jks"
```

Nhập mật khẩu keystore, xác nhận mật khẩu, điền thông tin chủ sở hữu rồi xác nhận thông tin chứng chỉ. Khi được hỏi mật khẩu cho alias `upload`, nhấn Enter để dùng cùng mật khẩu hoặc nhập mật khẩu riêng. Lưu bản sao keystore ở nơi có kiểm soát truy cập và lưu mật khẩu trong trình quản lý mật khẩu của dự án.

**3. Khai báo khóa trên máy build.** Chạy `echo "$HOME/.android/keystores/myapp-upload.jks"` để lấy đường dẫn đầy đủ. Tạo file `android/key.properties` với nội dung sau và thay các giá trị mẫu. Dùng đường dẫn tuyệt đối, không dùng `~` hay `$HOME` trong file này.

```properties
storeFile=/Users/yourname/.android/keystores/myapp-upload.jks
storePassword=MAT_KHAU_KEYSTORE
keyAlias=upload
keyPassword=MAT_KHAU_ALIAS
```

Chạy `chmod 600 android/key.properties` để giới hạn quyền đọc và ghi cho tài khoản hiện tại. Lệnh `git check-ignore -v android/key.properties` phải hiển thị quy tắc ignore trước khi commit. Không đưa keystore hoặc mật khẩu lên Git.

**4. Kiểm tra khóa.** Gradle đã cấu hình sẵn. Chạy từ thư mục gốc sau khi Flutter đã tạo Gradle wrapper và `android/local.properties` (ví dụ sau lần chạy Android debug đầu tiên).

```sh
(cd android && ./gradlew :app:verifyReleaseSigning)
```

Lệnh kiểm tra file, alias, mật khẩu, thời hạn chứng chỉ và từ chối khóa debug mặc định. Dùng Java 17 trở lên. Khi build release, Gradle tự kiểm tra lại.

**5. Build Android App Bundle.**

```sh
flutter pub get
flutter build appbundle --release --flavor prod -t lib/main_prod.dart --obfuscate --split-debug-info=build/symbols
```

Gradle bật R8 và thu gọn tài nguyên cho release. Thêm quy tắc riêng nếu cần vào `android/app/proguard-rules.pro`. Hai cờ cuối trong lệnh trên làm rối mã Dart và xuất symbol. Lưu riêng `build/symbols/` và `build/app/outputs/mapping/prodRelease/mapping.txt` theo phiên bản và số build trước khi chạy `flutter clean` hoặc build lại để có thể đọc stack trace sau này.

**6. Kiểm tra chữ ký trước khi upload.** Lệnh đầu kiểm tra chữ ký trên file AAB. Hai lệnh sau hiển thị chứng chỉ của AAB và của alias trong keystore.

```sh
AAB=build/app/outputs/bundle/prodRelease/app-prod-release.aab
jarsigner -verify "$AAB"
keytool -printcert -jarfile "$AAB"
keytool -list -v -alias upload -keystore "$HOME/.android/keystores/myapp-upload.jks"
```

Kết quả cần có `jar verified.` và hai giá trị `SHA256` trùng nhau. Với app đã bật Play App Signing, đối chiếu thêm với **Upload key certificate** ở trang **App integrity** trong Play Console. Google Play dùng chứng chỉ **App signing key** riêng để ký bản phân phối đến thiết bị.

## Tính năng có sẵn

### Ngôn ngữ (Vi / En)

Base mặc định dùng tiếng Việt. Khi khởi động, `await CustomLanguage.getCurrentLang()` khôi phục lựa chọn đã lưu, kể cả mã cũ như `En` và `Vi`. Giá trị không hỗ trợ sẽ dùng tiếng Việt.

- Hiển thị bản dịch bằng `'example'.tr` và đọc locale hiện tại bằng `TranslationService.locale`.
- Với danh sách lựa chọn, lấy `TranslationService.supportedLocales` và gọi `await CustomLanguage.setLocale(locale)`. Hàm báo lỗi nếu locale chưa đăng ký hoặc không lưu được lựa chọn.
- Nút chuyển nhanh hiện có vẫn dùng `await CustomLanguage.doChange()` để chuyển lần lượt theo thứ tự đăng ký.
- Khi cần thêm ngôn ngữ, xem [Hướng dẫn thêm ngôn ngữ mới (ví dụ tiếng Pháp)](docs/them-ngon-ngu.md).

### Kiểm tra kết nối Internet

- Đã setup sẵn trong `app.dart`, chạy tự động
- Tự hiện/ẩn popup khi mất/có kết nối
- Custom widget thông báo: `common/service/connectivity/wifi.dart` → `_buildOfflineWidget()`

### Popup thông báo (CustomPopup)

- Dùng `CustomPopup` cho mọi popup thông báo
- 3 mức độ ưu tiên (mặc định mức 1)
  - VD: popup A (mức 2) và B (mức 1) → A hiển thị, B bị bỏ qua
- Tự xử lý chống trùng lặp và đè popup

### Deeplink

- Đã setup sẵn trong `app.dart`
- Viết hàm xử lý tại: `common/service/deeplinks/handle_deeplink.dart`

### Retry API tự động

- HTTP 401 gọi một lần `onUnauthorized(response)` ngay khi nhận phản hồi.
- HTTP 500–599 tự gửi lại tối đa 3 lần cho mọi phương thức (tối đa 4 lần gửi). Nếu phản hồi cuối vẫn là 5xx, client gọi `onServerError(response)` một lần. Nếu thành công thì trả kết quả ngay. Nếu lần sau trả 401 thì gọi `onUnauthorized`.
- Hai hàm mặc định rỗng nằm trong `lib/api/setup_dio/api_error_actions.dart`. Có thể viết logic trực tiếp ở đó hoặc truyền một instance qua `DioClient(dio, errorActions: ...)`.
- Với thao tác ghi, dùng idempotency key nếu backend hỗ trợ chống trùng, hoặc tắt retry cho request đó bằng `Options(extra: {RetryInterceptor.allowRetry: false})`. Body kiểu `Stream` chỉ gửi một lần. Trong hai trường hợp này, phản hồi 5xx đầu tiên đã là phản hồi cuối. Với multipart, dùng file, bytes hoặc stream factory có thể mở lại khi retry.
- Khi server trả lỗi HTTP, `DioClient` giữ status, headers và body. Lỗi không có phản hồi vẫn có status `0`; đọc `response.extra[DioClient.errorTypeKey]` để phân biệt timeout, hủy và lỗi kết nối.
- `response.extra[TimingInterceptor.elapsedKey]` là thời gian của riêng lần gọi, gồm cả retry. Inspector ghi cấu trúc body đã che giá trị; nội dung copy hoặc export cũng dùng bản đã che.
- Tuỳ chỉnh danh sách status code và số lần retry (mặc định: 3 lần)
- Cấu hình tại: `api/setup_dio/dio_retry.dart`

### Local Storage (mã hoá)

- Dữ liệu được mã hoá AES trước khi lưu SharedPreferences
- Đọc: `GetDataFromLocal.getString(key: ...)` (sync)
- Ghi: `await SetDataToLocal.setString(key: ..., data: ...)` (async)
- Xoá dữ liệu của lớp lưu trữ: `await SetDataToLocal.clearAll()`
- Các khóa cũ chưa có tiền tố vẫn đọc được cho tới lần gọi `clearAll()` đầu
  tiên. Lần xoá này giữ nguyên các khóa cũ không xác định được chủ sở hữu và
  ngừng đọc chúng.

### Lưu phiên đăng nhập

Dùng `SetDataToLocal.setString()` cho tùy chọn thông thường. Sau khi đăng nhập, chỉ truyền token cần dùng, tránh ghi toàn bộ response vào preferences.

```dart
await SetDataToLocal.saveSession(
  accessToken: response.accessToken,
  refreshToken: response.refreshToken,
);
final accessToken = GetDataFromLocal.accessToken; // null sau khi khởi động lại
final refreshToken = await GetDataFromLocal.getRefreshToken();
await SetDataToLocal.clearSession(); // đăng xuất, giữ nguyên tùy chọn
```

Access token chỉ sống trong bộ nhớ. Refresh token dùng Keychain trên iOS và kho mã hóa được Android Keystore bảo vệ. Khi mở lại app, nếu còn refresh token thì gọi API refresh của dự án; lưu lại cặp token sau khi thành công. Nếu API chỉ trả access token mới, truyền lại refresh token hiện tại vào `saveSession`. Bỏ qua hoặc truyền `null` sẽ xóa refresh token cũ, phù hợp với phiên không cần duy trì. Khi logout, dự án tự thu hồi phiên phía server nếu backend hỗ trợ. Hãy `await` các thao tác và xử lý lỗi đọc/ghi (ví dụ thiết bị đang khóa); chỉ coi xóa phiên thành công sau khi `clearSession()` hoàn tất. `clearAll()` chỉ dọn preferences.
