import 'package:flutter/material.dart';
import 'package:e_akshar/services/update_service.dart';
import 'package:e_akshar/widget/jumping_dots_loader.dart';
import 'package:e_akshar/widget/snackbar.dart';

class UpdateDialog extends StatefulWidget {
  final UpdateInfo updateInfo;
  const UpdateDialog({super.key, required this.updateInfo});

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _isDownloading = false;
  double _downloadProgress = 0.0;

  Future<void> _handleUpdate() async {
    setState(() => _isDownloading = true);

    try {
      final filePath = await UpdateService.downloadUpdate(
        widget.updateInfo.downloadUrl,
        (received, total) {
          setState(() {
            _downloadProgress = total > 0 ? received / total : 0.0;
          });
        },
      );

      if (filePath == null) {
        if (mounted) {
          CustomSnackBar.show(
            context,
            message: 'Download failed, please try again!',
            type: SnackBarType.error,
          );
        }
        setState(() => _isDownloading = false);
        return;
      }

      if (mounted) Navigator.of(context).pop();
      await UpdateService.installUpdate(filePath);
    } catch (e) {
      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'Error: $e',
          type: SnackBarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header with icon
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color:theme.colorScheme.secondary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.downloading_sharp,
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
                          'Update available',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.9)
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'A new version is ready to install.',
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
              if (_isDownloading) ...[
              const SizedBox(height: 25),
                LinearProgressIndicator(
                  value: _downloadProgress == 0.0
                      ? null // Indeterminate at start
                      : _downloadProgress,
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
                      '${(_downloadProgress * 100).clamp(0, 100).toStringAsFixed(0)}%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 25),

              // Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isDownloading
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Later'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _isDownloading ? null : _handleUpdate,
                    icon: _isDownloading
                        ? const SizedBox.shrink()
                        : const Icon(Icons.download_rounded, size: 18),
                    label: _isDownloading
                        ? const JumpingDotsLoader(
                            dotSize: 6,
                            spacing: 4,
                            primaryColor: Color.fromARGB(255, 255, 255, 255),
                            secondaryColor: Color.fromARGB(255, 255, 255, 255),
                          )
                        : const Text('Update now'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}