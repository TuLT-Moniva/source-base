import 'package:material_ui/material_ui.dart';

/// Dùng chung cho mọi cảnh báo, không tiết lộ chi tiết kiểm tra bảo mật.
class SecurityAccessDenied extends StatelessWidget {
  const SecurityAccessDenied({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final english = Localizations.localeOf(context).languageCode == 'en';

    return Material(
      color: colors.surface,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.errorContainer.withValues(alpha: 0.32),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: CircleAvatar(
                        radius: 38,
                        backgroundColor: colors.errorContainer,
                        child: Icon(
                          Icons.shield_outlined,
                          color: colors.onErrorContainer,
                          size: 44,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Semantics(
                    header: true,
                    child: Text(
                      english ? 'Access restricted' : 'Truy cập bị hạn chế',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    english
                        ? 'For security reasons, this device is not allowed to access the app.'
                        : 'Vì lý do bảo mật, thiết bị này không được phép truy cập ứng dụng.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
