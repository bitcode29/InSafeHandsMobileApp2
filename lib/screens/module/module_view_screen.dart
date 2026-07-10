import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/project_users.dart';

/// Read-only submission detail — matches MobileWeb view screens.
class ModuleViewScreen extends StatefulWidget {
  const ModuleViewScreen({
    super.key,
    required this.kind,
    required this.recordId,
    this.initialItem,
  });

  final ModuleKind kind;
  final int recordId;
  final Map<String, dynamic>? initialItem;

  @override
  State<ModuleViewScreen> createState() => _ModuleViewScreenState();
}

class _ModuleViewScreenState extends State<ModuleViewScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _item;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (widget.recordId <= 0) {
      setState(() {
        _loading = false;
        _error = 'Invalid record';
      });
      return;
    }

    if (!widget.kind.fetchRecordOnOpen &&
        widget.initialItem != null &&
        widget.initialItem!['id'] != null) {
      setState(() {
        _item = widget.initialItem;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result =
          await _api.getModuleById(widget.kind.getByIdPath(widget.recordId));
      if (!mounted) return;

      if (result.isSuccess && result.data != null) {
        setState(() {
          _item = result.data;
          _loading = false;
        });
      } else {
        setState(() {
          _loading = false;
          _error = result.message ?? 'Unable to load record';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unable to load record';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 12),
            decoration: BoxDecoration(
              color: AppColors.brandYellow,
              boxShadow: [
                BoxShadow(
                  color: AppColors.brandBlue.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => context.go(kind.postSaveRoute),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.brandBlue,
                  ),
                ),
                Expanded(
                  child: Text(
                    'View ${kind.title}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppColors.brandBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppColors.brandBlue),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.brandBlue.withValues(alpha: 0.08),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: AppColors.softYellow,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        kind.icon,
                                        color: AppColors.brandBlue,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        kind.title,
                                        style: AppTypography.cardTitleStyle(
                                          color: AppColors.brandBlack,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                ...kind.viewDetailFields(_item!).map(
                                  (field) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          field.key,
                                          style: AppTypography.captionStyle(
                                            color: Colors.grey.shade600,
                                          ).copyWith(fontWeight: FontWeight.w700),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          field.value,
                                          style: AppTypography.labelStyle(
                                            color: AppColors.brandBlack,
                                            weight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (kind.usesEditViewHistoryAction) ...[
                                  const SizedBox(height: 8),
                                  _mediaBlock(
                                    'Attachment',
                                    _item!['issuedImage']?.toString(),
                                  ),
                                  const SizedBox(height: 12),
                                  _mediaBlock(
                                    'Signature',
                                    (_item!['issuedSignature'] ??
                                            _item!['signature'])
                                        ?.toString(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _mediaBlock(String title, String? data) {
    final bytes = Base64Image.decode(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.captionStyle(color: Colors.grey.shade600)
              .copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(12),
          ),
          child: bytes == null
              ? Text(
                  'No $title',
                  style: TextStyle(color: Colors.grey.shade700),
                )
              : Image.memory(
                  Uint8List.fromList(bytes),
                  height: 120,
                  fit: BoxFit.contain,
                ),
        ),
      ],
    );
  }
}
