import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/widgets/app_snack.dart';

class AppSelectOption<T> {
  const AppSelectOption({required this.value, required this.label});

  final T value;
  final String label;
}

/// Full-width single-select field that opens a rich bottom-sheet picker.
class AppSelectField<T> extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.required = false,
    this.placeholder,
    this.enabled = true,
    this.searchable,
    this.valueLabel,
  });

  final String label;
  final List<AppSelectOption<T>> options;
  final T? value;
  final ValueChanged<T?> onChanged;
  final bool required;
  final String? placeholder;
  final bool enabled;
  final bool? searchable;
  /// Shown when [value] is set but not present in [options] (e.g. view/edit).
  final String? valueLabel;

  String get _placeholder => placeholder ?? 'Select $label';

  String get _summary {
    if (value != null) {
      for (final option in options) {
        if (option.value == value) return option.label;
      }
    }
    // Show persisted labels even when the matching option/id is missing
    // (common for edit forms where role id is UI-only on the server).
    final fallback = valueLabel?.trim();
    if (fallback != null && fallback.isNotEmpty) return fallback;
    return _placeholder;
  }

  bool get _isSearchable {
    if (searchable != null) return searchable!;
    if (options.length > 8) return true;
    return options.any((o) => o.label.length > 42);
  }

  Future<void> _openPicker(BuildContext context) async {
    if (!enabled) return;
    if (options.isEmpty) {
      AppSnack.error(
        context,
        'No $label options available for the selected project',
        title: 'Unavailable',
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        var query = '';
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.72;

        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = options.where((option) {
              if (query.trim().isEmpty) return true;
              return option.label
                  .toLowerCase()
                  .contains(query.trim().toLowerCase());
            }).toList();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 12,
                  bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
                ),
                child: SizedBox(
                  height: maxHeight,
                  width: double.infinity,
                  child: Column(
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
                        textAlign: TextAlign.center,
                        style: AppTypography.cardTitleStyle(
                          color: AppColors.brandBlue,
                        ),
                      ),
                      if (_isSearchable) ...[
                        const SizedBox(height: 12),
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Search...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            filled: true,
                            fillColor: AppColors.inputFill,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 0,
                            ),
                          ),
                          onChanged: (text) {
                            setModalState(() => query = text);
                          },
                        ),
                      ],
                      const SizedBox(height: 8),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                                child: Text(
                                  'No matches found',
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              )
                            : ListView.separated(
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) => Divider(
                                  height: 1,
                                  color: Colors.grey.shade200,
                                ),
                                itemBuilder: (context, index) {
                                  final option = filtered[index];
                                  final selected = option.value == value;
                                  return Material(
                                    color: selected
                                        ? AppColors.softYellow
                                            .withValues(alpha: 0.55)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () {
                                        onChanged(option.value);
                                        Navigator.pop(sheetContext);
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 14,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                option.label,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  height: 1.35,
                                                  fontWeight: selected
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                  color: AppColors.brandBlack,
                                                ),
                                              ),
                                            ),
                                            if (selected)
                                              const Padding(
                                                padding:
                                                    EdgeInsets.only(left: 8),
                                                child: Icon(
                                                  Icons.check_circle_rounded,
                                                  color: AppColors.brandBlue,
                                                  size: 22,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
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
    final hasValue = value != null &&
        (options.any((option) => option.value == value) ||
            (valueLabel?.trim().isNotEmpty ?? false));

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
          decoration: AppFieldDecorations.selectBox(enabled: enabled),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? () => _openPicker(context) : null,
              borderRadius: BorderRadius.circular(AppFieldDecorations.fieldRadius),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        _summary,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyStyle(
                          color: !enabled
                              ? Colors.grey.shade500
                              : hasValue
                                  ? AppColors.brandBlack
                                  : AppColors.brandBlack.withValues(alpha: 0.55),
                          weight: hasValue ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.expand_more_rounded,
                      color: enabled ? AppColors.brandBlue : Colors.grey.shade400,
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
