import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/utils/project_users.dart';

/// Read-only attachment preview — shows image (base64 or URL) or "No attachment".
class AttachmentPreview extends StatelessWidget {
  const AttachmentPreview({
    super.key,
    required this.label,
    this.data,
    this.height = 160,
    this.emptyText = 'No attachment',
  });

  final String label;
  final String? data;
  final double height;
  final String emptyText;

  static bool hasData(String? value) => AttachmentMedia.hasData(value);

  static bool isNetworkUrl(String? value) => AttachmentMedia.isNetworkUrl(value);

  static String? resolveValue(dynamic raw) => AttachmentMedia.resolveValue(raw);

  static String? firstFrom(Map<String, dynamic> item, List<String> keys) =>
      AttachmentMedia.firstFrom(item, keys);

  static const permitAttachmentKeys = [
    'seImage',
    'issuedImage',
    'issuedImages',
    'attach',
    'images',
  ];

  @override
  Widget build(BuildContext context) {
    final source = AttachmentMedia.resolveValue(data);
    final hasSource = AttachmentMedia.hasData(source);
    final network = AttachmentMedia.isNetworkUrl(source);
    final bytes = network ? null : Base64Image.decode(source);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.trim().isNotEmpty) ...[
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.brandBlue,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.brandBlue.withValues(alpha: 0.08),
            ),
          ),
          child: !hasSource
              ? _unavailable()
              : network
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        source!,
                        height: height,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder: (_, error, stackTrace) => _unavailable(),
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return SizedBox(
                            height: height,
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        },
                      ),
                    )
                  : bytes == null
                      ? _unavailable()
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            Uint8List.fromList(bytes),
                            height: height,
                            width: double.infinity,
                            fit: BoxFit.contain,
                            errorBuilder: (_, error, stackTrace) =>
                                _unavailable(),
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _unavailable() {
    return SizedBox(
      height: height,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 36,
              color: Colors.grey.shade500,
            ),
            const SizedBox(height: 8),
            Text(
              emptyText,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
