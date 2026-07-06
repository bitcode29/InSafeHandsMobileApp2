import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';

/// MobileWeb-style 4-step progress indicator.
class WorkPermitStepper extends StatelessWidget {
  const WorkPermitStepper({
    super.key,
    required this.currentStep,
    this.totalSteps = 4,
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Row(
        children: List.generate(totalSteps * 2 - 1, (index) {
          if (index.isOdd) {
            final stepBefore = (index ~/ 2) + 1;
            final completed = currentStep > stepBefore;
            return Expanded(
              child: Container(
                height: 3,
                color: completed ? AppColors.brandBlack : Colors.grey.shade300,
              ),
            );
          }

          final step = (index ~/ 2) + 1;
          final isActive = currentStep == step;
          final isCompleted = currentStep > step;

          return _StepCircle(
            step: step,
            isActive: isActive,
            isCompleted: isCompleted,
          );
        }),
      ),
    );
  }
}

class _StepCircle extends StatelessWidget {
  const _StepCircle({
    required this.step,
    required this.isActive,
    required this.isCompleted,
  });

  final int step;
  final bool isActive;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final fill = isCompleted
        ? AppColors.brandBlack
        : isActive
            ? Colors.white
            : Colors.grey.shade200;
    final border = isActive || isCompleted
        ? AppColors.brandBlack
        : Colors.grey.shade400;

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(color: border, width: 2),
      ),
      alignment: Alignment.center,
      child: isCompleted
          ? const Icon(Icons.check, size: 18, color: Colors.white)
          : Text(
              '$step',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: isActive ? AppColors.brandBlack : Colors.grey.shade600,
              ),
            ),
    );
  }
}
