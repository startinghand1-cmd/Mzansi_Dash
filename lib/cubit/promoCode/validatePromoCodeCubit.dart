import 'package:flutter/foundation.dart';
import 'package:project/utils/api.dart';
import 'package:project/data/repositories/promoCode/promoCodeRepository.dart';
import 'package:project/data/model/promoCodeValidateModel.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class ValidatePromoCodeState {}

class ValidatePromoCodeIntial extends ValidatePromoCodeState {}

class ValidatePromoCodeFetchInProgress extends ValidatePromoCodeState {}

class ValidatePromoCodeFetchSuccess extends ValidatePromoCodeState {
  final PromoCodeValidateModel? promoCodeValidateModel;

  ValidatePromoCodeFetchSuccess({this.promoCodeValidateModel});
}

class ValidatePromoCodeFetchFailure extends ValidatePromoCodeState {
  final String errorMessage, errorStatusCode;
  ValidatePromoCodeFetchFailure(this.errorMessage, this.errorStatusCode);
}

class ValidatePromoCodeCubit extends Cubit<ValidatePromoCodeState> {
  final PromoCodeRepository _validatePromoCodeRepository;
  ValidatePromoCodeCubit(this._validatePromoCodeRepository)
    : super(ValidatePromoCodeIntial());

  // Reset promo code state
  void resetPromoCode() {
    emit(ValidatePromoCodeIntial());
  }

  //to ValidatePromoCode
  void getValidatePromoCode(
    String? promoCode,
    String? userId,
    String? finalTotal,
    String? walletBalanceUsed,
    String? partnerId,
  ) {
    if (kDebugMode) {
      print('Validate Promo Code Cubit Called');
      print('Promo Code: $promoCode');
      print('User ID: $userId');
      print('Final Total: $finalTotal');
      print('Wallet Balance Used: $walletBalanceUsed');
      print('Partner ID: $partnerId');
    }

    //emitting ValidatePromoCodeFetchInProgress state
    emit(ValidatePromoCodeFetchInProgress());
    //ValidatePromoCode
    _validatePromoCodeRepository
        .validatePromoCodeData(
          promoCode: promoCode,
          userId: userId,
          finalTotal: finalTotal,
          walletBalanceUsed: walletBalanceUsed,
          partnerId: partnerId,
        )
        .then(
          (value) => emit(
            ValidatePromoCodeFetchSuccess(promoCodeValidateModel: value),
          ),
        )
        .catchError((e) {
          ApiMessageAndCodeException apiMessageAndCodeException = e;

          emit(
            ValidatePromoCodeFetchFailure(
              apiMessageAndCodeException.errorMessage.toString(),
              apiMessageAndCodeException.errorStatusCode.toString(),
            ),
          );
        });
  }
}
