import 'package:material_ui/material_ui.dart';

import '../service/lang/translation_service.dart';

enum UiState { loading, success, empty, error, offline }

/// Renders one state at a time. The caller owns data and retry transitions.
class CommonUiState extends StatelessWidget {
  const CommonUiState({
    super.key,
    required this.state,
    required this.builder,
    this.emptyTitle,
    this.emptyMessage,
    this.errorMessage,
    this.onRetry,
  });

  final UiState state;
  final WidgetBuilder builder;
  final String? emptyTitle;
  final String? emptyMessage;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.maybeLocaleOf(context);
    String label(String key) => TranslationService.translate(locale, key);

    return switch (state) {
      UiState.success => builder(context),
      UiState.loading => _panel(
        theme,
        leading: const CircularProgressIndicator(),
        title: label('state.loading'),
      ),
      UiState.empty => _panel(
        theme,
        leading: Icon(
          Icons.inbox_outlined,
          size: 40,
          color: colors.onSurfaceVariant,
        ),
        title: emptyTitle ?? label('state.empty'),
        message: emptyMessage,
      ),
      UiState.error => _panel(
        theme,
        leading: Icon(Icons.error_outline, size: 40, color: colors.error),
        title: label('state.error'),
        message: errorMessage,
        retryLabel: label('state.retry'),
      ),
      UiState.offline => _panel(
        theme,
        leading: Icon(Icons.wifi_off_rounded, size: 40, color: colors.primary),
        title: label('state.offline'),
        message: label('state.checkNetwork'),
        retryLabel: label('state.retry'),
      ),
    };
  }

  Widget _panel(
    ThemeData theme, {
    required Widget leading,
    required String title,
    String? message,
    String? retryLabel,
  }) {
    return Center(
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading,
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (message != null && message.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (retryLabel != null && onRetry != null) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: Text(retryLabel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
