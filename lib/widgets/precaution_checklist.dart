import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/work_permit_constants.dart';
import 'package:insafehands/models/work_permit_form_state.dart';

/// Yes / No / N/A radio row for a single precaution item.
class PrecautionChecklist extends StatelessWidget {
  const PrecautionChecklist({
    super.key,
    required this.groups,
    required this.onChanged,
  });

  final List<PrecautionGroup> groups;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Select a work permit type to load precautions.',
          style: TextStyle(color: Colors.grey.shade700),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var gi = 0; gi < groups.length; gi++) ...[
          _SectionHeader(index: gi + 1, title: groups[gi].type),
          for (var ji = 0; ji < groups[gi].items.length; ji++)
            _PrecautionRow(
              label: WorkPermitConstants.romanNumeral(ji),
              text: groups[gi].items[ji].precautionName,
              value: groups[gi].items[ji].status,
              onChanged: (status) {
                groups[gi].items[ji].status = status;
                onChanged();
              },
            ),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.index, required this.title});

  final int index;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$index.',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.brandBlack,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.brandBlack,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrecautionRow extends StatelessWidget {
  const _PrecautionRow({
    required this.label,
    required this.text,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String text;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$label.',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(text)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _Choice(
                label: 'Yes',
                color: const Color(0xFF2E7D32),
                selected: value == 1,
                onTap: () => onChanged(1),
              ),
              _Choice(
                label: 'No',
                color: AppColors.danger,
                selected: value == 2,
                onTap: () => onChanged(2),
              ),
              _Choice(
                label: 'N/A',
                color: AppColors.brandBlack,
                selected: value == 0,
                onTap: () => onChanged(0),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
                color: selected ? color : Colors.transparent,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
