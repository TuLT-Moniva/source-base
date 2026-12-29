import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

part 'controller.dart';

class CustomPopup {
  static Future<void> onlyText({
    required String title,
    required String message,
    required String titleButton,
    Function()? onTap,
    PopupPriority priority = PopupPriority.low,
    bool barrierDismissible = false,
    bool autoHidePopupWhenTap = true,
  }) async {
    final context = Get.context;
    if (context == null || !context.mounted) return;

    final popup = GlobalPopupController.instance;
    popup.show(
      context: context,
      priority: priority,
      barrierDismissible: barrierDismissible,
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        final content = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            if (message.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            ],
          ],
        );

        return SafeArea(
          child: Dialog(
            constraints: const BoxConstraints(maxWidth: 360),
            insetPadding: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      primary: false,
                      child: content,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () {
                      // Đóng trước để không vô tình đóng popup mới do onTap mở.
                      if (autoHidePopupWhenTap) popup.dismiss();
                      onTap?.call();
                    },
                    child: Text(titleButton),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
