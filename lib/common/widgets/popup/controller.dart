part of "custom_popup.dart";

enum PopupPriority {
  low(1),
  normal(2),
  high(3);

  final int value;

  const PopupPriority(this.value);
}

class GlobalPopupController {
  GlobalPopupController._();

  static final instance = GlobalPopupController._();

  OverlayEntry? _entry;
  PopupPriority _currentPriority = PopupPriority.low;
  bool _isShowing = false;

  /// Hiển thị popup
  bool show({
    required BuildContext context,
    required WidgetBuilder builder,
    PopupPriority priority = PopupPriority.low,
    bool barrierDismissible = false,
    Color? colorOverlay,
  }) {
    // Ưu tiên overlay ngoài cùng của EasyLoading. Get.context có thể là
    // chính Navigator nên cần dùng overlay của nó khi không có lớp bọc.
    final overlay =
        Overlay.maybeOf(context, rootOverlay: true) ??
        Navigator.maybeOf(context, rootNavigator: true)?.overlay;
    if (overlay == null) return false;

    // Nếu đang có popup
    if (_isShowing) {
      // Popup mới ưu tiên thấp hơn → bỏ qua
      if (priority.value < _currentPriority.value) {
        return false;
      }
      // Popup mới >= → đóng popup cũ
      _removeInternal();
    }

    _currentPriority = priority;
    _isShowing = true;

    _entry = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            // Barrier
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: barrierDismissible ? dismiss : null,
                child: Container(color: colorOverlay ?? Colors.black12),
              ),
            ),

            // Popup content
            Center(child: builder(context)),
          ],
        );
      },
    );

    overlay.insert(_entry!);
    return true;
  }

  /// Đóng popup hiện tại
  void dismiss() {
    _removeInternal();
  }

  void _removeInternal() {
    _entry?.remove();
    _entry = null;
    _isShowing = false;
    _currentPriority = PopupPriority.low;
  }

  bool get isShowing => _isShowing;
}
