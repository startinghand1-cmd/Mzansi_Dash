import 'package:project/app/routes.dart';
import 'package:project/cubit/auth/authCubit.dart';
import 'package:project/cubit/auth/deleteMyAccountCubit.dart';
import 'package:project/cubit/favourite/favouriteProductsCubit.dart';
import 'package:project/cubit/favourite/favouriteRestaurantCubit.dart';
import 'package:project/cubit/systemConfig/systemConfigCubit.dart';
import 'package:project/data/repositories/auth/authRepository.dart';
import 'package:project/ui/styles/color.dart';
import 'package:project/ui/styles/design.dart';
import 'package:project/ui/widgets/smallButtomContainer.dart';
import 'package:project/utils/labelKeys.dart';
import 'package:project/utils/constants.dart';
import 'package:project/utils/uiUtils.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CustomDialog extends StatefulWidget {
  final String title, subtitle, from;
  final double? width, height;
  const CustomDialog({
    Key? key,
    required this.width,
    required this.height,
    required this.title,
    required this.subtitle,
    required this.from,
  }) : super(key: key);

  @override
  _CustomDialogState createState() => _CustomDialogState();
}

class _CustomDialogState extends State<CustomDialog> {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: DesignConfig.setRounded(25.0),
      backgroundColor: Colors.transparent,
      child: contentBox(context),
    );
  }

  contentBox(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: widget.height! / 18.0),
      decoration: DesignConfig.boxDecorationContainer(
        Theme.of(context).colorScheme.onSurface,
        10.0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            alignment: Alignment.centerLeft,
            padding: EdgeInsetsDirectional.only(start: widget.width! / 20.0),
            decoration: DesignConfig.boxDecorationContainerHalf(
              Theme.of(context).colorScheme.onSecondary,
            ),
            height: widget.height! / 15.0,
            width: widget.width!,
            child: Text(
              widget.from == UiUtils.getTranslatedLabel(context, deleteLabel)
                  ? UiUtils.getTranslatedLabel(context, deleteAccountLabel)
                  : UiUtils.getTranslatedLabel(context, logoutLabel),
              style: const TextStyle(
                color: white,
                fontWeight: FontWeight.w400,
                fontStyle: FontStyle.normal,
                fontSize: 14.0,
              ),
              textAlign: TextAlign.left,
            ),
          ),
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: widget.width! / 40.0,
              top: widget.height! / 40.0,
              end: widget.width! / 40.0,
            ),
            child: Text(
              widget.subtitle,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.normal,
              ),
            ),
          ),
          SizedBox(height: widget.height! / 40.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SmallButtonContainer(
                color: Theme.of(context).colorScheme.onSurface,
                height: widget.height,
                width: widget.width,
                text: UiUtils.getTranslatedLabel(context, cancelLabel),
                start: 0,
                end: 0,
                bottom: widget.height! / 60.0,
                top: widget.height! / 99.0,
                radius: 5.0,
                status: false,
                borderColor: Theme.of(context).colorScheme.onSurface,
                textColor: Theme.of(context).colorScheme.onSecondary,
                onTap: () {
                  Navigator.of(context, rootNavigator: true).pop(true);
                },
              ),
              widget.from == UiUtils.getTranslatedLabel(context, logoutLabel)
                  ? SmallButtonContainer(
                    color: Theme.of(context).colorScheme.primary,
                    height: widget.height,
                    width: widget.width,
                    text: UiUtils.getTranslatedLabel(context, logoutLabel),
                    start: 0,
                    end: widget.width! / 20.0,
                    bottom: widget.height! / 60.0,
                    top: widget.height! / 99.0,
                    radius: 5.0,
                    status: false,
                    borderColor: Theme.of(context).colorScheme.primary,
                    textColor: white,
                    onTap: () async {
                      // Get userId and auth type before popping dialog
                      final userId = context.read<AuthCubit>().getId();
                      final authType = context.read<AuthCubit>().getType();

                      clearOffLineCart(context);

                      // Update FCM ID to empty string before logout
                      try {
                        await AuthRepository().updateFcmId(
                          userId: userId,
                          fcmId: "-",
                        );
                        print("FCM ID cleared successfully");
                      } catch (e) {
                        // Ignore the error and continue with logout
                        // The API call was successful (200), just empty response
                        print(
                          "FCM ID update completed (response may be empty): $e",
                        );
                      }

                      // Reset favorite cubits to clear favorite state
                      context.read<FavoriteRestaurantsCubit>().resetState();
                      context.read<FavoriteProductsCubit>().resetState();

                      Navigator.of(context, rootNavigator: true).pop(true);

                      if (authType == "google") {
                        context.read<AuthCubit>().signOut(AuthProviders.google);
                      } else if (authType == "facebook") {
                        context.read<AuthCubit>().signOut(
                          AuthProviders.facebook,
                        );
                      } else {
                        context.read<AuthCubit>().signOut(AuthProviders.apple);
                      }
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        Routes.login,
                        (Route<dynamic> route) => false,
                        arguments: {'from': 'logout'},
                      );
                    },
                  )
                  : BlocConsumer<DeleteMyAccountCubit, DeleteMyAccountState>(
                    bloc: context.read<DeleteMyAccountCubit>(),
                    listener: (context, state) {
                      if (state is DeleteMyAccountFailure) {
                        if (state.errorStatusCode.toString() == "102") {
                          reLogin(context);
                          return;
                        }

                        Navigator.of(context, rootNavigator: true).pop(true);
                        UiUtils.setSnackBar(
                          UiUtils.getTranslatedLabel(
                            context,
                            deleteAccountLabel,
                          ),
                          state.errorMessage,
                          context,
                          false,
                          type: "2",
                        );
                      } else if (state is DeleteMyAccountSuccess) {
                        // Backend account deleted, now try to delete Firebase account as cleanup
                        if (context
                                .read<SystemConfigCubit>()
                                .getAuthenticationMethod() ==
                            "0") {
                          try {
                            FirebaseAuth.instance.currentUser?.delete();
                          } catch (_) {
                            // Firebase deletion failed (e.g. requires-recent-login)
                            // This is fine — backend account is already deleted
                          }
                        }

                        clearOffLineCart(context);

                        // Reset favorite cubits to clear favorite state
                        context.read<FavoriteRestaurantsCubit>().resetState();
                        context.read<FavoriteProductsCubit>().resetState();

                        Navigator.of(context, rootNavigator: true).pop(true);
                        if (context.read<AuthCubit>().getType() == "google") {
                          context.read<AuthCubit>().signOut(
                            AuthProviders.google,
                          );
                        } else if (context.read<AuthCubit>().getType() ==
                            "facebook") {
                          context.read<AuthCubit>().signOut(
                            AuthProviders.facebook,
                          );
                        } else {
                          context.read<AuthCubit>().signOut(
                            AuthProviders.apple,
                          );
                        }
                        Navigator.of(context).pushNamedAndRemoveUntil(
                          Routes.login,
                          (Route<dynamic> route) => false,
                          arguments: {'from': 'delete'},
                        );
                      }
                    },
                    builder: (context, state) {
                      return SmallButtonContainer(
                        color: Theme.of(context).colorScheme.error,
                        height: widget.height,
                        width: widget.width,
                        text: UiUtils.getTranslatedLabel(context, deleteLabel),
                        start: 0,
                        end: widget.width! / 20.0,
                        bottom: widget.height! / 60.0,
                        top: widget.height! / 99.0,
                        radius: 5.0,
                        status: state is DeleteMyAccountProgress,
                        borderColor: Theme.of(context).colorScheme.error,
                        textColor: white,
                        onTap: () {
                          if (state is DeleteMyAccountProgress) {
                            return;
                          }
                          context.read<DeleteMyAccountCubit>().deleteMyAccount(
                            userId: context.read<AuthCubit>().getId(),
                          );
                        },
                      );
                    },
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
