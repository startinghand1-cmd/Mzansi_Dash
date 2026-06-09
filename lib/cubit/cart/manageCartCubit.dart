import 'package:project/data/model/additionalCharges.dart';
import 'package:project/data/repositories/cart/cartRepository.dart';
import 'package:project/data/model/cartModel.dart';
import 'package:project/utils/api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

//State
@immutable
abstract class ManageCartState {}

class ManageCartInitial extends ManageCartState {}

class ManageCart extends ManageCartState {
  //to manageCart
  final String? userId, productVariantId;

  ManageCart({this.userId, this.productVariantId});
}

class ManageCartProgress extends ManageCartState {
  ManageCartProgress();
}

class ManageCartSuccess extends ManageCartState {
  final List<Data> data;
  final String? totalQuantity, subTotal, taxPercentage, taxAmount;
  final double? overallAmount;
  final double? finalTotal;
  final List<String>? variantId;
  final List<AdditionalCharges>? additionalCharges;
  ManageCartSuccess(this.data, this.totalQuantity, this.subTotal, this.taxPercentage, this.taxAmount, this.overallAmount, this.finalTotal, this.variantId, this.additionalCharges);
}

class ManageCartFailure extends ManageCartState {
  final String errorMessage, errorStatusCode;
  ManageCartFailure(this.errorMessage, this.errorStatusCode);
}

class ManageCartCubit extends Cubit<ManageCartState> {
  final CartRepository _cartRepository;
  ManageCartCubit(this._cartRepository) : super(ManageCartInitial());

  //to manageCart user
  void manageCartUser({String? userId, String? productVariantId, String? isSavedForLater, String? qty, String? addOnId, String? addOnQty, String? cityId, String? isDeliveryOrder}) {
    //emitting manageCartProgress state
    emit(ManageCartProgress());
    //manageCart
    _cartRepository
        .manageCartData(
      userId: userId,
      productVariantId: productVariantId,
      isSavedForLater: isSavedForLater,
      qty: qty,
      addOnId: addOnId,
      addOnQty: addOnQty,
      cityId: cityId,
      isDeliveryOrder: isDeliveryOrder,
    )
        .then((result) {
      //success
      emit(ManageCartSuccess(
          (result['cart'] as List).map((e) => Data.fromJson(e)).toList(),
          result['data']['total_quantity'],
          result['data']['sub_total'],
          result['data']['tax_percentage'],
          result['data']['tax_amount'],
          double.parse(result['data']['overall_amount']),
          result['data']['final_total'] == null ? 0 : double.parse(result['data']['final_total'].toString()),
          result['data']['variant_id'],
          (result['cart'] as List).map((e) => AdditionalCharges.fromJson(e)).toList()));
    }).catchError((e) {
      //failure
      if (e is ApiMessageAndCodeException) {
        emit(ManageCartFailure(e.errorMessage.toString(), e.errorStatusCode.toString()));
      } else {
        emit(ManageCartFailure(e.toString(), ""));
      }
    });
  }
}
