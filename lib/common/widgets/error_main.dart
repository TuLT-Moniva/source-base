import 'package:material_ui/material_ui.dart';

import '../service/lang/translation_service.dart';

class ErrorMainWidget extends StatelessWidget {
  const ErrorMainWidget({super.key, this.onReturnHome});

  final VoidCallback? onReturnHome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.maybeLocaleOf(context);
    String label(String key) => TranslationService.translate(locale, key);

    // An error can replace a widget above the app's Directionality.
    return Directionality(
      textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      child: Material(
        color: colors.surface,
        child: Center(
          child: SingleChildScrollView(
            primary: false,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Icon(
                          Icons.layers_clear_outlined,
                          color: colors.onSurfaceVariant,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Semantics(
                      header: true,
                      child: Text(
                        label('error.title'),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label(
                        onReturnHome == null
                            ? 'error.restart'
                            : 'error.recover',
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    if (onReturnHome != null) ...[
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: onReturnHome,
                        child: Text(label('error.home')),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
