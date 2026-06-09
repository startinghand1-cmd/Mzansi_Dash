import 'package:project/app/appLocalization.dart';
import 'package:project/ui/styles/color.dart';
import 'package:project/ui/widgets/restaurantReplaceDialog.dart';
import 'package:flutter/material.dart';

class UiUtils {
  static void setSnackBar(
    String title,
    String msg,
    BuildContext context,
    bool showAction, {
    Function? onPressedAction,
    Duration? duration,
    required String type,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              textAlign: showAction ? TextAlign.start : TextAlign.start,
              style: const TextStyle(
                color: white,
                fontWeight: FontWeight.w700,
                fontSize: 14.0,
              ),
            ),
            const SizedBox(height: 5.0),
            Text(
              msg,
              textAlign: showAction ? TextAlign.start : TextAlign.start,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: white,
                fontSize: 12.0,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: duration ?? const Duration(seconds: 2),
        backgroundColor:
            type == "1"
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.error,
        action:
            showAction
                ? SnackBarAction(
                  label: "Retry",
                  onPressed: onPressedAction as void Function(),
                  textColor: white,
                )
                : null,
        elevation: 2.0,
      ),
    );
  }

  static Locale getLocaleFromLanguageCode(String languageCode) {
    List<String> result = languageCode.split("-");
    return result.length == 1
        ? Locale(result.first)
        : Locale(result.first, result.last);
  }

  static String getTranslatedLabel(BuildContext context, String labelKey) {
    return (AppLocalization.of(context)!.getTranslatedValues(labelKey) ??
            labelKey)
        .trim();
  }

  static String? validatePass(String value, String? msg1, String? msg2) {
    if (value.isEmpty) {
      return msg1;
    } else {
      if (value.length <= 5) {
        return msg2;
      } else {
        return null;
      }
    }
  }

  static Widget customColorFiltered(
    BuildContext context, {
    bool hideFilter = false,
    required Widget child,
    Color? hiddenFilterColor,
  }) {
    // hideFilter = false;
    Widget _buildFilter(Color color) {
      return Container(decoration: BoxDecoration(color: color));
    }

    return Stack(
      children: [
        child,
        if (!hideFilter) ...{
          _buildFilter(Colors.grey.withAlpha(200)),
        } else if (hiddenFilterColor != null) ...{
          _buildFilter(hiddenFilterColor),
        },
      ],
    );
  }

  static String? validateEmail(String value, String? msg1, String? msg2) {
    if (value.isEmpty) {
      return msg1;
    } else if (!RegExp(
      r"[a-z0-9!#$%&'*+/=?^_`{|}~-]+(?:\.[a-z0-9!#$%&'*+/=?^_`{|}~-]+)"
      r"*@(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+"
      r"[a-z0-9](?:[a-z0-9-]*[a-z0-9])?",
    ).hasMatch(value)) {
      return msg2;
    } else {
      return null;
    }
  }

  // Show restaurant replace dialog when user tries to add item from different restaurant
  static void showRestaurantReplaceDialog(
    BuildContext context, {
    required VoidCallback onContinue,
    VoidCallback? onCancel,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return RestaurantReplaceDialog(
          width: MediaQuery.of(context).size.width,
          height: MediaQuery.of(context).size.height,
          onContinue: onContinue,
          onCancel: onCancel,
        );
      },
    );
  }
}
