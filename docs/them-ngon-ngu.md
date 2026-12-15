# Thêm ngôn ngữ cho app

Ví dụ dưới đây thêm tiếng Pháp dùng tại Pháp (`fr-FR`) vào base đang có tiếng Việt và tiếng Anh.

## 1. Tạo bảng dịch

Trong [thư mục translations](../lib/common/service/lang/translations/), sao chép `vi_VN.dart` thành `fr_FR.dart`. Đổi tên biến thành `fr_FR`, giữ nguyên các khóa bên trái và dịch nội dung bên phải. Sao chép từ file hiện tại của dự án để lấy cả những khóa đã bổ sung sau khi copy base.

```dart
const Map<String, String> fr_FR = {
  'example': 'Français',
  'connection.check': 'Vérifier la connexion',
  'connection.checking': 'Vérification en cours…',
  'error.title': 'Impossible d’afficher cet écran',
  'error.recover': 'Revenez à l’accueil pour continuer.',
  'error.restart': 'Fermez puis rouvrez l’application.',
  'error.home': 'Revenir à l’accueil',
};
```

## 2. Đăng ký locale

Mở [translation_service.dart](../lib/common/service/lang/translation_service.dart) và thêm import cạnh các bảng dịch hiện có:

```dart
import 'translations/fr_FR.dart';
```

Trong `TranslationService.catalog`, thêm dòng sau ngay sau tiếng Anh:

```dart
const Locale('fr', 'FR'): fr_FR,
```

`supportedLocales`, bảng dịch GetX và màn lỗi đều đọc từ `catalog`. Thứ tự đăng ký cũng là thứ tự chuyển của nút gọi `doChange()`: Việt → Anh → Pháp → Việt.

## 3. Dùng ngôn ngữ mới trong giao diện

Trong callback chọn tiếng Pháp, gọi:

```dart
await CustomLanguage.setLocale(const Locale('fr', 'FR'));
```

Nếu tạo danh sách chọn ngôn ngữ, lấy các mục từ `TranslationService.supportedLocales` và truyền chính locale người dùng chọn vào `setLocale`. Hàm này lưu lựa chọn rồi cập nhật giao diện. Các màn hình tiếp tục dùng chung khóa, ví dụ `Text('connection.check'.tr)`.

## 4. Kiểm tra

Khởi động lại app sau khi sửa `catalog` (hot restart nếu đang phát triển). Chọn tiếng Pháp và kiểm tra nhãn `connection.check` hiển thị **Vérifier la connexion**. Đóng hẳn rồi mở lại app để xác nhận lựa chọn được giữ. Cuối cùng, chuyển về tiếng Việt và kiểm tra cùng nhãn hiển thị **Kiểm tra kết nối**.
