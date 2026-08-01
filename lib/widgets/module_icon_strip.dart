import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/models/module_kind.dart';

/// Horizontal module icons matching Auth0App checklist style.
/// Selected: yellow circle + black underlined label.
/// Unselected: dark icon + dark label.
class ModuleIconStrip extends StatefulWidget {
  const ModuleIconStrip({
    super.key,
    required this.modules,
    required this.selected,
    required this.onSelected,
  });

  final List<ModuleKind> modules;
  final ModuleKind selected;
  final ValueChanged<ModuleKind> onSelected;

  @override
  State<ModuleIconStrip> createState() => _ModuleIconStripState();
}

class _ModuleIconStripState extends State<ModuleIconStrip> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) return;
    final target = (_scrollController.offset + delta).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 78,
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: IconButton(
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: () => _scrollBy(-120),
              icon: const Icon(Icons.chevron_left, color: AppColors.brandBlack),
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(top: 4, bottom: 2),
              itemCount: widget.modules.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final kind = widget.modules[index];
                final selected = kind == widget.selected;
                return _ModuleIconItem(
                  kind: kind,
                  selected: selected,
                  onTap: () => widget.onSelected(kind),
                );
              },
            ),
          ),
          SizedBox(
            width: 36,
            child: IconButton(
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: () => _scrollBy(120),
              icon: const Icon(Icons.chevron_right, color: AppColors.brandBlack),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleIconItem extends StatelessWidget {
  const _ModuleIconItem({
    required this.kind,
    required this.selected,
    required this.onTap,
  });

  final ModuleKind kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconColor = AppColors.brandBlack;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 78,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: selected ? AppColors.brandYellow : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(kind.icon, color: iconColor, size: 24),
            ),
            const SizedBox(height: 4),
            Text(
              kind.shortName,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.iconLabelStyle(
                color: AppColors.brandBlue,
                selected: selected,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
