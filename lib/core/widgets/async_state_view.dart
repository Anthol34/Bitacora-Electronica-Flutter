import 'package:flutter/material.dart';

/// Vista unificada para estados asíncronos de red y datos:
/// - **Carga** (`isLoading && isEmpty`)
/// - **Error** con botón **Reintentar**
/// - **Vacío** con botón **Actualizar**
/// - **Datos** envueltos en [RefreshIndicator]
class AsyncStateView extends StatelessWidget {
  const AsyncStateView({
    super.key,
    required this.isLoading,
    required this.isEmpty,
    required this.errorMessage,
    required this.onRetry,
    required this.child,
    this.onRefresh,
    this.loadingMessage = 'Cargando información...',
    this.emptyTitle = 'Sin registros disponibles',
    this.emptyMessage = 'Aún no hay elementos para mostrar.',
    this.emptyIcon = Icons.inbox_outlined,
    this.retryLabel = 'Reintentar',
    this.refreshLabel = 'Actualizar',
    this.emptyAction,
    this.enableRefresh = true,
  });

  final bool isLoading;
  final bool isEmpty;
  final String? errorMessage;
  final Future<void> Function() onRetry;
  final Future<void> Function()? onRefresh;
  final Widget child;
  final String loadingMessage;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;
  final String retryLabel;
  final String refreshLabel;
  final Widget? emptyAction;
  final bool enableRefresh;

  bool get _hasError =>
      errorMessage != null && errorMessage!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final Future<void> Function() refreshCallback = onRefresh ?? onRetry;

    if (isLoading && isEmpty) {
      return _LoadingState(message: loadingMessage);
    }

    if (_hasError && isEmpty) {
      return _ErrorState(
        message: errorMessage!,
        retryLabel: retryLabel,
        onRetry: onRetry,
      );
    }

    if (isEmpty) {
      return _EmptyState(
        icon: emptyIcon,
        title: emptyTitle,
        message: emptyMessage,
        refreshLabel: refreshLabel,
        onRefresh: refreshCallback,
        extraAction: emptyAction,
      );
    }

    final Widget content = enableRefresh
        ? RefreshIndicator(onRefresh: refreshCallback, child: child)
        : child;

    if (!isLoading && !_hasError) {
      return content;
    }

    return Column(
      children: [
        if (isLoading)
          Semantics(
            liveRegion: true,
            label: loadingMessage,
            child: const LinearProgressIndicator(),
          ),
        if (_hasError)
          _InlineErrorBanner(
            message: errorMessage!,
            retryLabel: retryLabel,
            onRetry: onRetry,
          ),
        Expanded(child: content),
      ],
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Semantics(
        liveRegion: true,
        label: message,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 56,
                color: colorScheme.error,
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  'No se pudo cargar la información',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Tooltip(
                message: 'Volver a intentar la carga desde el servidor',
                child: FilledButton.icon(
                  onPressed: () => onRetry(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(retryLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    required this.refreshLabel,
    required this.onRefresh,
    this.extraAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String refreshLabel;
  final Future<void> Function() onRefresh;
  final Widget? extraAction;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: colorScheme.primary),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  Tooltip(
                    message: 'Actualizar listado desde el servidor',
                    child: OutlinedButton.icon(
                      onPressed: () => onRefresh(),
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(refreshLabel),
                    ),
                  ),
                  ?extraAction,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Semantics(
      liveRegion: true,
      child: Material(
        color: colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: colorScheme.onErrorContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => onRetry(),
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.onErrorContainer,
                ),
                child: Text(retryLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
