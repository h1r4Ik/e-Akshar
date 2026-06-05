import 'package:flutter/material.dart';
import 'package:e_akshar/services/update_service.dart';
import 'package:e_akshar/widget/jumping_dots_loader.dart';

/// Dialog widget for displaying and handling update notifications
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
      // Download the update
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
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Download failed. Please try again.')),
          );
        }
        setState(() => _isDownloading = false);
        return;
      }

      // Close dialog
      if (mounted) Navigator.of(context).pop();

      // Install the update
      await UpdateService.installUpdate(filePath);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Update Available'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Version ${widget.updateInfo.latestVersion} is available',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Current: ${widget.updateInfo.currentVersion}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            if (_isDownloading) ...[
              LinearProgressIndicator(
                value: _downloadProgress,
                minHeight: 6,
              ),
              const SizedBox(height: 8),
              Text(
                '${(_downloadProgress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(fontSize: 12),
              ),
            ] else
              Text(
                widget.updateInfo.releaseNotes,
                style: const TextStyle(fontSize: 13),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              _isDownloading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isDownloading ? null : _handleUpdate,
          child: _isDownloading
                ? const JumpingDotsLoader(
                    dotSize: 8,
                    spacing: 5,
                    primaryColor: Color(0xFF2563EB),
                    secondaryColor: Color(0xFFF59E0B),
                  )
              : const Text('Update Now'),
        ),
      ],
    );
  }
}
