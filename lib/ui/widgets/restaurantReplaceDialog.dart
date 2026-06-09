import 'package:flutter/material.dart';
import 'package:project/ui/styles/design.dart';
import 'package:project/ui/widgets/smallButtomContainer.dart';
import 'package:project/utils/uiUtils.dart';
import 'package:project/utils/labelKeys.dart';

class RestaurantReplaceDialog extends StatelessWidget {
  final double? width, height;
  final VoidCallback onContinue;
  final VoidCallback? onCancel;

  const RestaurantReplaceDialog({
    Key? key,
    required this.width,
    required this.height,
    required this.onContinue,
    this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: DesignConfig.setRounded(25.0),
      backgroundColor: Colors.transparent,
      child: _buildContentBox(context),
    );
  }

  Widget _buildContentBox(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: height! / 18.0),
      decoration: DesignConfig.boxDecorationContainer(
        Theme.of(context).colorScheme.onSurface,
        10.0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // Header
          Container(
            alignment: Alignment.centerLeft,
            padding: EdgeInsetsDirectional.only(start: width! / 20.0),
            decoration: DesignConfig.boxDecorationContainerHalf(
              Theme.of(context).colorScheme.onSecondary,
            ),
            height: height! / 15.0,
            width: width!,
            child: Text(
              UiUtils.getTranslatedLabel(context, warningLabel),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w400,
                fontStyle: FontStyle.normal,
                fontSize: 14.0,
              ),
              textAlign: TextAlign.left,
            ),
          ),

          // Message
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: width! / 40.0,
              top: height! / 40.0,
              end: width! / 40.0,
            ),
            child: Text(
              UiUtils.getTranslatedLabel(
                context,
                differentRestaurantWarningLabel,
              ),
              textAlign: TextAlign.center,
              maxLines: 4,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.normal,
              ),
            ),
          ),

          SizedBox(height: height! / 40.0),

          // Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Cancel Button
              SmallButtonContainer(
                color: Theme.of(context).colorScheme.onSurface,
                height: height,
                width: width,
                text: UiUtils.getTranslatedLabel(context, cancelLabel),
                start: 0,
                end: 0,
                bottom: height! / 60.0,
                top: height! / 99.0,
                radius: 5.0,
                status: false,
                borderColor: Theme.of(context).colorScheme.onSurface,
                textColor: Theme.of(context).colorScheme.onSecondary,
                onTap: () {
                  Navigator.of(context, rootNavigator: true).pop();
                  if (onCancel != null) {
                    onCancel!();
                  }
                },
              ),

              // Continue Button
              SmallButtonContainer(
                color: Theme.of(context).colorScheme.primary,
                height: height,
                width: width,
                text: UiUtils.getTranslatedLabel(context, continueLabel),
                start: 0,
                end: width! / 20.0,
                bottom: height! / 60.0,
                top: height! / 99.0,
                radius: 5.0,
                status: false,
                borderColor: Theme.of(context).colorScheme.primary,
                textColor: Colors.white,
                onTap: () {
                  Navigator.of(context, rootNavigator: true).pop();
                  // Call the callback which will handle the async flow and closing
                  onContinue();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
