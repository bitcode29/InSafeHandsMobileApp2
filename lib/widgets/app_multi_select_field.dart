import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';

class AppSelectOption {
  const AppSelectOption({required this.id, required this.label});

  final String id;
  final String label;
}

class AppMultiSelectField extends StatelessWidget {
  const AppMultiSelectField({
    super.key,
    required this.label,
    required this.options,
    required this.selectedIds,
    required this.onChanged,
    this.required = false,
    this.placeholder = 'Select',
  });

  final String label;
  final List<AppSelectOption> options;
  final List<String> selectedIds;
  final ValueChanged<List<String>> onChanged;
  final bool required;
  final String placeholder;

  String get _summary {
    if (selectedIds.isEmpty) return placeholder;
    final labels = options
        .where((o) => selectedIds.contains(o.id))
        .map((o) => o.label)
        .toList();
    if (labels.length <= 2) return labels.join(', ');
    return '${labels.take(2).join(', ')} +${labels.length - 2}';
  }

  Future<void> _openPicker(BuildContext context) async {
    final draft = Set<String>.from(selectedIds);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 12,
                  bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      label,
                      style: AppTypography.cardTitleStyle(
                        color: AppColors.brandBlue,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: options.map((option) {
                          final checked = draft.contains(option.id);
                          return CheckboxListTile(
                            value: checked,
                            activeColor: AppColors.brandBlue,
                            title: Text(option.label),
                            onChanged: (value) {
                              setModalState(() {
                                if (value == true) {
                                  draft.add(option.id);
                                } else {
                                  draft.remove(option.id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () {
                              onChanged(draft.toList());
                              Navigator.pop(context);
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.brandBlue,
                            ),
                            child: const Text('Apply'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: AppTypography.labelStyle(
              color: AppColors.brandBlue,
              weight: FontWeight.w700,
            ),
            children: [
              TextSpan(text: label),
              if (required)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.danger),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: AppFieldDecorations.selectBox(),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _openPicker(context),
              borderRadius: BorderRadius.circular(AppFieldDecorations.fieldRadius),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _summary,
                        style: AppTypography.bodyStyle(
                          color: selectedIds.isEmpty
                              ? Colors.grey.shade600
                              : AppColors.brandBlack,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.expand_more_rounded,
                      color: AppColors.brandBlue,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
