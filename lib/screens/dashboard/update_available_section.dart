part of 'dashboard_tab.dart';

/// Shown above "Stato impianto" when a newer release is available.
class _UpdateAvailableSection extends StatefulWidget {
  final AppStateProvider provider;

  const _UpdateAvailableSection({required this.provider});

  @override
  State<_UpdateAvailableSection> createState() =>
      _UpdateAvailableSectionState();
}

class _UpdateAvailableSectionState extends State<_UpdateAvailableSection> {
  bool _busy = false;

  Future<void> _start() async {
    setState(() => _busy = true);
    try {
      await SettingsTab.startUpdate(context, widget.provider);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final expressive = context.expressive;
    final isCompact = MediaQuery.sizeOf(context).width < 600;
    final version = widget.provider.updateInfo?.latestVersion ?? '';

    final button = FilledButton.icon(
      onPressed: _busy ? null : _start,
      icon: _busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.download_rounded, size: 18),
      label: Text(l10n.updatesDownloadAndInstall),
    );

    final message = Row(
      children: [
        Icon(Icons.system_update_rounded, size: 20, color: scheme.primary),
        const SizedBox(width: AppTheme.spacingS),
        Expanded(
          child: Text(
            l10n.updatesBannerAvailable(version),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    return AppCard(
      borderRadius: expressive.cornerLarge,
      backgroundColor: scheme.primaryContainer.withValues(alpha: 0.6),
      padding:
          EdgeInsets.all(isCompact ? AppTheme.spacingM : AppTheme.spacingL),
      child: isCompact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                message,
                const SizedBox(height: AppTheme.spacingM),
                button,
              ],
            )
          : Row(
              children: [
                Expanded(child: message),
                const SizedBox(width: AppTheme.spacingM),
                button,
              ],
            ),
    );
  }
}
