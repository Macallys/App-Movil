import 'package:flutter/material.dart';

import '../../../../core/l10n/app_language.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/exposure.dart';
import '../safety_labels.dart';

class ExposureListItem extends StatelessWidget {
  const ExposureListItem({required this.exposure, super.key});

  final Exposure exposure;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tx(context, 'Exposición ambiental', 'Environmental exposure'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              exposure.isOpen
                  ? tx(context, 'Riesgo en curso', 'Risk in progress')
                  : tx(context, 'Riesgo terminado', 'Risk ended'),
              style: TextStyle(
                color: exposure.isOpen ? AppColors.amber : AppColors.slate,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${tx(context, 'Inicio', 'Started')}: ${formatStatusDate(exposure.raisedAt)}',
            ),
            if (exposure.withdrawnAt != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${tx(context, 'Retiro', 'Cleared')}: ${formatStatusDate(exposure.withdrawnAt!)}',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
