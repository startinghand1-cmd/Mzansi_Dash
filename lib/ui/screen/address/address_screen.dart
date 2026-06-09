import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:project/app/routes.dart';
import 'package:project/cubit/address/getLocationDetailCubit.dart';
import 'package:project/cubit/address/searchLocationCubit.dart';
import 'package:project/cubit/address/updateAddressCubit.dart';
import 'package:project/cubit/settings/settingsCubit.dart';
import 'package:project/cubit/systemConfig/systemConfigCubit.dart';
import 'package:project/data/model/addressModel.dart';
import 'package:project/data/repositories/address/addressRepository.dart';
import 'package:project/cubit/address/addAddressCubit.dart';
import 'package:project/cubit/address/addressCubit.dart';
import 'package:project/cubit/auth/authCubit.dart';
import 'package:project/ui/screen/home/home_screen.dart';
import 'package:project/ui/styles/design.dart';
import 'package:project/ui/widgets/buttomContainer.dart';
import 'package:project/ui/widgets/keyboardOverlay.dart';
import 'package:project/ui/widgets/pinAnimation.dart';
import 'package:project/ui/widgets/simmer/mapLoadSimmer.dart';
import 'package:project/utils/apiBodyParameterLabels.dart';
import 'package:project/utils/constants.dart';
import 'package:project/utils/labelKeys.dart';
import 'package:project/utils/getLocationByLatLong.dart';
import 'package:project/utils/string.dart';
import 'package:project/ui/screen/settings/no_internet_screen.dart';
import 'package:project/ui/widgets/locationDialog.dart';
import 'package:project/utils/internetConnectivity.dart';
import 'package:project/utils/uiUtils.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:project/ui/styles/color.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'dart:ui' as ui;

import 'package:location_geocoder/location_geocoder.dart';

class AddressScreen extends StatefulWidget {
  final AddressModel? addressModel;
  final String? from;
  const AddressScreen({Key? key, this.addressModel, this.from})
    : super(key: key);

  @override
  _AddressScreenState createState() => _AddressScreenState();
  static Route<AddressScreen> route(RouteSettings routeSettings) {
    Map arguments = routeSettings.arguments as Map;
    return CupertinoPageRoute(
      builder:
          (context) => MultiBlocProvider(
            providers: [
              BlocProvider<AddAddressCubit>(
                create: (_) => AddAddressCubit(AddressRepository()),
              ),
              BlocProvider<UpdateAddressCubit>(
                create: (_) => UpdateAddressCubit(AddressRepository()),
              ),
            ],
            child: AddressScreen(
              addressModel: arguments['addressModel'],
              from: arguments['from'],
            ),
          ),
    );
  }
}

class _AddressScreenState extends State<AddressScreen> {
  LatLng? latlong;
  late CameraPosition _cameraPosition;
  GoogleMapController? _controller;
  TextEditingController locationController = TextEditingController();
  final Set<Marker> _markers = {};
  double? width, height;
  String? locationStatus = officeKey;
  late Position position;
  TextEditingController areaRoadApartmentNameController = TextEditingController(
    text: "",
  );
  TextEditingController addressController = TextEditingController(text: "");
  TextEditingController alternateMobileNumberController = TextEditingController(
    text: "",
  );
  TextEditingController phoneNumberController = TextEditingController(text: "");
  TextEditingController landmarkController = TextEditingController(text: "");
  TextEditingController cityController = TextEditingController(text: "");
  TextEditingController pinCodeController = TextEditingController(text: "");
  // final GoogleMapsPlaces _places = GoogleMapsPlaces(apiKey: placeSearchApiKey);
  Timer? _debounce;
  TextEditingController locationSearchController = TextEditingController(
    text: "",
  );
  String? states, country, pincode, latitude, longitude, address, city, area;
  bool isLocationFetching = true;
  List<ConnectivityResult> _connectionStatus = [ConnectivityResult.none];
  final Connectivity _connectivity = Connectivity();
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  String? checkStatusFirstTime = "1";
  bool markerMove = false;
  String? countryCode = defaulCountryCode,
      alternetNumbercountryCode = defaulCountryCode;
  FocusNode numberFocusNode = FocusNode();
  FocusNode numberFocusNodeAndroid = FocusNode();
  FocusNode alternetNumberFocusNode = FocusNode();
  FocusNode alternetNumberFocusNodeAndroid = FocusNode();
  late LocatitonGeocoder geocoder;
  var geolocation = GetLocationByLatLong('');

  locationEnableDialog() async {
    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (BuildContext context) {
        return LocationDialog(width: width, height: height);
      },
    );
  }

  defaultLocation() async {
    final List<Address> placemarks = await geolocation
        .findAddressesFromCoordinates(
          Coordinates(latlong!.latitude, latlong!.longitude),
        );
    setState(() {
      latlong = LatLng(
        double.parse(context.read<SettingsCubit>().getSettings().latitude),
        double.parse(context.read<SettingsCubit>().getSettings().longitude),
      );
      _cameraPosition = CameraPosition(
        target: latlong!,
        zoom: 14.4746,
        bearing: 0,
      );
      if (_controller != null) {
        _controller!.animateCamera(
          CameraUpdate.newCameraPosition(_cameraPosition),
        );
      }
      states = placemarks.first.adminArea ?? "";
      country = placemarks.first.countryName ?? "";
      pincode = placemarks.first.postalCode ?? "";
      latitude = position.latitude.toString();
      longitude = position.longitude.toString();
      if (areaRoadApartmentNameController.text.trim().isEmpty) {
        areaRoadApartmentNameController.text =
            placemarks.first.subLocality ?? "";
        areaRoadApartmentNameController.selection = TextSelection.fromPosition(
          TextPosition(offset: areaRoadApartmentNameController.text.length),
        );
      }
      if (cityController.text.trim().isEmpty) {
        cityController.text =
            placemarks.first.locality ?? placemarks.first.subAdminArea!;
        cityController.selection = TextSelection.fromPosition(
          TextPosition(offset: cityController.text.length),
        );
      }
      address = placemarks.first.addressLine ?? "";
      addressController = TextEditingController(
        text: placemarks.first.addressLine.toString(),
      );
      city = placemarks.first.locality ?? placemarks.first.subAdminArea!;

      print(
        "states:$states,country:$country,pincode:$pincode,latitude:$latitude,longitude:${longitude}city:$city",
      );

      locationController.text = placemarks.first.addressLine.toString();
      _markers.add(
        Marker(
          markerId: const MarkerId("Marker"),
          position: LatLng(position.latitude, position.longitude),
        ),
      );
    });
  }

  getUserLocation() async {
    LocationPermission permission;

    permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.deniedForever) {
      await Geolocator.openLocationSettings();
      if (Platform.isAndroid) {
        getUserLocation();
      }
    } else if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();

      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        defaultLocation();
        locationEnableDialog();
      } else {
        getUserLocation();
      }
    } else {
      try {
        // position = await Geolocator.getCurrentPosition(
        //   desiredAccuracy: LocationAccuracy.high,
        // );
        final LocationSettings locationSettings = LocationSettings(
          accuracy: LocationAccuracy.high,
        );
        position = await Geolocator.getCurrentPosition(
          locationSettings: locationSettings,
        );
        final List<Address> placemarks = await geolocation
            .findAddressesFromCoordinates(
              Coordinates(position.latitude, position.longitude),
            );

        if (placemarks.isEmpty) {
          print("⚠️ getUserLocation: placemarks empty (API may have failed)");
          if (mounted) {
            setState(() {
              isLocationFetching = false;
            });
          }
          return;
        }

        if (mounted) {
          if (widget.from == "updateAddress") {
            setState(() {
              latlong = LatLng(
                double.parse(widget.addressModel!.latitude!),
                double.parse(widget.addressModel!.longitude!),
              );

              _cameraPosition = CameraPosition(
                target: latlong!,
                zoom: 14.4746,
                bearing: 0,
              );
              if (_controller != null) {
                _controller!.animateCamera(
                  CameraUpdate.newCameraPosition(_cameraPosition),
                );
              }
              states = widget.addressModel!.state!;
              country = widget.addressModel!.country!;
              pincode = widget.addressModel!.pincode!;
              latitude = widget.addressModel!.latitude!.toString();
              longitude = widget.addressModel!.longitude!.toString();
              area = widget.addressModel!.area!;
              areaRoadApartmentNameController.text = widget.addressModel!.area!;
              cityController.text = widget.addressModel!.city!;
              addressController = TextEditingController(
                text: widget.addressModel!.address.toString(),
              );
              if (areaRoadApartmentNameController.text.trim().isEmpty) {
                areaRoadApartmentNameController.text =
                    widget.addressModel!.area!;
                areaRoadApartmentNameController
                    .selection = TextSelection.fromPosition(
                  TextPosition(
                    offset: areaRoadApartmentNameController.text.length,
                  ),
                );
              }
              if (cityController.text.trim().isEmpty) {
                cityController.text = widget.addressModel!.city!;
                cityController.selection = TextSelection.fromPosition(
                  TextPosition(
                    offset: areaRoadApartmentNameController.text.length,
                  ),
                );
              }
              address = widget.addressModel!.address!;
              city = widget.addressModel!.city!;

              locationController.text =
                  "${widget.addressModel!.address!},${widget.addressModel!.area!},${widget.addressModel!.city},${widget.addressModel!.state!},${widget.addressModel!.pincode!}";
              _markers.add(
                Marker(
                  markerId: const MarkerId("Marker"),
                  position: LatLng(
                    double.parse(widget.addressModel!.latitude!),
                    double.parse(widget.addressModel!.longitude!),
                  ),
                ),
              );
              isLocationFetching = false;
            });
          } else {
            setState(() {
              latlong = LatLng(position.latitude, position.longitude);

              _cameraPosition = CameraPosition(
                target: latlong!,
                zoom: 14.4746,
                bearing: 0,
              );
              if (_controller != null) {
                _controller!.animateCamera(
                  CameraUpdate.newCameraPosition(_cameraPosition),
                );
              }

              states = placemarks.first.adminArea ?? "";
              country = placemarks.first.countryName ?? "";
              pincode = placemarks.first.postalCode ?? "";
              latitude = position.latitude.toString();
              longitude = position.longitude.toString();
              if (areaRoadApartmentNameController.text.trim().isEmpty) {
                areaRoadApartmentNameController.text =
                    placemarks.first.subLocality ?? "";
                areaRoadApartmentNameController
                    .selection = TextSelection.fromPosition(
                  TextPosition(
                    offset: areaRoadApartmentNameController.text.length,
                  ),
                );
              }
              if (cityController.text.trim().isEmpty) {
                cityController.text =
                    placemarks.first.locality ?? placemarks.first.subAdminArea!;
                cityController.selection = TextSelection.fromPosition(
                  TextPosition(offset: cityController.text.length),
                );
              }
              address = placemarks.first.addressLine ?? "";
              addressController = TextEditingController(
                text: placemarks.first.addressLine.toString(),
              );
              city =
                  placemarks.first.locality ?? placemarks.first.subAdminArea!;

              print(
                "states:$states,country:$country,pincode:$pincode,latitude:$latitude,longitude:${longitude}city:$city",
              );

              locationController.text = placemarks.first.addressLine.toString();
              _markers.add(
                Marker(
                  markerId: const MarkerId("Marker"),
                  position: LatLng(position.latitude, position.longitude),
                ),
              );
              isLocationFetching = false;
            });
          }
        }
      } catch (e) {
        print("❌ getUserLocation() error: $e");
        if (mounted) {
          setState(() {
            isLocationFetching = false;
          });
        }
      }
    }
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
    geocoder = LocatitonGeocoder(
      decodeBase64(context.read<SystemConfigCubit>().appReference()),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      cityController.clear();
    });
    _cameraPosition = const CameraPosition(target: LatLng(0, 0), zoom: 14.4746);
    getUserLocation();
    if (widget.from == "updateAddress") {
      locationStatus = widget.addressModel!.type!;
      alternateMobileNumberController = TextEditingController(
        text: widget.addressModel!.alternateMobile!,
      );
      phoneNumberController = TextEditingController(
        text: widget.addressModel!.mobile,
      );
      countryCode = widget.addressModel!.countryCode;
      areaRoadApartmentNameController = TextEditingController(
        text: widget.addressModel!.area!,
      );
      addressController = TextEditingController(
        text: widget.addressModel!.address!,
      );
      cityController = TextEditingController(text: widget.addressModel!.city!);
      landmarkController = TextEditingController(
        text: widget.addressModel!.landmark!,
      );
      pinCodeController = TextEditingController(
        text: widget.addressModel!.pincode!,
      );
    } else {
      String? lat = context.read<SettingsCubit>().state.settingsModel!.latitude;
      String? lng =
          context.read<SettingsCubit>().state.settingsModel!.longitude;

      if (lat != "" && lat != "null" && lng != "" && lng != "null") {
        try {
          double parsedLat = double.parse(lat);
          double parsedLng = double.parse(lng);

          latlong = LatLng(parsedLat, parsedLng);
          _cameraPosition = CameraPosition(
            target: LatLng(parsedLat, parsedLng),
            zoom: 14.4746,
          );
          city = context.read<SettingsCubit>().state.settingsModel!.city;
          address = context.read<SettingsCubit>().state.settingsModel!.address;
          latitude = parsedLat.toString();
          longitude = parsedLng.toString();
          addressController.text =
              context.read<SettingsCubit>().state.settingsModel!.address;
        } catch (e) {
          print("Error parsing lat/lng: $e");
          // Use default location if parsing fails
          latlong = LatLng(
            double.parse(defaultLatitude),
            double.parse(defaultLongitude),
          );
          _cameraPosition = CameraPosition(
            target: LatLng(
              double.parse(defaultLatitude),
              double.parse(defaultLongitude),
            ),
            zoom: 14.4746,
          );
          city = defaultCity;
          address = defaultAddress;
          latitude = defaultLatitude;
          longitude = defaultLongitude;
          addressController.text = defaultAddress;
        }
      } else {
        latlong = LatLng(
          double.parse(defaultLatitude),
          double.parse(defaultLongitude),
        );
        _cameraPosition = CameraPosition(
          target: LatLng(
            double.parse(defaultLatitude),
            double.parse(defaultLongitude),
          ),
          zoom: 14.4746,
        );
        city = defaultCity;
        address = defaultAddress;
        latitude = defaultLatitude;
        longitude = defaultLongitude;
        addressController.text = defaultAddress;
      }
      phoneNumberController = TextEditingController(
        text: context.read<AuthCubit>().getMobile(),
      );
    }
    numberFocusNode.addListener(() {
      bool hasFocus = numberFocusNode.hasFocus;
      if (hasFocus) {
        KeyboardOverlay.showOverlay(context);
      } else {
        KeyboardOverlay.removeOverlay();
      }
    });
    alternetNumberFocusNode.addListener(() {
      bool hasFocus = alternetNumberFocusNode.hasFocus;
      if (hasFocus) {
        KeyboardOverlay.showOverlay(context);
      } else {
        KeyboardOverlay.removeOverlay();
      }
    });
    loadSearchAddressData();
  }

  // Get all items from the database
  loadSearchAddressData() {
    final data =
        searchAddressBoxData.keys.map((key) {
          final value = searchAddressBoxData.get(key);
          return {
            "key": key,
            "city": value["city"],
            "latitude": value['latitude'],
            "longitude": value['longitude'],
            "address": value['address'],
          };
        }).toList();

    setState(() {
      searchAddressData = data.reversed.toList();
      // we use "reversed" to sort items in order from the latest to the oldest
    });
  }

  // add Search Address in Database
  Future<void> addSearchAddress(Map<String, dynamic> newItem) async {
    await searchAddressBoxData.add(newItem);
    loadSearchAddressData(); // update the UI
  }

  completeAddressShow() {
    showModalBottomSheet(
      isDismissible: true,
      backgroundColor: Colors.transparent,
      shape: DesignConfig.setRoundedBorderCard(20.0, 0.0, 20.0, 0.0),
      isScrollControlled: true,
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (
            BuildContext context,
            void Function(void Function()) setState,
          ) {
            return Stack(
              alignment: Alignment.topCenter,
              children: [
                Container(
                  padding: EdgeInsets.only(top: height! / 15.0),
                  child: Container(
                    margin: EdgeInsets.only(top: height! / 15.0),
                    decoration: DesignConfig.boxDecorationContainerRoundHalf(
                      Theme.of(context).colorScheme.onSurface,
                      25,
                      0,
                      25,
                      0,
                    ),
                    child: Container(
                      padding: EdgeInsets.only(top: height! / 25.0),
                      child: SingleChildScrollView(
                        physics: AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsetsDirectional.only(
                          bottom: MediaQuery.of(context).viewInsets.bottom,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            addressField(),
                            areaRoadApartmentNameField(),
                            mobileNumberField(),
                            alternateMobileNumberField(),
                            landmarkField(),
                            cityField(),
                            pincode == "" ? pinCodeField() : Container(),
                            Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: width! / 20.0,
                              ),
                              child: Text(
                                UiUtils.getTranslatedLabel(
                                  context,
                                  tagThisLocationForLaterLabel,
                                ),
                                style: const TextStyle(
                                  fontSize: 14.0,
                                  color: greayLightColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            tagLocation(setState),
                            widget.from == "updateAddress"
                                ? BlocConsumer<
                                  UpdateAddressCubit,
                                  UpdateAddressState
                                >(
                                  bloc: context.read<UpdateAddressCubit>(),
                                  listener: (context, state) {
                                    if (state is UpdateAddressSuccess) {
                                      context.read<AddressCubit>().editAddress(
                                        state.addressModel,
                                      );
                                      Navigator.pop(context);
                                      Future.delayed(
                                        const Duration(microseconds: 1000),
                                      ).then((value) {
                                        Navigator.pop(context);
                                      });
                                    }
                                    if (state is UpdateAddressFailure) {
                                      if (state.errorStatusCode.toString() ==
                                          "102") {
                                        reLogin(context);
                                      }
                                      Navigator.pop(context);
                                      UiUtils.setSnackBar(
                                        UiUtils.getTranslatedLabel(
                                          context,
                                          addressLabel,
                                        ),
                                        state.errorMessage,
                                        context,
                                        false,
                                        type: "2",
                                      );
                                    }
                                  },
                                  builder: (context, state) {
                                    return SizedBox(
                                      width: width!,
                                      child: ButtonContainer(
                                        color:
                                            Theme.of(
                                              context,
                                            ).colorScheme.secondary,
                                        height: height,
                                        width: width,
                                        text:
                                            state is UpdateAddressProgress
                                                ? UiUtils.getTranslatedLabel(
                                                  context,
                                                  updateIngLocationLabel,
                                                )
                                                : UiUtils.getTranslatedLabel(
                                                  context,
                                                  updateLocationLabel,
                                                ),
                                        start: width! / 40.0,
                                        end: width! / 40.0,
                                        bottom: height! / 55.0,
                                        top: 0,
                                        status: false,
                                        borderColor:
                                            Theme.of(
                                              context,
                                            ).colorScheme.secondary,
                                        textColor: white,
                                        onPressed: () {
                                          context
                                              .read<UpdateAddressCubit>()
                                              .fetchUpdateAddress(
                                                widget.addressModel!.id!,
                                                context
                                                    .read<AuthCubit>()
                                                    .getId(),
                                                phoneNumberController.text
                                                    .toString(),
                                                addressController.text,
                                                cityController.text,
                                                latitude ?? "",
                                                longitude ?? "",
                                                areaRoadApartmentNameController
                                                    .text,
                                                locationStatus,
                                                context
                                                    .read<AuthCubit>()
                                                    .getName(),
                                                countryCode
                                                    .toString()
                                                    .replaceAll("+", ""),
                                                alternetNumbercountryCode
                                                    .toString()
                                                    .replaceAll("+", ""),
                                                alternateMobileNumberController
                                                    .text
                                                    .toString(),
                                                landmarkController.text,
                                                pincode == ""
                                                    ? pinCodeController.text
                                                    : pincode!,
                                                states ?? "",
                                                country ?? "",
                                                "0",
                                              );
                                        },
                                      ),
                                    );
                                  },
                                )
                                : BlocConsumer<
                                  AddAddressCubit,
                                  AddAddressState
                                >(
                                  bloc: context.read<AddAddressCubit>(),
                                  listener: (context, state) {
                                    if (state is AddAddressSuccess) {
                                      context.read<AddressCubit>().addAddress(
                                        state.addressModel,
                                      );
                                      if (widget.from == "login") {
                                        Navigator.pushReplacement(
                                          context,
                                          MaterialPageRoute(
                                            builder:
                                                (BuildContext context) =>
                                                    const HomeScreen(),
                                          ),
                                        );
                                      } else {
                                        Navigator.pop(context);
                                        Future.delayed(
                                          const Duration(microseconds: 1000),
                                        ).then((value) {
                                          Navigator.pop(context);
                                        });
                                      }
                                    }
                                    if (state is AddAddressFailure) {
                                      if (state.errorStatusCode.toString() ==
                                          "102") {
                                        reLogin(context);
                                      }
                                      Navigator.pop(context);

                                      UiUtils.setSnackBar(
                                        UiUtils.getTranslatedLabel(
                                          context,
                                          addressLabel,
                                        ),
                                        state.errorMessage,
                                        context,
                                        false,
                                        type: "2",
                                      );
                                    }
                                  },
                                  builder: (context, state) {
                                    bool isAddingAddress =
                                        state is AddAddressProgress;
                                    bool isProcessing =
                                        isLocationFetching || isAddingAddress;

                                    return SizedBox(
                                      width: width!,

                                      child: ButtonContainer(
                                        color:
                                            Theme.of(
                                              context,
                                            ).colorScheme.secondary,
                                        height: height,
                                        width: width,
                                        text:
                                            isLocationFetching
                                                ? UiUtils.getTranslatedLabel(
                                                  context,
                                                  fetchingLocationLabel,
                                                )
                                                : isAddingAddress
                                                ? UiUtils.getTranslatedLabel(
                                                  context,
                                                  addingLocationLabel,
                                                )
                                                : UiUtils.getTranslatedLabel(
                                                  context,
                                                  confirmLocationLabel,
                                                ),
                                        start: width! / 40.0,
                                        end: width! / 40.0,
                                        bottom: height! / 55.0,
                                        top: 0,
                                        status: false,
                                        borderColor:
                                            Theme.of(
                                              context,
                                            ).colorScheme.secondary,
                                        textColor: white,
                                        onPressed:
                                            isProcessing
                                                ? null
                                                : () {
                                                  print(
                                                    "🟢 Complete Address button pressed - isLocationFetching: $isLocationFetching, isProcessing: $isProcessing",
                                                  );
                                                  context
                                                      .read<AddAddressCubit>()
                                                      .fetchAddAddress(
                                                        context
                                                            .read<AuthCubit>()
                                                            .getId(),
                                                        phoneNumberController
                                                            .text
                                                            .toString(),
                                                        addressController.text,
                                                        cityController.text,
                                                        latitude ?? "",
                                                        longitude ?? "",
                                                        areaRoadApartmentNameController
                                                            .text,
                                                        locationStatus,
                                                        context
                                                            .read<AuthCubit>()
                                                            .getName(),
                                                        countryCode.toString(),
                                                        alternetNumbercountryCode
                                                            .toString(),
                                                        alternateMobileNumberController
                                                            .text,
                                                        landmarkController.text,
                                                        pincode == ""
                                                            ? pinCodeController
                                                                .text
                                                            : pincode!,
                                                        states ?? "",
                                                        country ?? "",
                                                        widget.from == "login"
                                                            ? "1"
                                                            : "0",
                                                      );
                                                },
                                      ),
                                    );
                                  },
                                ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                  },
                  child: SvgPicture.asset(
                    DesignConfig.setSvgPath("cancel_icon"),
                    width: 32,
                    height: 32,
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
  void dispose() {
    _connectivitySubscription.cancel();
    locationController.clear();
    areaRoadApartmentNameController.clear();
    addressController.clear();
    cityController.clear();
    landmarkController.clear();
    pinCodeController.clear();
    alternateMobileNumberController.clear();
    _controller!.dispose();
    locationController.dispose();
    areaRoadApartmentNameController.dispose();
    addressController.dispose();
    cityController.dispose();
    alternateMobileNumberController.dispose();
    pinCodeController.dispose();
    landmarkController.dispose();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  Widget cityField() {
    return Container(
      padding: EdgeInsetsDirectional.only(
        start: width! / 20.0,
        top: height! / 99.0,
      ),
      margin: EdgeInsetsDirectional.only(
        bottom: height! / 40.0,
        end: width! / 20.0,
      ),
      child: TextFormField(
        controller: cityController,
        cursorColor: lightFont,
        decoration: DesignConfig.inputDecorationextField(
          UiUtils.getTranslatedLabel(context, cityLabel),
          UiUtils.getTranslatedLabel(context, enterCityLabel),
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

  Widget pinCodeField() {
    return Container(
      padding: EdgeInsetsDirectional.only(
        start: width! / 20.0,
        top: height! / 99.0,
      ),
      margin: EdgeInsetsDirectional.only(
        bottom: height! / 40.0,
        end: width! / 20.0,
      ),
      child: TextFormField(
        controller: pinCodeController,
        cursorColor: lightFont,
        textInputAction: TextInputAction.done,
        decoration: DesignConfig.inputDecorationextField(
          UiUtils.getTranslatedLabel(context, pinCodeLabel),
          UiUtils.getTranslatedLabel(context, enterpinCodeLabel),
          width!,
          context,
        ),
        keyboardType: TextInputType.number,
        style: const TextStyle(
          color: greayLightColor,
          fontSize: 14.0,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget addressField() {
    return Container(
      padding: EdgeInsetsDirectional.only(
        start: width! / 20.0,
        top: height! / 99.0,
      ),
      margin: EdgeInsetsDirectional.only(
        bottom: height! / 40.0,
        end: width! / 20.0,
      ),
      child: TextField(
        controller: addressController,
        cursorColor: greayLightColor,
        decoration: DesignConfig.inputDecorationextField(
          UiUtils.getTranslatedLabel(context, addressLabel),
          UiUtils.getTranslatedLabel(context, enterAddressLabel),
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

  Widget areaRoadApartmentNameField() {
    return Container(
      padding: EdgeInsetsDirectional.only(
        start: width! / 20.0,
        top: height! / 99.0,
      ),
      margin: EdgeInsetsDirectional.only(
        bottom: height! / 40.0,
        end: width! / 20.0,
      ),
      child: TextField(
        controller: areaRoadApartmentNameController,
        cursorColor: greayLightColor,
        decoration: DesignConfig.inputDecorationextField(
          UiUtils.getTranslatedLabel(context, areaRoadApartmentNameLabel),
          UiUtils.getTranslatedLabel(context, enterAreaRoadApartmentNameLabel),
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

  Widget alternateMobileNumberField() {
    return Container(
      padding: EdgeInsetsDirectional.only(
        start: width! / 20.0,
        top: height! / 99.0,
      ),
      margin: EdgeInsetsDirectional.only(
        bottom: height! / 80.0,
        end: width! / 20.0,
      ),
      child: IntlPhoneField(
        controller: alternateMobileNumberController,
        textInputAction: TextInputAction.done,
        dropdownIcon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          color: black,
        ),
        decoration: InputDecoration(
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface,
          contentPadding: const EdgeInsets.only(top: 15, bottom: 15),
          enabledBorder: const OutlineInputBorder(
            borderSide: BorderSide(width: 1.0, color: greayLightColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(
              width: 1.0,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderSide: BorderSide(
              width: 1.0,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          disabledBorder: const OutlineInputBorder(
            borderSide: BorderSide(width: 1.0, color: greayLightColor),
          ),
          focusColor: white,
          counterStyle: const TextStyle(color: white, fontSize: 0),
          border: InputBorder.none,
          hintText: UiUtils.getTranslatedLabel(
            context,
            enterAlternateMobileNumberLabel,
          ),
          labelStyle: const TextStyle(
            color: greayLightColor,
            fontSize: 14.0,
            fontWeight: FontWeight.w500,
          ),
          hintStyle: const TextStyle(
            color: greayLightColor,
            fontSize: 14.0,
            fontWeight: FontWeight.w500,
          ),
        ),
        flagsButtonMargin: EdgeInsets.all(width! / 40.0),
        textAlignVertical: TextAlignVertical.center,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        focusNode:
            Platform.isIOS
                ? alternetNumberFocusNode
                : alternetNumberFocusNodeAndroid,
        dropdownIconPosition: IconPosition.trailing,
        initialCountryCode: defaulIsoCountryCode,
        style: const TextStyle(
          color: greayLightColor,
          fontSize: 14.0,
          fontWeight: FontWeight.w500,
        ),
        textAlign:
            Directionality.of(context) == ui.TextDirection.rtl
                ? TextAlign.right
                : TextAlign.left,
        onChanged: (phone) {
          setState(() {
            alternetNumbercountryCode = phone.countryCode;
          });
        },
      ),
    );
  }

  Widget mobileNumberField() {
    return Container(
      padding: EdgeInsetsDirectional.only(
        start: width! / 20.0,
        top: height! / 99.0,
      ),
      margin: EdgeInsetsDirectional.only(
        bottom: height! / 80.0,
        end: width! / 20.0,
      ),
      child: IntlPhoneField(
        controller: phoneNumberController,
        textInputAction: TextInputAction.done,
        dropdownIcon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          color: black,
        ),
        decoration: InputDecoration(
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface,
          contentPadding: const EdgeInsets.only(top: 15, bottom: 15),
          enabledBorder: const OutlineInputBorder(
            borderSide: BorderSide(width: 1.0, color: greayLightColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(
              width: 1.0,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderSide: BorderSide(
              width: 1.0,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          disabledBorder: const OutlineInputBorder(
            borderSide: BorderSide(width: 1.0, color: greayLightColor),
          ),
          focusColor: white,
          counterStyle: const TextStyle(color: white, fontSize: 0),
          border: InputBorder.none,
          hintText: UiUtils.getTranslatedLabel(context, enterPhoneNumberLabel),
          labelStyle: const TextStyle(
            color: greayLightColor,
            fontSize: 14.0,
            fontWeight: FontWeight.w500,
          ),
          hintStyle: const TextStyle(
            color: greayLightColor,
            fontSize: 14.0,
            fontWeight: FontWeight.w500,
          ),
        ),
        flagsButtonMargin: EdgeInsets.all(width! / 40.0),
        textAlignVertical: TextAlignVertical.center,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        focusNode: Platform.isIOS ? numberFocusNode : numberFocusNodeAndroid,
        dropdownIconPosition: IconPosition.trailing,
        initialCountryCode: defaulIsoCountryCode,
        style: const TextStyle(
          color: greayLightColor,
          fontSize: 14.0,
          fontWeight: FontWeight.w500,
        ),
        textAlign:
            Directionality.of(context) == ui.TextDirection.rtl
                ? TextAlign.right
                : TextAlign.left,
        onChanged: (phone) {
          setState(() {
            countryCode = phone.countryCode;
          });
        },
      ),
    );
  }

  Widget landmarkField() {
    return Container(
      padding: EdgeInsetsDirectional.only(
        start: width! / 20.0,
        top: height! / 99.0,
      ),
      margin: EdgeInsetsDirectional.only(
        bottom: height! / 40.0,
        end: width! / 20.0,
      ),
      child: TextField(
        controller: landmarkController,
        cursorColor: greayLightColor,
        decoration: DesignConfig.inputDecorationextField(
          UiUtils.getTranslatedLabel(context, landmarkLabel),
          UiUtils.getTranslatedLabel(context, enterLandmarkLabel),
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

  Widget tagLocation(StateSetter setState) {
    return Padding(
      padding: EdgeInsetsDirectional.only(
        end: width! / 40.0,
        top: height! / 99.0,
        start: width! / 40.0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Expanded(
            child: TextButton(
              style: ButtonStyle(
                overlayColor: WidgetStateProperty.all(Colors.transparent),
              ),
              onPressed: () {
                setState(() {
                  locationStatus = homeKey;
                });
              },
              child: Container(
                width: width,
                padding: EdgeInsetsDirectional.only(
                  top: height! / 99.0,
                  bottom: height! / 99.0,
                ),
                decoration:
                    locationStatus == homeKey
                        ? DesignConfig.boxDecorationContainer(
                          Theme.of(context).colorScheme.secondary,
                          5.0,
                        )
                        : DesignConfig.boxDecorationContainerBorder(
                          lightFont,
                          Theme.of(context).colorScheme.onSurface,
                          5.0,
                        ),
                child: Text(
                  UiUtils.getTranslatedLabel(context, homeLabel),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    color: locationStatus == homeKey ? white : lightFont,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: TextButton(
              style: ButtonStyle(
                overlayColor: WidgetStateProperty.all(Colors.transparent),
              ),
              onPressed: () {
                setState(() {
                  locationStatus = officeKey;
                });
              },
              child: Container(
                width: width!,
                padding: EdgeInsetsDirectional.only(
                  top: height! / 99.0,
                  bottom: height! / 99.0,
                ),
                decoration:
                    locationStatus == officeKey
                        ? DesignConfig.boxDecorationContainer(
                          Theme.of(context).colorScheme.secondary,
                          5.0,
                        )
                        : DesignConfig.boxDecorationContainerBorder(
                          lightFont,
                          Theme.of(context).colorScheme.onSurface,
                          5.0,
                        ),
                child: Text(
                  UiUtils.getTranslatedLabel(context, officeLabel),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    color: locationStatus == officeKey ? white : lightFont,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: TextButton(
              style: ButtonStyle(
                overlayColor: WidgetStateProperty.all(Colors.transparent),
              ),
              onPressed: () {
                setState(() {
                  locationStatus = otherKey;
                });
              },
              child: Container(
                width: width!,
                padding: EdgeInsetsDirectional.only(
                  top: height! / 99.0,
                  bottom: height! / 99.0,
                ),
                decoration:
                    locationStatus == otherKey
                        ? DesignConfig.boxDecorationContainer(
                          Theme.of(context).colorScheme.secondary,
                          5.0,
                        )
                        : DesignConfig.boxDecorationContainerBorder(
                          lightFont,
                          Theme.of(context).colorScheme.onSurface,
                          5.0,
                        ),
                child: Text(
                  UiUtils.getTranslatedLabel(context, otherLabel),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    color: locationStatus == otherKey ? white : lightFont,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget locationChange() {
    return Container(
      margin: const EdgeInsetsDirectional.only(bottom: 10.0),
      padding: EdgeInsetsDirectional.only(
        start: width! / 20.0,
        end: width! / 20.0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(DesignConfig.setSvgPath("other_address")),
          SizedBox(width: height! / 99.0),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  city ?? "",
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  addressController.text,
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  placesAutoCompleteTextField() {
    return BlocProvider(
      create: (context) => SearchLocationCubit(AddressRepository()),
      child: BlocConsumer<SearchLocationCubit, SearchLocationState>(
        listener: (context, state) {},
        builder: (context, searchState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsetsDirectional.only(
                  top: height! / 40.0,
                  bottom: height! / 45.0,
                  start: width! / 40.0,
                  end: width! / 25.0,
                ),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () {
                        Future.delayed(
                          const Duration(milliseconds: 100),
                        ).then((value) => Navigator.pop(context));
                      },
                      child: SvgPicture.asset(
                        DesignConfig.setSvgPath("back_icon"),
                        width: 24,
                        height: 24,
                        fit: BoxFit.scaleDown,
                      ),
                    ),
                    const SizedBox(width: 5.0),
                    Expanded(
                      child: Container(
                        width: width,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(5.0),
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSecondary.withValues(alpha: 0.2),
                            width: 1,
                          ),
                        ),
                        child: TextField(
                          controller: locationSearchController,
                          style: TextStyle(
                            fontSize: 16.0,
                            color: Theme.of(context).colorScheme.onSecondary,
                            fontWeight: FontWeight.w400,
                          ),
                          cursorColor: Theme.of(context).colorScheme.primary,
                          cursorHeight: 20,
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: width! / 25.0,
                              vertical: height! / 60.0,
                            ),
                            hintText: UiUtils.getTranslatedLabel(
                              context,
                              enterLocationAreaCityEtcLabel,
                            ),
                            hintStyle: TextStyle(
                              fontSize: 16.0,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSecondary.withValues(alpha: 0.5),
                              fontWeight: FontWeight.w400,
                            ),
                            prefixIcon: Icon(
                              Icons.search,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSecondary.withValues(alpha: 0.7),
                              size: 24,
                            ),
                            suffixIcon:
                                locationSearchController.text.isNotEmpty
                                    ? Container(
                                      margin: EdgeInsets.all(8.0),
                                      child: IconButton(
                                        icon: Icon(
                                          Icons.close,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSecondary
                                              .withValues(alpha: 0.7),
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          locationSearchController.clear();
                                          FocusScope.of(context).unfocus();
                                          context
                                              .read<SearchLocationCubit>()
                                              .clearResults();
                                          setState(() {});
                                        },
                                        padding: EdgeInsets.zero,
                                        constraints: BoxConstraints(
                                          minWidth: 24,
                                          minHeight: 24,
                                        ),
                                      ),
                                    )
                                    : null,
                          ),
                          onChanged: (value) {
                            if (_debounce?.isActive ?? false)
                              _debounce!.cancel();
                            _debounce = Timer(
                              const Duration(milliseconds: 600),
                              () {
                                debugPrint("Search input changed: $value");
                                if (value.isNotEmpty && value.length > 0) {
                                  debugPrint(
                                    "Triggering fetchSearchLocation for: $value",
                                  );
                                  context
                                      .read<SearchLocationCubit>()
                                      .fetchSearchLocation(value);
                                } else {
                                  debugPrint("Clearing search results");
                                  context
                                      .read<SearchLocationCubit>()
                                      .clearResults();
                                }
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (searchState is SearchLocationLoading)
                Container(
                  margin: const EdgeInsets.only(bottom: 8.0),
                  child: CircularProgressIndicator(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),

              // Suggestions List
              if (searchState is SearchLocationSuccess &&
                  searchState.locations.isNotEmpty &&
                  locationSearchController.text.isNotEmpty)
                Container(
                  width: width,
                  margin: EdgeInsetsDirectional.only(
                    start: width! / 20,
                    end: width! / 20,
                  ),
                  padding: EdgeInsetsDirectional.only(
                    bottom: height! / 80,
                    start: width! / 40,
                    end: width! / 40,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(5.0),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSecondary.withValues(alpha: 0.1),
                      width: 1,
                    ),
                  ),
                  constraints: BoxConstraints(maxHeight: height! / 2),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: searchState.locations.length,
                    separatorBuilder:
                        (context, index) => Divider(
                          height: 1,
                          color: Theme.of(context).colorScheme.surface,
                        ),
                    itemBuilder: (context, index) {
                      final location = searchState.locations[index];
                      final mainText =
                          location
                              .placePrediction
                              .structuredFormat
                              .mainText
                              .text;
                      final secondaryText =
                          location
                              .placePrediction
                              .structuredFormat
                              .secondaryText
                              .text;

                      return Column(
                        children: [
                          ListTile(
                            horizontalTitleGap: 0,
                            dense: true,
                            visualDensity: const VisualDensity(
                              vertical: -4,
                              horizontal: -4,
                            ),
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.location_on,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSecondary.withValues(alpha: 0.7),
                              size: 20.0,
                            ),
                            title: Text(
                              mainText,
                              style: TextStyle(
                                fontSize: 14,
                                color:
                                    Theme.of(context).colorScheme.onSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                secondaryText,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSecondary
                                      .withValues(alpha: 0.7),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            onTap: () {
                              context
                                  .read<SearchLocationCubit>()
                                  .clearResults();

                              // Ensure keyboard is dismissed
                              FocusManager.instance.primaryFocus?.unfocus();
                              Future.delayed(
                                const Duration(milliseconds: 100),
                                () {
                                  FocusScope.of(context).unfocus();
                                },
                              );

                              String displayAddress = mainText;
                              if (secondaryText.isNotEmpty) {
                                displayAddress += ", $secondaryText";
                              }
                              locationSearchController.text = displayAddress;

                              context
                                  .read<GetLoactionDetailCubit>()
                                  .fetchLocationDetail(
                                    location.placePrediction.placeId,
                                  );

                              showDialog(
                                context: context,
                                barrierDismissible: false,
                                builder: (context) {
                                  return BlocListener<
                                    GetLoactionDetailCubit,
                                    GetLocationDetailState
                                  >(
                                    listener: (context, state) {
                                      if (state is GetLocationDetailSuccess) {
                                        Navigator.of(context).pop();
                                        final details =
                                            state.locationDetailsModel;

                                        address = details.formattedAddress;
                                        addressController.text =
                                            details.formattedAddress ?? '';
                                        locationController.text =
                                            details.formattedAddress ?? '';

                                        if (details.location != null) {
                                          latitude =
                                              details.location!.latitude
                                                  .toString();
                                          longitude =
                                              details.location!.longitude
                                                  .toString();

                                          latlong = LatLng(
                                            details.location!.latitude!,
                                            details.location!.longitude!,
                                          );

                                          _cameraPosition = CameraPosition(
                                            target: latlong!,
                                            zoom: 14.4746,
                                          );

                                          if (_controller != null) {
                                            _controller!.animateCamera(
                                              CameraUpdate.newCameraPosition(
                                                _cameraPosition,
                                              ),
                                            );
                                          }

                                          // Extract city from formatted address or use main text as fallback
                                          if (details.addressComponents !=
                                              null) {
                                            for (var component
                                                in details.addressComponents!) {
                                              if (component.types != null &&
                                                  component.types!.isNotEmpty) {
                                                if (component.types!.contains(
                                                      'locality',
                                                    ) &&
                                                    component.longText !=
                                                        null &&
                                                    component.longText!
                                                        .trim()
                                                        .isNotEmpty) {
                                                  city =
                                                      component.longText!
                                                          .trim();
                                                  break;
                                                }
                                              }
                                            }
                                          }

                                          // If city is still not set, use the main text
                                          if (city == null || city!.isEmpty) {
                                            city = mainText;
                                          }
                                        }
                                        if (mounted) setState(() {});
                                      } else if (state
                                          is GetLocationDetailFailure) {
                                        Navigator.of(context).pop();
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              "Error: ${state.errorMessage}",
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                          Divider(
                            height: 1,
                            thickness: 0.5,
                            color: Colors.grey[200],
                            indent: 16.0,
                            endIndent: 16.0,
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _checkPermission(Function callback, BuildContext context) async {
    LocationPermission permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    } else if (permission == LocationPermission.deniedForever) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => locationEnableDialog(),
      );
    } else {
      callback();
      print(" latlong:${latlong}--${position.latitude}--${position.longitude}");

      latlong = LatLng(position.latitude, position.longitude);

      _cameraPosition = CameraPosition(
        target: latlong!,
        zoom: 14.4746,
        bearing: 0,
      );
      if (_controller != null) {
        _controller!.animateCamera(
          CameraUpdate.newCameraPosition(_cameraPosition),
        );
      }
      setState(() {
        markerMove = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;
    return _connectionStatus == connectivityCheck
        ? const NoInternetScreen()
        : PopScope(
          canPop: false,
          onPopInvokedWithResult: (value, dynamic) {
            Future.delayed(const Duration(microseconds: 1000)).then((value) {
              Navigator.pop(context);
            });
          },
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            body: Stack(
              children: [
                SizedBox(
                  height: height! / 1.27,
                  child:
                      (latlong != null)
                          ? Stack(
                            children: [
                              SafeArea(
                                child: GoogleMap(
                                  onCameraMove: (position) {
                                    _cameraPosition = position;
                                  },
                                  onCameraIdle: () {
                                    print(
                                      "📍 onCameraIdle triggered - markerMove: $markerMove",
                                    );
                                    if (markerMove == false) {
                                      final newPosition = LatLng(
                                        _cameraPosition.target.latitude,
                                        _cameraPosition.target.longitude,
                                      );
                                      print(
                                        "📍 Current latlong: ${latlong?.latitude}, ${latlong?.longitude}",
                                      );
                                      print(
                                        "📍 New position: ${newPosition.latitude}, ${newPosition.longitude}",
                                      );
                                      print(
                                        "📍 Are they equal? ${latlong == newPosition}",
                                      );

                                      if (latlong == newPosition) {
                                        print(
                                          "📍 Positions are equal, skipping getLocation()",
                                        );
                                        // Only enable button if data is already populated
                                        if (isLocationFetching && latitude != null && city != null && address != null) {
                                          setState(() {
                                            isLocationFetching = false;
                                          });
                                        }
                                      } else {
                                        print(
                                          "📍 Positions are different, calling getLocation()",
                                        );
                                        getLocation();
                                      }
                                    } else {
                                      print(
                                        "📍 markerMove is true, skipping getLocation()",
                                      );
                                      // Only enable button if data is already populated
                                      if (isLocationFetching && latitude != null && city != null && address != null) {
                                        setState(() {
                                          isLocationFetching = false;
                                        });
                                      }
                                    }
                                  },
                                  zoomControlsEnabled: false,
                                  minMaxZoomPreference:
                                      const MinMaxZoomPreference(0, 16),
                                  compassEnabled: false,
                                  indoorViewEnabled: true,
                                  mapToolbarEnabled: true,
                                  myLocationButtonEnabled: false,
                                  mapType: MapType.normal,
                                  initialCameraPosition: _cameraPosition,
                                  gestureRecognizers:
                                      <Factory<OneSequenceGestureRecognizer>>{}
                                        ..add(
                                          Factory<PanGestureRecognizer>(
                                            () =>
                                                PanGestureRecognizer()
                                                  ..onUpdate =
                                                      (dragUpdateDetails) {},
                                          ),
                                        )
                                        ..add(
                                          Factory<ScaleGestureRecognizer>(
                                            () =>
                                                ScaleGestureRecognizer()
                                                  ..onStart =
                                                      (dragUpdateDetails) {},
                                          ),
                                        )
                                        ..add(
                                          Factory<TapGestureRecognizer>(
                                            () => TapGestureRecognizer(),
                                          ),
                                        )
                                        ..add(
                                          Factory<
                                            VerticalDragGestureRecognizer
                                          >(
                                            () =>
                                                VerticalDragGestureRecognizer()
                                                  ..onDown = (
                                                    dragUpdateDetails,
                                                  ) {
                                                    if (markerMove == false) {
                                                    } else {
                                                      setState(() {
                                                        markerMove = false;
                                                      });
                                                    }
                                                  },
                                          ),
                                        ),
                                  onMapCreated: (
                                    GoogleMapController controller,
                                  ) {
                                    Future.delayed(
                                      const Duration(milliseconds: 500),
                                    ).then((value) {
                                      _controller = (controller);
                                      _controller!.animateCamera(
                                        CameraUpdate.newCameraPosition(
                                          _cameraPosition,
                                        ),
                                      );
                                    });
                                  },
                                  onTap: (latLng) {
                                    _controller!.animateCamera(
                                      CameraUpdate.newCameraPosition(
                                        _cameraPosition,
                                      ),
                                    );
                                    if (markerMove == false) {
                                    } else {
                                      setState(() {
                                        markerMove = false;
                                      });
                                    }
                                  },
                                ),
                              ),
                              PinAnimation(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              Center(
                                child: SvgPicture.asset(
                                  DesignConfig.setSvgPath('other_address'),
                                  width: 35,
                                  height: 35,
                                ),
                              ),
                              Positioned.directional(
                                textDirection: Directionality.of(context),
                                end: width! / 90.0,
                                top: height! / 1.6,
                                child: InkWell(
                                  onTap:
                                      () => _checkPermission(
                                        () async {},
                                        context,
                                      ),
                                  child: Container(
                                    width: 50,
                                    height: 50,
                                    margin: const EdgeInsetsDirectional.only(
                                      end: 10,
                                    ),
                                    decoration:
                                        DesignConfig.boxDecorationContainerBorder(
                                          lightFont,
                                          Theme.of(
                                            context,
                                          ).colorScheme.onSurface,
                                          10.0,
                                        ),
                                    child: Icon(
                                      Icons.my_location,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      size: 35,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                          : MapLoadSimmer(width: width!, height: height!),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    margin: EdgeInsetsDirectional.only(top: height! / 1.45),
                    decoration: DesignConfig.boxCurveShadow(
                      Theme.of(context).colorScheme.onSurface,
                    ),
                    width: width,
                    child: Container(
                      margin: EdgeInsetsDirectional.only(top: height! / 30.0),
                      child: SingleChildScrollView(
                        child:
                            latlong != null
                                ? Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: EdgeInsetsDirectional.only(
                                        start: width! / 20.0,
                                      ),
                                      child: Text(
                                        UiUtils.getTranslatedLabel(
                                          context,
                                          selectDeliveryLocationLabel,
                                        ),
                                        style: TextStyle(
                                          fontSize: 16.0,
                                          color:
                                              Theme.of(
                                                context,
                                              ).colorScheme.onSecondary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsetsDirectional.only(
                                        top: height! / 60.0,
                                        bottom: height! / 40.0,
                                      ),
                                      child: Divider(
                                        color: lightFont.withValues(
                                          alpha: 0.10,
                                        ),
                                        height: 0.2,
                                        thickness: 0.2,
                                        endIndent: width! / 20.0,
                                        indent: width! / 20.0,
                                      ),
                                    ),
                                    locationChange(),
                                    Padding(
                                      padding: EdgeInsetsDirectional.only(
                                        top: height! / 99.0,
                                        bottom: height! / 40.0,
                                      ),
                                      child: Divider(
                                        color: lightFont.withValues(
                                          alpha: 0.10,
                                        ),
                                        height: 0.2,
                                        thickness: 0.2,
                                        endIndent: width! / 20.0,
                                        indent: width! / 20.0,
                                      ),
                                    ),

                                    SizedBox(
                                      width: width!,
                                      child: ButtonContainer(
                                        color:
                                            Theme.of(
                                              context,
                                            ).colorScheme.secondary,
                                        height: height,
                                        width: width,
                                        text:
                                            isLocationFetching
                                                ? UiUtils.getTranslatedLabel(
                                                  context,
                                                  fetchingLocationLabel,
                                                )
                                                : (widget.from == "location" ||
                                                    widget.from == "change")
                                                ? UiUtils.getTranslatedLabel(
                                                  context,
                                                  confirmLocationLabel,
                                                )
                                                : UiUtils.getTranslatedLabel(
                                                  context,
                                                  enterCompleteAddressLocationLabel,
                                                ),
                                        start: width! / 40.0,
                                        end: width! / 40.0,
                                        bottom: height! / 55.0,
                                        top: 0,
                                        status: false,
                                        borderColor:
                                            Theme.of(
                                              context,
                                            ).colorScheme.secondary,
                                        textColor: white,
                                        onPressed:
                                            isLocationFetching
                                                ? null
                                                : () {
                                                  print(
                                                    "🟢 Confirm Location button pressed - isLocationFetching: $isLocationFetching",
                                                  );
                                                  if (widget.from ==
                                                          "location" ||
                                                      widget.from == "change") {
                                                    if (city == null ||
                                                        city == "") {
                                                      UiUtils.setSnackBar(
                                                        UiUtils.getTranslatedLabel(
                                                          context,
                                                          addressLabel,
                                                        ),
                                                        StringsRes
                                                            .sorryWeAreNotDeliveryFoodOnCurrentLocation,
                                                        context,
                                                        false,
                                                        type: "2",
                                                      );
                                                    } else {
                                                      if (mounted) {
                                                        setState(() {
                                                          if (context
                                                                  .read<
                                                                    SystemConfigCubit
                                                                  >()
                                                                  .getDemoMode() ==
                                                              "0") {
                                                            demoModeAddressDefault(
                                                              context,
                                                              "1",
                                                            );
                                                          } else {
                                                            // Check if latitude and longitude are not null
                                                            if (latitude !=
                                                                    null &&
                                                                longitude !=
                                                                    null) {
                                                              setAddressForDisplayData(
                                                                context,
                                                                "1",
                                                                city ?? "",
                                                                latitude!,
                                                                longitude!,
                                                                address ?? "",
                                                              );
                                                            } else {
                                                              // Use latlong from map if latitude/longitude are null
                                                              setAddressForDisplayData(
                                                                context,
                                                                "1",
                                                                city ?? "",
                                                                latlong?.latitude
                                                                        .toString() ??
                                                                    "",
                                                                latlong?.longitude
                                                                        .toString() ??
                                                                    "",
                                                                address ?? "",
                                                              );
                                                            }
                                                          }

                                                          Future.delayed(Duration.zero, () {
                                                            addSearchAddress({
                                                              "city":
                                                                  city ?? "",
                                                              "latitude":
                                                                  latitude ??
                                                                  latlong
                                                                      ?.latitude
                                                                      .toString() ??
                                                                  "",
                                                              "longitude":
                                                                  longitude ??
                                                                  latlong
                                                                      ?.longitude
                                                                      .toString() ??
                                                                  "",
                                                              "address":
                                                                  address ?? "",
                                                            }).then((value) {
                                                              if (widget.from ==
                                                                  "location") {
                                                                context
                                                                    .read<
                                                                      SettingsCubit
                                                                    >()
                                                                    .changeShowSkip();
                                                                Navigator.of(
                                                                  context,
                                                                ).pushNamedAndRemoveUntil(
                                                                  Routes.home,
                                                                  (
                                                                    Route<
                                                                      dynamic
                                                                    >
                                                                    route,
                                                                  ) => false,
                                                                );
                                                              } else if (widget
                                                                      .from ==
                                                                  "change") {
                                                                // First pop back to home screen
                                                                Navigator.of(
                                                                  context,
                                                                ).pop();

                                                                // Then force a rebuild of the home screen to update the location display
                                                                Future.delayed(
                                                                  Duration(
                                                                    milliseconds:
                                                                        300,
                                                                  ),
                                                                  () {
                                                                    Navigator.of(
                                                                      context,
                                                                    ).pushReplacementNamed(
                                                                      Routes
                                                                          .home,
                                                                    );
                                                                  },
                                                                );
                                                              } else {
                                                                Navigator.pop(
                                                                  context,
                                                                );
                                                              }
                                                            });
                                                          });
                                                        });
                                                      }
                                                    }
                                                  } else {
                                                    completeAddressShow();
                                                  }
                                                },
                                      ),
                                    ),
                                  ],
                                )
                                : MapDataLoadSimmer(
                                  width: width!,
                                  height: height!,
                                ),
                      ),
                    ),
                  ),
                ),
                Positioned.directional(
                  textDirection: Directionality.of(context),
                  top: height! / 99.0,
                  start: 0,
                  end: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [Expanded(child: placesAutoCompleteTextField())],
                  ),
                ),
              ],
            ),
          ),
        );
  }

  Set<Marker> myMarker() {
    _markers.clear();
    _markers.add(
      Marker(
        onDrag: (value) {
          print("on:Drag");
        },
        onDragStart: (value) {
          print("on:DragStart");
        },
        onDragEnd: (value) {
          print("onDragEnd");
        },
        markerId: MarkerId(Random().nextInt(10000).toString()),
        visible: false,
        position: LatLng(latlong!.latitude, latlong!.longitude),
        draggable: true,
      ),
    );
    return _markers;
  }

  Future<void> getLocation() async {
    if (mounted) {
      setState(() {
        isLocationFetching = true;
      });
    }

    print("🔵 getLocation() started - isLocationFetching: $isLocationFetching");
    print("center:${latlong!.latitude}-${latlong!.longitude}");
    latlong = LatLng(
      _cameraPosition.target.latitude,
      _cameraPosition.target.longitude,
    );

    try {
      final List<Address> placemarks = await geolocation
          .findAddressesFromCoordinates(
            Coordinates(latlong!.latitude, latlong!.longitude),
          );

      states = placemarks.first.adminArea ?? "";
      country = placemarks.first.countryName ?? "";
      pincode = placemarks.first.postalCode ?? "";
      latitude = latlong!.latitude.toString();
      longitude = latlong!.longitude.toString();
      area = placemarks.first.subLocality ?? "";

      areaRoadApartmentNameController.text = placemarks.first.subLocality ?? "";

      address = placemarks.first.addressLine ?? "";
      addressController = TextEditingController(
        text: placemarks.first.addressLine.toString(),
      );
      city = placemarks.first.locality ?? placemarks.first.subAdminArea!;
      cityController.text =
          placemarks.first.locality ?? placemarks.first.subAdminArea!;

      locationController.text = placemarks.first.addressLine.toString();
    } catch (e) {
      print("❌ Error fetching location: $e");
    } finally {
      if (mounted) {
        setState(() {
          isLocationFetching = false;
        });
      }
      print(
        "✅ getLocation() finished - isLocationFetching: $isLocationFetching",
      );
    }
  }
}
