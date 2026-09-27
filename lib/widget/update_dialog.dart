import 'package:flutter/material.dart';
import 'package:e_akshar/services/update_service.dart';

class UpdateDialog extends StatefulWidget {
  final UpdateInfo updateInfo;
  const UpdateDialog({super.key, required this.updateInfo});

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _isAlreadyDownloaded = false;
  String? _existingFilePath;

  @override
  void initState() {
    super.initState();
    _checkExistingDownload();
  }

  Future<void> _checkExistingDownload() async {
    final path = await UpdateService.getExistingDownloadedFilePath(widget.updateInfo);
    if (mounted && path != null) {
      setState(() {
        _isAlreadyDownloaded = true;
        _existingFilePath = path;
      });
    }
  }

  void _handleUpdate() {
    UpdateService.startUpdateInBackground(widget.updateInfo);
  }

  Future<void> _handleInstall() async {
    final path = _existingFilePath ??
        await UpdateService.getExistingDownloadedFilePath(widget.updateInfo);
    if (path != null) {
      await UpdateService.installUpdate(path);
    } else {
      UpdateService.startUpdateInBackground(widget.updateInfo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      backgroundColor: theme.cardColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: ValueListenableBuilder<bool>(
            valueListenable: UpdateService.isDownloading,
            builder: (context, isDownloading, child) {
              if (!isDownloading && !_isAlreadyDownloaded) {
                _checkExistingDownload();
              }

              return ValueListenableBuilder<double>(
                valueListenable: UpdateService.downloadProgress,
                builder: (context, progress, child) {
                  final percentInt = (progress * 100).clamp(0, 100).toInt();

                  String titleText = 'Update available';
                  String subtitleText = 'A new version is ready to install.';

                  if (isDownloading) {
                    titleText = 'Downloading update';
                    subtitleText =
                        'Downloading in background. You can close this dialog anytime.';
                  } else if (_isAlreadyDownloaded || progress >= 1.0) {
                    titleText = 'Update ready to install';
                    subtitleText =
                        'The update file is ready. Tap install now to apply changes.';
                  }

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header with icon
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _isAlreadyDownloaded || progress >= 1.0
                                  ? Icons.system_update_rounded
                                  : Icons.downloading_sharp,
                              color: theme.iconTheme.color?.withValues(alpha: 0.9),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  titleText,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  subtitleText,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 25),

                      // Version info card
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Current',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "v${widget.updateInfo.currentVersion}",
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Latest',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "v${widget.updateInfo.latestVersion}",
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Progress section
                      if (isDownloading) ...[
                        const SizedBox(height: 25),
                        LinearProgressIndicator(
                          value: progress == 0.0 ? null : progress,
                          color: theme.colorScheme.primary,
                          backgroundColor: theme.colorScheme.secondary.withValues(alpha: 0.2),
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Downloading update…',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.7),
                              ),
                            ),
                            Text(
                              '$percentInt%',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 25),

                      // Actions: Later button + Update/Install button
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Later'),
                          ),
                          if (!isDownloading) ...[
                            if (_isAlreadyDownloaded || progress >= 1.0)
                              FilledButton.icon(
                                onPressed: _handleInstall,
                                icon: const Icon(Icons.system_update_rounded, size: 18),
                                label: const Text('Install now'),
                              )
                            else
                              FilledButton.icon(
                                onPressed: _handleUpdate,
                                icon: const Icon(Icons.download_rounded, size: 18),
                                label: const Text('Update now'),
                              ),
                          ],
                        ],
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}