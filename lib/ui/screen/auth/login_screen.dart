import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'dart:math';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:project/app/routes.dart';
import 'package:project/cubit/auth/authCubit.dart';
import 'package:project/cubit/auth/referAndEarnCubit.dart';
import 'package:project/cubit/auth/socialSignUpCubit.dart';
import 'package:project/cubit/auth/verifyUserCubit.dart';
import 'package:project/cubit/cart/manageCartCubit.dart';
import 'package:project/cubit/favourite/favouriteProductsCubit.dart';
import 'package:project/cubit/favourite/favouriteRestaurantCubit.dart';
import 'package:project/cubit/settings/settingsCubit.dart';
import 'package:project/cubit/systemConfig/systemConfigCubit.dart';
import 'package:project/ui/screen/auth/otp_verify_screen.dart';
import 'package:project/ui/screen/settings/no_internet_screen.dart';
import 'package:project/ui/screen/settings/no_location_screen.dart';
// import 'package:project/ui/widgets/buttomContainer.dart';
// import 'package:project/ui/widgets/buttomWithImageContainer.dart';
import 'package:project/ui/widgets/keyboardOverlay.dart';
import 'package:project/ui/widgets/locationDialog.dart';
import 'package:project/utils/SqliteData.dart';
import 'package:project/utils/apiBodyParameterLabels.dart';
import 'package:project/utils/constants.dart';
import 'package:project/utils/labelKeys.dart';
import 'package:project/utils/getLocationByLatLong.dart';
import 'package:project/utils/uiUtils.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:project/ui/styles/color.dart';
import 'package:project/ui/styles/design.dart';

import 'package:geolocator/geolocator.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:location_geocoder/location_geocoder.dart';
import 'package:lottie/lottie.dart';
import 'package:project/utils/internetConnectivity.dart';
import 'dart:ui' as ui;

class LoginScreen extends StatefulWidget {
  final String? from;
  const LoginScreen({Key? key, this.from}) : super(key: key);

  @override
  LoginScreenState createState() => LoginScreenState();
  static Route<LoginScreen> route(RouteSettings routeSettings) {
    Map arguments = routeSettings.arguments as Map;
    return CupertinoPageRoute(
      builder: (_) => LoginScreen(from: arguments['from'] as String),
    );
  }
}

class LoginScreenState extends State<LoginScreen> {
  GlobalKey<ScaffoldState>? scaffoldKey;
  late double width, height;
  TextEditingController phoneNumberController = TextEditingController(text: "");
  TextEditingController passwordController = TextEditingController(text: "");
  String? countryCode = defaulCountryCode;
  FocusNode numberFocusNode = FocusNode();
  FocusNode numberFocusNodeAndroid = FocusNode();
  bool obscure = true,
      status = false,
      iAccept = Platform.isAndroid ? false : true,
      skipStatus = false,
      loginStatus = false;
  List<ConnectivityResult> _connectionStatus = [ConnectivityResult.none];
  final Connectivity _connectivity = Connectivity();
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  var db = DatabaseHelper();
  Random rnd = Random();
  var geolocation = GetLocationByLatLong('');
  String getRandomString(int length) => String.fromCharCodes(
    Iterable.generate(
      length,
      (_) => chars.codeUnitAt(rnd.nextInt(chars.length)),
    ),
  );
  String referCode = "", socialLoginType = "";
  late LocatitonGeocoder geocoder;

  @override
  void setState(VoidCallback fn) {
    if (mounted) super.setState(fn);
  }

  @override
  void initState() {
    super.initState();
    CheckInternet.initConnectivity().then((List<ConnectivityResult> results) {
      if (results.isNotEmpty) {
        setState(() {
          _connectionStatus = results;
        });
      }
    });
    geocoder = LocatitonGeocoder(
      decodeBase64(context.read<SystemConfigCubit>().appReference()),
    );
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      if (results.isNotEmpty) {
        CheckInternet.updateConnectionStatus(results).then((value) {
          setState(() {
            _connectionStatus = value;
          });
        });
      }
    });
    referCode = getRandomString(8);
    print("from:${widget.from}");
    numberFocusNode.addListener(() {
      bool hasFocus = numberFocusNode.hasFocus;
      if (hasFocus) {
        KeyboardOverlay.showOverlay(context);
      } else {
        KeyboardOverlay.removeOverlay();
      }
    });
    phoneNumberController = TextEditingController(
      text:
          (context.read<SystemConfigCubit>().getDemoMode() == "0")
              ? "9999999999"
              : "",
    );
    scaffoldKey = GlobalKey<ScaffoldState>();
  }

  @override
  void dispose() {
    phoneNumberController.dispose();
    passwordController.dispose();
    numberFocusNode.dispose();
    numberFocusNodeAndroid.dispose();
    _connectivitySubscription.cancel();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  Future<void> locationEnableDialog() async {
    return showDialog(
      barrierDismissible: false,
      context: context,
      builder: (context) {
        return LocationDialog(width: width, height: height, from: "skip");
      },
    );
  }

  Future<void> getUserLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();

    // Permanently denied → open settings
    if (permission == LocationPermission.deniedForever) {
      await Geolocator.openLocationSettings();
      return;
    }

    // Denied → request permission
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        if (mounted) {
          setState(() => skipStatus = false);
        }
        locationEnableDialog();
        return;
      }
    }

    // ✅ Now we have permission
    try {
      if (context.read<SystemConfigCubit>().getDemoMode() == "0") {
        demoModeAddressDefault(context, "0");
        if (mounted) {
          setState(() => skipStatus = true);
        }
        context.read<SettingsCubit>().changeShowSkip();
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(Routes.home, (Route<dynamic> route) => false);
        return;
      }

      // Get actual location
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final placemarks = await geolocation.findAddressesFromCoordinates(
        Coordinates(position.latitude, position.longitude),
      );

      final String location =
          "${placemarks.first.addressLine},${placemarks.first.locality ?? placemarks.first.subAdminArea},${placemarks.first.postalCode},${placemarks.first.countryName}"
              .replaceAll(",,", ",");

      if (!mounted) return;

      // Save address
      setState(() {
        setAddressForDisplayData(
          context,
          "0",
          placemarks.first.locality ?? placemarks.first.subAdminArea.toString(),
          position.latitude.toString(),
          position.longitude.toString(),
          location,
        );
      });

      // Navigate if city is valid
      final city =
          context.read<SettingsCubit>().state.settingsModel?.city ?? "";
      if (city.isNotEmpty && city != "null") {
        if (mounted) {
          setState(() => skipStatus = true);
        }
        context.read<SettingsCubit>().changeShowSkip();
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(Routes.home, (Route<dynamic> route) => false);
      } else {
        // ❌ Don’t call getUserLocation() again
        // ✅ Instead, show dialog so user can retry manually
        if (mounted) {
          setState(() => skipStatus = false);
        }
        locationEnableDialog();
      }
    } catch (e) {
      debugPrint("Error in getUserLocation: $e");

      if (widget.from == "splash") {
        if (mounted) {
          setState(() => skipStatus = false);
        }
        locationEnableDialog();
      } else {
        if (mounted) {
          setState(() => skipStatus = true);
        }
        context.read<SettingsCubit>().changeShowSkip();
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(Routes.home, (Route<dynamic> route) => false);
      }
    }
  }

  Future<void> offCartAdd() async {
    List cartOffList = await db.getOffCart();

    print("╔════════════════════════════════════════════════════════════");
    print("║ 🔄 OFFLINE CART SYNC STARTED (Login)");
    print("║ 📦 Items to sync: ${cartOffList.length}");
    print("╚════════════════════════════════════════════════════════════");

    if (cartOffList.isNotEmpty) {
      for (int i = 0; i < cartOffList.length; i++) {
        if (!mounted) return;

        print(
          "║ ⏳ Syncing item ${i + 1}/${cartOffList.length}: VID=${cartOffList[i]["VID"]}",
        );

        // Wait for this item to sync before moving to next
        await Future.delayed(Duration(milliseconds: 100));

        context.read<ManageCartCubit>().manageCartUser(
          userId: context.read<AuthCubit>().getId(),
          productVariantId: cartOffList[i]["VID"],
          isSavedForLater: "0",
          qty: cartOffList[i]["QTY"],
          addOnId:
              cartOffList[i]["ADDONID"].isNotEmpty
                  ? cartOffList[i]["ADDONID"]
                  : "",
          addOnQty:
              cartOffList[i]["ADDONQTY"].isNotEmpty
                  ? cartOffList[i]["ADDONQTY"]
                  : "",
          cityId: cartOffList[i]["CITYID"] ?? "",
        );
      }

      // Add a final delay to ensure last API call completes
      await Future.delayed(Duration(milliseconds: 500));
      print("╔════════════════════════════════════════════════════════════");
      print("║ ✅ ALL OFFLINE CART ITEMS SYNCED (Login)");
      print("║ 🧹 Safe to clear offline cart now");
      print("╚════════════════════════════════════════════════════════════");
    }
  }

  navigationPageHome() async {
    if (widget.from == "splash") {
      if (context.read<SettingsCubit>().state.settingsModel!.city.toString() !=
              "" &&
          context.read<SettingsCubit>().state.settingsModel!.city.toString() !=
              "null") {
        await Future.delayed(
          Duration.zero,
          () => Navigator.of(context).pushNamedAndRemoveUntil(
            Routes.home,
            (Route<dynamic> route) => false,
          ),
        );
      } else {
        await Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (BuildContext context) => const NoLocationScreen(),
          ),
          (Route<dynamic> route) => false,
        );
      }
    } else if (widget.from == "logout" || widget.from == "delete") {
      await Future.delayed(
        Duration.zero,
        () => Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(Routes.home, (Route<dynamic> route) => false),
      );
    } else {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;

      Navigator.of(context).pop();
    }
  }

  Widget socialLogin() {
    return BlocConsumer<ReferAndEarnCubit, ReferAndEarnState>(
      bloc: context.read<ReferAndEarnCubit>(),
      listener: (context, state) async {
        if (state is ReferAndEarnFailure) {
          print(state.errorCode);
        }
        if (state is ReferAndEarnSuccess) {
          print("success");
          if (socialLoginType == "apple") {
            context.read<SocialSignUpCubit>().socialSocialSignUpUser(
              authProvider: AuthProviders.apple,
              friendCode: "",
              referCode: referCode,
            );
          } else if (socialLoginType == "facebook") {
            context.read<SocialSignUpCubit>().socialSocialSignUpUser(
              authProvider: AuthProviders.facebook,
              friendCode: "",
              referCode: referCode,
            );
          } else if (socialLoginType == "google") {
            context.read<SocialSignUpCubit>().socialSocialSignUpUser(
              authProvider: AuthProviders.google,
              friendCode: "",
              referCode: referCode,
            );
          }
        }
      },
      builder: (context, state) {
        return BlocConsumer<SocialSignUpCubit, SocialSignUpState>(
          bloc: context.read<SocialSignUpCubit>(),
          listener: (context, state) async {
            if (state is SocialSignUpFailure) {
              if (state.errorMessage == defaultErrorMessage) {
              } else {
                UiUtils.setSnackBar(
                  UiUtils.getTranslatedLabel(context, loginLabel),
                  state.errorMessage,
                  context,
                  false,
                  type: "2",
                );
              }
            }
            if (state is SocialSignUpSuccess) {
              context.read<AuthCubit>().statusUpdateAuth(state.authModel);

              // Fetch favorites after successful login
              context.read<FavoriteRestaurantsCubit>().getFavoriteRestaurants(
                state.authModel.id,
                partnersKey,
              );
              context.read<FavoriteProductsCubit>().getFavoriteProducts(
                state.authModel.id,
                productsKey,
              );

              offCartAdd().then((value) {
                db.clearCart();
                navigationPageHome();
              });
            }
          },
          builder: (context, state) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Platform.isIOS
                    ? SizedBox(
                      width: width,
                      child: Container(
                        margin: EdgeInsets.only(
                          bottom: 0,
                          left: width / 30.0,
                          right: height / 50.0,
                          top: height / 40.0,
                        ),
                        child: ElevatedButton.icon(
                          onPressed: () {
                            // if (iAccept == true) {
                              context
                                  .read<ReferAndEarnCubit>()
                                  .fetchReferAndEarn(referCode);
                              status = false;
                              socialLoginType = "apple";
                            // } else {
                            //   UiUtils.setSnackBar(
                            //     UiUtils.getTranslatedLabel(
                            //       context,
                            //       acceptTermConditionLabel,
                            //     ),
                            //     StringsRes.pleaseAcceptTermCondition,
                            //     context,
                            //     false,
                            //     type: "2",
                            //   );
                            // }
                          },
                          icon: SvgPicture.asset(
                            DesignConfig.setSvgPath("apple"),
                            height: 24,
                            width: 24,
                          ),
                          label: Text(
                            UiUtils.getTranslatedLabel(
                              context,
                              continueWithAppleLabel,
                            ),
                            style: TextStyle(
                              fontSize: 16.0,
                              fontWeight: FontWeight.w600,
                              color: Colors.black,
                              letterSpacing: 0.3,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.white,
                            elevation: 6,
                            shadowColor: Colors.black.withValues(alpha: 0.1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.0),
                              side: BorderSide(color: Colors.grey, width: 0.5),
                            ),
                            padding: EdgeInsets.symmetric(
                              vertical: height / 50.0,
                              horizontal: width / 25.0,
                            ),
                            minimumSize: Size(width, height / 14.0),
                          ),
                        ),
                      ),
                    )
                    : const SizedBox(),
                // SizedBox(
                //   width: width,
                //   child: ButtonImageContainer(
                //     color: facebookColor,
                //     height: height,
                //     width: width,
                //     text: UiUtils.getTranslatedLabel(
                //       context,
                //       continueWithFacebookLabel,
                //     ),
                //     bottom: 0,
                //     start: width / 30.0,
                //     end: height / 50.0,
                //     top: height / 40.0,
                //     status: status,
                //     borderColor: facebookColor,
                //     textColor: white,
                //     onPressed: () {
                //       if (iAccept == true) {
                //         context.read<ReferAndEarnCubit>().fetchReferAndEarn(
                //           referCode,
                //         );
                //         status = false;
                //         setState(() {
                //           socialLoginType = "facebook";
                //         });
                //       } else {
                //         UiUtils.setSnackBar(
                //           UiUtils.getTranslatedLabel(
                //             context,
                //             acceptTermConditionLabel,
                //           ),
                //           StringsRes.pleaseAcceptTermCondition,
                //           context,
                //           false,
                //           type: "2",
                //         );
                //       }
                //     },
                //     widget: SvgPicture.asset(
                //       DesignConfig.setSvgPath("facebook"),
                //     ),
                //   ),
                // ),
                SizedBox(
                  width: width,
                  child: Container(
                    margin: EdgeInsets.only(
                      bottom: 0,
                      left: width / 30.0,
                      right: height / 50.0,
                      top: height / 40.0,
                    ),
                    child: ElevatedButton.icon(
                      onPressed: () {
                        // if (iAccept == true) {
                          context.read<ReferAndEarnCubit>().fetchReferAndEarn(
                            referCode,
                          );
                          status = false;
                          setState(() {
                            socialLoginType = "google";
                          });
                        // } else {
                        //   UiUtils.setSnackBar(
                        //     UiUtils.getTranslatedLabel(
                        //       context,
                        //       acceptTermConditionLabel,
                        //     ),
                        //     StringsRes.pleaseAcceptTermCondition,
                        //     context,
                        //     false,
                        //     type: "2",
                        //   );
                        // }
                      },
                      icon: SvgPicture.asset(
                        DesignConfig.setSvgPath("google"),
                        height: 24,
                        width: 24,
                      ),
                      label: Text(
                        UiUtils.getTranslatedLabel(
                          context,
                          continueWithGoogleLabel,
                        ),
                        style: TextStyle(
                          fontSize: 16.0,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                          letterSpacing: 0.3,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shadowColor: Colors.black.withValues(alpha: 0.1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.0),
                          side: BorderSide(color: Colors.grey, width: 0.5),
                        ),
                        padding: EdgeInsets.symmetric(
                          vertical: height / 50.0,
                          horizontal: width / 25.0,
                        ),
                        minimumSize: Size(width, height / 14.0),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarIconBrightness: Brightness.light,
      ),
      child:
          _connectionStatus == connectivityCheck
              ? const NoInternetScreen()
              : Scaffold(
                backgroundColor: Theme.of(context).colorScheme.onSurface,
                key: scaffoldKey,
                bottomNavigationBar: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      // Theme(
                      //   data: Theme.of(
                      //     context,
                      //   ).copyWith(unselectedWidgetColor: greayLightColor),
                      //   child: Checkbox(
                      //     value: iAccept,
                      //     activeColor: Theme.of(context).colorScheme.primary,
                      //     onChanged: (val) {
                      //       setState(() {
                      //         iAccept = val!;
                      //       });
                      //     },
                      //     checkColor: Theme.of(context).colorScheme.onSurface,
                      //     visualDensity: const VisualDensity(
                      //       horizontal: 0,
                      //       vertical: -4,
                      //     ),
                      //   ),
                      // ),
                      Text(
                        UiUtils.getTranslatedLabel(
                          context,
                          bySigningUpLoggingInYouAgreeToOurLabel,
                        ),
                        style: const TextStyle(
                          color: greayLightColor,
                          fontSize: 12.0,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const Text(
                        " ",
                        style: TextStyle(
                          color: greayLightColor,
                          fontSize: 12.0,
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          Navigator.of(context).pushNamed(
                            Routes.appSettings,
                            arguments: termsAndConditionsKey,
                          );
                        },
                        child: Text(
                          UiUtils.getTranslatedLabel(context, termsOfServiceLabel),
                          style: TextStyle(
                            decoration: TextDecoration.none,
                            color: Theme.of(context).colorScheme.primary,
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        " ${UiUtils.getTranslatedLabel(context, andLabel)} ",
                        style: const TextStyle(
                          color: greayLightColor,
                          fontSize: 12.0,
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          Navigator.of(context).pushNamed(
                            Routes.appSettings,
                            arguments: privacyPolicyKey,
                          );
                        },
                        child: Text(
                          UiUtils.getTranslatedLabel(
                            context,
                            privacyPolicyLabel,
                          ),
                          style: TextStyle(
                            decoration: TextDecoration.none,
                            color: Theme.of(context).colorScheme.primary,
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                body: CustomScrollView(
                  physics: const ClampingScrollPhysics(),
                  shrinkWrap: true,
                  slivers: [
                    SliverAppBar(
                      expandedHeight: height / 3.2,
                      shadowColor: Colors.transparent,
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      systemOverlayStyle: SystemUiOverlayStyle.light,
                      automaticallyImplyLeading: false,
                      iconTheme: IconThemeData(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      floating: false,
                      pinned: true,
                      title: Text(
                        UiUtils.getTranslatedLabel(context, loginLabel),
                        style: const TextStyle(
                          fontSize: 18.0,
                          color: white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      actions: [
                        skipStatus == true
                            ? Padding(
                              padding: EdgeInsetsDirectional.only(
                                end: width / 40.0,
                                top: height / 99.0,
                                bottom: height / 99.0,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(5.0),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 15,
                                    sigmaY: 15,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(2.5),
                                    decoration: BoxDecoration(
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(5),
                                      ),
                                      color: const Color(
                                        0xff000000,
                                      ).withValues(alpha: 0.50),
                                    ),
                                    child: Center(
                                      child: ColorFiltered(
                                        colorFilter: const ColorFilter.mode(
                                          white,
                                          BlendMode.srcIn,
                                        ),
                                        child: Lottie.asset(
                                          DesignConfig.setLottiePath(
                                            "addressProgress",
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                            : Padding(
                              padding: EdgeInsetsDirectional.only(
                                end: width / 20.0,
                                bottom: height / 80.0,
                                top: height / 80.0,
                              ),
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    skipStatus = true;
                                  });
                                  getUserLocation();
                                },
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(5.0),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: 15,
                                      sigmaY: 15,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(2.5),
                                      width: 42,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        borderRadius: const BorderRadius.all(
                                          Radius.circular(5),
                                        ),
                                        color: const Color(
                                          0xff000000,
                                        ).withValues(alpha: 0.50),
                                      ),
                                      child: Center(
                                        child: Text(
                                          UiUtils.getTranslatedLabel(
                                            context,
                                            skipLabel,
                                          ),
                                          style: const TextStyle(
                                            color: white,
                                            fontSize: 14.0,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                      ],
                      flexibleSpace: FlexibleSpaceBar(
                        centerTitle: false,
                        background: ClipRRect(
                          borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(10.0),
                            bottomRight: Radius.circular(10.0),
                          ),
                          child: ShaderMask(
                            shaderCallback: (Rect bounds) {
                              return const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [shaderColor, black],
                              ).createShader(bounds);
                            },
                            blendMode: BlendMode.darken,
                            child: DesignConfig.imageWidgets(
                              'login_banner',
                              height / 3.2,
                              width,
                              "1",
                            ),
                          ),
                        ),
                      ),
                    ),
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(height: height / 20.0),
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: width / 20.0,
                              end: height / 40.0,
                            ),
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Text(
                                UiUtils.getTranslatedLabel(
                                  context,
                                  weWillSendAVerificationCodeToThisNumberLabel,
                                ),
                                style: const TextStyle(
                                  decoration: TextDecoration.none,
                                  color: greayLightColor,
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: height / 40.0),
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: width / 20.0,
                              end: height / 40.0,
                            ),
                            child: IntlPhoneField(
                              controller: phoneNumberController,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              textInputAction: TextInputAction.done,
                              dropdownIcon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: black,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor:
                                    Theme.of(context).colorScheme.surface,
                                contentPadding: const EdgeInsets.only(
                                  top: 15,
                                  bottom: 15,
                                ),
                                focusedBorder: DesignConfig.outlineInputBorder(
                                  Theme.of(context).colorScheme.onSurface,
                                  10.0,
                                ),
                                focusedErrorBorder:
                                    DesignConfig.outlineInputBorder(
                                      Theme.of(context).colorScheme.onSurface,
                                      10.0,
                                    ),
                                errorBorder: DesignConfig.outlineInputBorder(
                                  Theme.of(context).colorScheme.onSurface,
                                  10.0,
                                ),
                                enabledBorder: DesignConfig.outlineInputBorder(
                                  Theme.of(context).colorScheme.onSurface,
                                  10.0,
                                ),
                                focusColor: white,
                                counterStyle: const TextStyle(
                                  color: white,
                                  fontSize: 0,
                                ),
                                border: InputBorder.none,
                                hintText: UiUtils.getTranslatedLabel(
                                  context,
                                  enterPhoneNumberLabel,
                                ),
                                labelStyle: const TextStyle(
                                  color: lightFont,
                                  fontSize: 17.0,
                                ),
                                hintStyle: const TextStyle(
                                  color: black,
                                  fontSize: 17.0,
                                ),
                              ),
                              flagsButtonMargin: EdgeInsets.all(width / 40.0),
                              textAlignVertical: TextAlignVertical.center,
                              keyboardType: TextInputType.number,
                              focusNode:
                                  Platform.isIOS
                                      ? numberFocusNode
                                      : numberFocusNodeAndroid,
                              dropdownIconPosition: IconPosition.trailing,
                              initialCountryCode: defaulIsoCountryCode,
                              style: const TextStyle(
                                color: black,
                                fontSize: 17.0,
                              ),
                              textAlign:
                                  Directionality.of(context) ==
                                          ui.TextDirection.rtl
                                      ? TextAlign.right
                                      : TextAlign.left,
                              onChanged: (phone) {
                                setState(() {
                                  countryCode = phone.countryCode;
                                });
                              },
                            ),
                          ),
                          BlocListener<VerifyUserCubit, VerifyUserState>(
                            listener: (context, state) {
                              if (state is VerifyUserSuccess) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (BuildContext context) =>
                                            OtpVerifyScreen(
                                              mobileNumber:
                                                  phoneNumberController.text,
                                              countryCode: countryCode,
                                              from: widget.from,
                                              type: "sms",
                                            ),
                                  ),
                                ).then((value) {
                                  setState(() {
                                    loginStatus = false;
                                  });
                                });
                                status = false;
                              }
                              if (state is VerifyUserFailure) {
                                UiUtils.setSnackBar(
                                  UiUtils.getTranslatedLabel(
                                    context,
                                    phoneNumberLabel,
                                  ),
                                  state.errorMessage,
                                  context,
                                  false,
                                  type: "2",
                                );
                              }
                            },
                            child: SizedBox(
                              width: width,
                              child: Container(
                                margin: EdgeInsets.only(
                                  bottom: height / 40.0,
                                  left: width / 30.0,
                                  right: height / 50.0,
                                  top: height / 80.0,
                                ),
                                child: ElevatedButton(
                                  onPressed:
                                      (phoneNumberController.text.length ==
                                              defaultPhoneNumberMaxLength)
                                          ? () {
                                            // if (iAccept == true) {
                                              if (phoneNumberController
                                                  .text
                                                  .isEmpty) {
                                                UiUtils.setSnackBar(
                                                  UiUtils.getTranslatedLabel(
                                                    context,
                                                    phoneNumberLabel,
                                                  ),
                                                  UiUtils.getTranslatedLabel(
                                                    context,
                                                    enterPhoneNumberLabel,
                                                  ),
                                                  context,
                                                  false,
                                                  type: "2",
                                                );
                                                status = false;
                                              } else {
                                                if (loginStatus == false) {
                                                  if (context
                                                          .read<
                                                            SystemConfigCubit
                                                          >()
                                                          .getAuthenticationMethod() ==
                                                      "0") {
                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder:
                                                            (
                                                              BuildContext
                                                              context,
                                                            ) => OtpVerifyScreen(
                                                              mobileNumber:
                                                                  phoneNumberController
                                                                      .text,
                                                              countryCode:
                                                                  countryCode,
                                                              from: widget.from,
                                                              type: "firebase",
                                                            ),
                                                      ),
                                                    ).then((value) {
                                                      setState(() {
                                                        loginStatus = false;
                                                      });
                                                    });
                                                    status = false;
                                                  } else {
                                                    context
                                                        .read<VerifyUserCubit>()
                                                        .verifyUser(
                                                          mobile:
                                                              phoneNumberController
                                                                  .text,
                                                        );
                                                  }
                                                  setState(() {
                                                    loginStatus = true;
                                                  });
                                                }
                                              }
                                            // } else {
                                            //   UiUtils.setSnackBar(
                                            //     UiUtils.getTranslatedLabel(
                                            //       context,
                                            //       acceptTermConditionLabel,
                                            //     ),
                                            //     StringsRes
                                            //         .pleaseAcceptTermCondition,
                                            //     context,
                                            //     false,
                                            //     type: "2",
                                            //   );
                                            // }
                                          }
                                          : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        (phoneNumberController.text.length ==
                                                defaultPhoneNumberMaxLength)
                                            ? Theme.of(
                                              context,
                                            ).colorScheme.primary
                                            : Colors.grey[400],
                                    foregroundColor:
                                        (phoneNumberController.text.length ==
                                                defaultPhoneNumberMaxLength)
                                            ? white
                                            : Colors.grey[700],
                                    elevation:
                                        (phoneNumberController.text.length ==
                                                defaultPhoneNumberMaxLength)
                                            ? 8
                                            : 2,
                                    shadowColor:
                                        (phoneNumberController.text.length ==
                                                defaultPhoneNumberMaxLength)
                                            ? Theme.of(context)
                                                .colorScheme
                                                .primary
                                                .withValues(alpha: 0.3)
                                            : Colors.grey.withValues(
                                              alpha: 0.2,
                                            ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16.0),
                                      side: BorderSide(
                                        color:
                                            (phoneNumberController
                                                        .text
                                                        .length ==
                                                    defaultPhoneNumberMaxLength)
                                                ? Theme.of(
                                                  context,
                                                ).colorScheme.primary
                                                : Colors.grey[500]!,
                                        width: 1.5,
                                      ),
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      vertical: height / 80.0,
                                      horizontal: width / 20.0,
                                    ),
                                    minimumSize: Size(width, height / 18.0),
                                  ),
                                  child:
                                      loginStatus
                                          ? SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor: AlwaysStoppedAnimation<
                                                Color
                                              >(
                                                (phoneNumberController
                                                            .text
                                                            .length ==
                                                        defaultPhoneNumberMaxLength)
                                                    ? white
                                                    : Colors.grey[700]!,
                                              ),
                                            ),
                                          )
                                          : Text(
                                            UiUtils.getTranslatedLabel(
                                              context,
                                              loginLabel,
                                            ),
                                            style: TextStyle(
                                              fontSize: 18.0,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 0.5,
                                              color:
                                                  (phoneNumberController
                                                              .text
                                                              .length ==
                                                          defaultPhoneNumberMaxLength)
                                                      ? white
                                                      : Colors.grey[700],
                                            ),
                                          ),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: width / 20.0,
                              end: width / 20.0,
                            ),
                            child: Row(
                              children: [
                                Expanded(child: DesignConfig.divider()),
                                SizedBox(width: width / 40.0),
                                Text(
                                  UiUtils.getTranslatedLabel(context, orLabel),
                                  style: TextStyle(
                                    color:
                                        Theme.of(
                                          context,
                                        ).colorScheme.onSecondary,
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.w400,
                                    fontStyle: FontStyle.normal,
                                  ),
                                ),
                                SizedBox(width: width / 40.0),
                                Expanded(child: DesignConfig.divider()),
                              ],
                            ),
                          ),
                          socialLogin(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}
