import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/cubit/systemConfig/systemConfigCubit.dart';
import 'package:project/data/model/additionalCharges.dart';
import 'package:project/utils/labelKeys.dart';
import 'package:project/utils/uiUtils.dart';

class AdditionalChargeRow extends StatelessWidget {
  final AdditionalCharges charge;

  const AdditionalChargeRow({Key? key, required this.charge}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              charge.chargesName ?? '',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w400,
                fontStyle: FontStyle.normal,
              ),
            ),
            if (!charge.isChargeRefundable)
              Tooltip(
                message: UiUtils.getTranslatedLabel(context, nonRefundableChargeLabel),
                margin: const EdgeInsets.symmetric(horizontal: 16),
                showDuration: const Duration(seconds: 3),
                triggerMode: TooltipTriggerMode.tap,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.info_outline,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSecondary,
                  ),
                ),
              ),
          ],
        ),
        const Spacer(),
        Text(
          context.read<SystemConfigCubit>().getCurrency() +
              (double.tryParse(charge.chargesAmount?.toString() ?? '0') ?? 0).toStringAsFixed(2),
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 12,
            fontWeight: FontWeight.w400,
            fontStyle: FontStyle.normal,
          ),
        ),
      ],
    );
  }
}
