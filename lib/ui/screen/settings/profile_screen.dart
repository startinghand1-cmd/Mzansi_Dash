import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:project/cubit/auth/authCubit.dart';
import 'package:project/cubit/profileManagement/updateUserDetailsCubit.dart';
import 'package:project/cubit/profileManagement/uploadProfileCubit.dart';
import 'package:project/data/repositories/profileManagement/profileManagementRepository.dart';
import 'package:project/ui/screen/settings/no_internet_screen.dart';
import 'package:project/ui/widgets/buttomContainer.dart';
import 'package:project/utils/constants.dart';
import 'package:project/utils/labelKeys.dart';
import 'package:project/utils/uiUtils.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:project/ui/styles/color.dart';
import 'package:project/ui/styles/design.dart';
import 'package:project/utils/string.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_exif_rotation/flutter_exif_rotation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import 'package:project/utils/internetConnectivity.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  ProfileScreenState createState() => ProfileScreenState();
  static Route<dynamic> route(RouteSettings routeSettings) {
    return CupertinoPageRoute(
      builder:
          (context) => MultiBlocProvider(
            providers: [
              BlocProvider<UploadProfileCubit>(
                create:
                    (context) =>
                        UploadProfileCubit(ProfileManagementRepository()),
              ),
              BlocProvider<UpdateUserDetailCubit>(
                create:
                    (_) => UpdateUserDetailCubit(ProfileManagementRepository()),
              ),
            ],
            child: const ProfileScreen(),
          ),
    );
  }
}

class ProfileScreenState extends State<ProfileScreen> {
  double? width, height;
  TextEditingController nameController = TextEditingController(text: "");
  TextEditingController emailController = TextEditingController(text: "");
  TextEditingController phoneNumberController = TextEditingController(text: "");
  TextEditingController referralCodeController = TextEditingController(
    text: "",
  );

  String? countryCode = defaulCountryCode;
  bool status = false;
  final formKey = GlobalKey<FormState>();
  List<ConnectivityResult> _connectionStatus = [ConnectivityResult.none];
  final Connectivity _connectivity = Connectivity();
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  File? image;
  // get image File camera
  _getFromCamera() async {
    XFile? pickedFile = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 1800,
      maxHeight: 1800,
    );
    final croppedImage = await ImageCropper().cropImage(
      sourcePath: pickedFile!.path,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      uiSettings: [
        AndroidUiSettings(
          statusBarLight: true,
          toolbarWidgetColor: Colors.black,
          initAspectRatio: CropAspectRatioPreset.original,
          lockAspectRatio: false,
        ),
        IOSUiSettings(),
      ],
    );
    File rotatedImage = await FlutterExifRotation.rotateAndSaveImage(
      path: croppedImage!.path,
    );
    image = rotatedImage;
    final userId = context.read<AuthCubit>().getId();
    context.read<UploadProfileCubit>().uploadProfilePicture(image, userId);
  }

  //get image file from library
  _getFromGallery() async {
    XFile? pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1800,
      maxHeight: 1800,
    );
    final croppedImage = await ImageCropper().cropImage(
      sourcePath: pickedFile!.path,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      uiSettings: [
        AndroidUiSettings(
          statusBarLight: true,
          toolbarWidgetColor: Colors.black,
          initAspectRatio: CropAspectRatioPreset.original,
          lockAspectRatio: false,
        ),
        IOSUiSettings(),
      ],
    );
    File rotatedImage = await FlutterExifRotation.rotateAndSaveImage(
      path: croppedImage!.path,
    );
    image = rotatedImage;
    final userId = context.read<AuthCubit>().getId();

    context.read<UploadProfileCubit>().uploadProfilePicture(image, userId);
  }

  Future chooseProfile(BuildContext context) {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: DesignConfig.setRounded(25.0),
          content: SizedBox(
            height: height! / 5.5,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                TextButton.icon(
                  style: ButtonStyle(
                    overlayColor: WidgetStateProperty.all(Colors.transparent),
                  ),
                  icon: Icon(
                    Icons.photo_library,
                    color: Theme.of(context).colorScheme.onSecondary,
                  ),
                  label: Text(
                    UiUtils.getTranslatedLabel(context, galleryLabel),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSecondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () {
                    _getFromGallery();
                    Navigator.of(context).pop();
                  },
                ),
                TextButton.icon(
                  style: ButtonStyle(
                    overlayColor: WidgetStateProperty.all(Colors.transparent),
                  ),
                  icon: Icon(
                    Icons.photo_camera,
                    color: Theme.of(context).colorScheme.onSecondary,
                  ),
                  label: Text(
                    UiUtils.getTranslatedLabel(context, cameraLabel),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSecondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () {
                    _getFromCamera();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();

    if (kDebugMode) {
      print('\n🔵 Profile Screen - InitState');
      print('User ID: ${context.read<AuthCubit>().getId()}');
      print('User Name: ${context.read<AuthCubit>().getName()}');
      print('User Email: ${context.read<AuthCubit>().getEmail()}');
      print('User Mobile: ${context.read<AuthCubit>().getMobile()}');
      print('User Type: ${context.read<AuthCubit>().getType()}');
      print('User Referral Code: ${context.read<AuthCubit>().getReferralCode()}');
      print('Initial Status: $status\n');
    }

    CheckInternet.initConnectivity().then((List<ConnectivityResult> results) {
      if (results.isNotEmpty) {
        setState(() {
          _connectionStatus = results;
        });
      }
    });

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

    nameController = TextEditingController(
      text: context.read<AuthCubit>().getName(),
    );
    emailController = TextEditingController(
      text: context.read<AuthCubit>().getEmail(),
    );
    phoneNumberController = TextEditingController(
      text: context.read<AuthCubit>().getMobile(),
    );
    referralCodeController = TextEditingController(
      text: context.read<AuthCubit>().getReferralCode(),
    );

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneNumberController.dispose();
    referralCodeController.dispose();
    _connectivitySubscription.cancel();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  Widget nameField() {
    return Container(
      padding: EdgeInsetsDirectional.only(bottom: height! / 30.0),
      margin: EdgeInsets.zero,
      child: TextFormField(
        controller: nameController,
        cursorColor: lightFont,
        decoration: DesignConfig.inputDecorationextField(
          UiUtils.getTranslatedLabel(context, fullNameLabel),
          UiUtils.getTranslatedLabel(context, enterNameLabel),
          width!,
          context,
        ),
        keyboardType: TextInputType.text,
        style: const TextStyle(
          color: greayLightColor,
          fontSize: 14.0,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget referralCodeField() {
    return Container(
      padding: EdgeInsets.zero,
      margin: EdgeInsets.zero,
      child: TextFormField(
        enabled: false,
        controller: referralCodeController,
        decoration: DesignConfig.inputDecorationextField(
          UiUtils.getTranslatedLabel(context, referralCodeLabel),
          UiUtils.getTranslatedLabel(context, enterReferralCodeLabel),
          width!,
          context,
        ),
        keyboardType: TextInputType.text,
        style: const TextStyle(
          color: greayLightColor,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget phoneNumberField() {
    final userType = context.read<AuthCubit>().getType();
    final isPhoneLoginUser = userType == "phone";

    if (kDebugMode) {
      print('\n📱 Phone Number Field');
      print('User Type: $userType');
      print('Is Phone Login User: $isPhoneLoginUser');
      print('Phone Field Enabled: ${!isPhoneLoginUser}');
    }

    return Container(
      padding: EdgeInsetsDirectional.only(bottom: height! / 30.0),
      margin: EdgeInsets.zero,
      child: TextFormField(
        validator: (value) {
          if (value!.isEmpty) {
            setState(() {
              status = false;
            });
            return UiUtils.getTranslatedLabel(context, enterPhoneNumberLabel);
          }
          return null;
        },
        controller: phoneNumberController,
        enabled: !isPhoneLoginUser, // Disabled for phone login users, enabled for others
        decoration: DesignConfig.inputDecorationextField(
          UiUtils.getTranslatedLabel(context, phoneNumberLabel),
          UiUtils.getTranslatedLabel(context, enterPhoneNumberLabel),
          width!,
          context,
        ),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(
          color: greayLightColor,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget emailField() {
    final userType = context.read<AuthCubit>().getType();
    final isPhoneLoginUser = userType == "phone";

    if (kDebugMode) {
      print('\n📧 Email Field');
      print('User Type: $userType');
      print('Is Phone Login User: $isPhoneLoginUser');
      print('Email Field Enabled: $isPhoneLoginUser');
    }

    return Container(
      padding: EdgeInsetsDirectional.only(bottom: height! / 30.0),
      margin: EdgeInsets.zero,
      child: TextFormField(
        validator: (value) {
          if (kDebugMode) {
            print('\n📧 Email Field Validation');
            print('Email Value: "$value"');
            print('Email Controller Text: "${emailController.text}"');
            print('User Type: $userType');
            print('Is Phone Login User: $isPhoneLoginUser');
          }

          // If user logged in with phone, email is optional (no validation)
          if (isPhoneLoginUser) {
            if (kDebugMode) {
              print('User logged in with phone - Email validation skipped (optional)\n');
            }
            return null; // No validation for phone login users
          }

          // For Google/Facebook/Apple login, email is required and must be validated
          final validationResult = UiUtils.validateEmail(
            value!,
            StringsRes.enterEmail,
            UiUtils.getTranslatedLabel(context, enterValidEmailLabel),
          );

          if (kDebugMode) {
            print('User logged in with $userType - Email validation required');
            print('Validation Result: $validationResult\n');
          }

          return validationResult;
        },
        controller: emailController,
        enabled: isPhoneLoginUser, // Enabled for phone login users, disabled for others
        cursorColor: lightFont,
        decoration: DesignConfig.inputDecorationextField(
          UiUtils.getTranslatedLabel(context, emailIdLabel),
          UiUtils.getTranslatedLabel(context, enterEmailLabel),
          width!,
          context,
        ),
        keyboardType: TextInputType.text,
        style: const TextStyle(
          color: greayLightColor,
          fontSize: 14.0,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarIconBrightness: Brightness.dark,
      ),
      child:
          _connectionStatus == connectivityCheck
              ? const NoInternetScreen()
              : Scaffold(
                appBar: DesignConfig.appBar(
                  context,
                  width,
                  UiUtils.getTranslatedLabel(context, profileLabel),
                  const PreferredSize(
                    preferredSize: Size.zero,
                    child: SizedBox(),
                  ),
                ),
                bottomNavigationBar:
                    BlocConsumer<UpdateUserDetailCubit, UpdateUserDetailState>(
                      bloc: context.read<UpdateUserDetailCubit>(),
                      listener: (context, state) {
                        if (kDebugMode) {
                          print('\n📡 UpdateUserDetailCubit State Changed: ${state.runtimeType}');
                          print('Current Status: $status');
                        }

                        if (state is UpdateUserDetailFailure) {
                          if (kDebugMode) {
                            print('❌ UpdateUserDetailFailure:');
                            print('Error Message: ${state.errorMessage}');
                            print('Error Code: ${state.errorStatusCode}');
                          }

                          if (state.errorStatusCode.toString() == "102") {
                            reLogin(context);
                          }
                          setState(() {
                            status = false;
                          });

                          if (kDebugMode) {
                            print('Status set to false\n');
                          }
                        }
                        if (state is UpdateUserDetailSuccess) {
                          if (kDebugMode) {
                            print('✅ UpdateUserDetailSuccess:');
                            print('Username: ${state.authModel.username}');
                            print('Email: ${state.authModel.email}');
                            print('Mobile: ${state.authModel.mobile}');
                            print('Referral Code: ${state.authModel.referralCode}');
                          }

                          context.read<AuthCubit>().updateUserName(
                            state.authModel.username ?? "",
                          );
                          context.read<AuthCubit>().updateUserEmail(
                            state.authModel.email ?? "",
                          );
                          context.read<AuthCubit>().updateUserMobile(
                            state.authModel.mobile ?? "",
                          );
                          context.read<AuthCubit>().updateUserReferralCode(
                            state.authModel.referralCode ?? "",
                          );
                          UiUtils.setSnackBar(
                            UiUtils.getTranslatedLabel(context, profileLabel),
                            StringsRes.updateSuccessFully,
                            context,
                            false,
                            type: "1",
                          );
                          setState(() {
                            status = false;
                          });

                          if (kDebugMode) {
                            print('Status set to false\n');
                          }
                        } else if (state is UpdateUserDetailFailure) {
                          if (kDebugMode) {
                            print('❌ UpdateUserDetailFailure (duplicate check):');
                            print('Error Message: ${state.errorMessage}');
                          }

                          UiUtils.setSnackBar(
                            UiUtils.getTranslatedLabel(context, profileLabel),
                            state.errorMessage,
                            context,
                            false,
                            type: "2",
                          );
                          setState(() {
                            status = false;
                          });

                          if (kDebugMode) {
                            print('Status set to false\n');
                          }
                        }
                      },
                      builder: (context, state) {
                        return ButtonContainer(
                          color: Theme.of(context).colorScheme.secondary,
                          height: height,
                          width: width,
                          text: UiUtils.getTranslatedLabel(
                            context,
                            saveProfileLabel,
                          ),
                          start: width! / 40.0,
                          end: width! / 40.0,
                          bottom: height! / 55.0,
                          top: 0,
                          status: status,
                          borderColor: Theme.of(context).colorScheme.secondary,
                          textColor: white,
                          onPressed: () {
                            if (kDebugMode) {
                              print('\n🔘 Save Profile Button Pressed');
                              print('Setting status to true');
                            }

                            setState(() {
                              status = true;
                            });

                            if (kDebugMode) {
                              print('Validating form...');
                              print('Name: ${nameController.text}');
                              print('Email: ${emailController.text}');
                              print('Mobile: ${phoneNumberController.text}');
                              print('Referral Code: ${referralCodeController.text}');
                            }

                            if (formKey.currentState!.validate()) {
                              if (kDebugMode) {
                                print('✅ Form validated successfully');
                                print('Calling updateProfile API...\n');
                              }

                              context
                                  .read<UpdateUserDetailCubit>()
                                  .updateProfile(
                                    userId: context.read<AuthCubit>().getId(),
                                    name: nameController.text,
                                    email: emailController.text,
                                    mobile: phoneNumberController.text,
                                    referralCode: referralCodeController.text,
                                  );
                            } else {
                              if (kDebugMode) {
                                print('❌ Form validation failed');
                                print('Setting status back to false\n');
                              }

                              setState(() {
                                status = false;
                              });
                            }
                          },
                        );
                      },
                    ),
                body: Form(
                  key: formKey,
                  child: BlocConsumer<UploadProfileCubit, UploadProfileState>(
                    listener: (context, state) {
                      if (kDebugMode) {
                        print('\n📸 UploadProfileCubit State Changed: ${state.runtimeType}');
                      }

                      if (state is UploadProfileFailure) {
                        if (kDebugMode) {
                          print('❌ UploadProfileFailure:');
                          print('Error Message: ${state.errorMessage}');
                          print('Error Code: ${state.errorStatusCode}\n');
                        }

                        UiUtils.setSnackBar(
                          UiUtils.getTranslatedLabel(context, profileLabel),
                          state.errorMessage,
                          context,
                          false,
                          type: "2",
                        );
                        if (state.errorStatusCode.toString() == "102") {
                          reLogin(context);
                        }
                      } else if (state is UploadProfileSuccess) {
                        if (kDebugMode) {
                          print('✅ UploadProfileSuccess:');
                          print('Image URL: ${state.imageUrl}\n');
                        }

                        context.read<AuthCubit>().updateUserProfileUrl(
                          state.imageUrl,
                        );
                      }
                    },
                    builder: (context, state) {
                      return Container(
                        height: height,
                        margin: EdgeInsetsDirectional.only(top: height! / 80.0),
                        decoration: DesignConfig.boxDecorationContainerHalf(
                          Theme.of(context).colorScheme.onSurface,
                        ),
                        width: width,
                        child: Container(
                          margin: EdgeInsetsDirectional.only(
                            start: width! / 20.0,
                            end: width! / 20.0,
                            top: height! / 20.0,
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Padding(
                                  padding: EdgeInsetsDirectional.only(
                                    start: width! / 10.0,
                                    end: width! / 10.0,
                                    bottom: height! / 25.0,
                                  ),
                                  child: Stack(
                                    alignment: Alignment.topCenter,
                                    children: [
                                      Center(
                                        child: CircleAvatar(
                                          radius: 45,
                                          backgroundColor: Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withValues(alpha: 0.50),
                                          child: Container(
                                            alignment: Alignment.center,
                                            child: ClipOval(
                                              child: DesignConfig.imageWidgets(
                                                context
                                                    .read<AuthCubit>()
                                                    .getProfile(),
                                                85,
                                                85,
                                                "2",
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: EdgeInsetsDirectional.only(
                                          top: height! / 15.0,
                                          start: width! / 5.0,
                                        ),
                                        child: GestureDetector(
                                          onTap: () {
                                            chooseProfile(context);
                                          },
                                          child: CircleAvatar(
                                            radius: 20,
                                            backgroundColor:
                                                Theme.of(
                                                  context,
                                                ).colorScheme.onSurface,
                                            child: CircleAvatar(
                                              radius: 18,
                                              backgroundColor:
                                                  Theme.of(
                                                    context,
                                                  ).colorScheme.primary,
                                              child: Container(
                                                alignment: Alignment.center,
                                                child: SvgPicture.asset(
                                                  DesignConfig.setSvgPath(
                                                    "change_acc_pic_icon",
                                                  ),
                                                  width: 20,
                                                  height: 20,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                nameField(),
                                emailField(),
                                phoneNumberField(),
                                referralCodeField(),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
    );
  }
}
