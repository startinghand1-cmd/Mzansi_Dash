import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/data/model/locationByLatLongModel.dart';
import 'package:project/data/repositories/address/addressRepository.dart';
import 'package:project/utils/api.dart';
// import 'package:project/core/exceptions/apiMessageAndCodeException.dart';

/// States
abstract class GetLocationByLatLongState {}

class GetLocationByLatLongInitial extends GetLocationByLatLongState {}

class GetLocationByLatLongProgress extends GetLocationByLatLongState {}

class GetLocationByLatLongSuccess extends GetLocationByLatLongState {
  final LocationByLatLongModel locationByLatLongModel;

  GetLocationByLatLongSuccess({required this.locationByLatLongModel});
}

class GetLocationByLatLongFailure extends GetLocationByLatLongState {
  final String errorStatusCode;
  final String errorMessage;

  GetLocationByLatLongFailure(this.errorMessage, this.errorStatusCode);
}

/// Cubit
class GetLocationByLatLongCubit extends Cubit<GetLocationByLatLongState> {
  final AddressRepository _addressRepository;

  GetLocationByLatLongCubit(this._addressRepository)
      : super(GetLocationByLatLongInitial());

  Future<void> fetchLocationByLatLong(double latitude, double longitude) async {
    emit(GetLocationByLatLongProgress());

    try {
      final result = await _addressRepository.getLocationByLatLong(
        latitude,
        longitude,
      );

      emit(GetLocationByLatLongSuccess(locationByLatLongModel: result));
    } on ApiMessageAndCodeException catch (e) {
      emit(
        GetLocationByLatLongFailure(
          e.errorMessage,
          e.errorStatusCode ?? "500",
        ),
      );
    } catch (e) {
      emit(GetLocationByLatLongFailure(e.toString(), "500"));
    }
  }
}
