import 'package:project/data/model/cartModel.dart';
import 'package:project/data/model/sectionsModel.dart';
import 'package:project/data/repositories/cart/cartRepository.dart';
import 'package:project/utils/api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

//State
@immutable
abstract class GetCartState {}

class GetCartInitial extends GetCartState {}

class GetCart extends GetCartState {
  //to store cartDetails
  final List<CartModel> cartList;

  GetCart({required this.cartList});
}

class GetCartProgress extends GetCartState {
  GetCartProgress();
}

class GetCartSuccess extends GetCartState {
  final CartModel cartModel;
  GetCartSuccess(this.cartModel);
}

class GetCartFailure extends GetCartState {
  final String errorMessage, errorStatusCode;
  GetCartFailure(this.errorMessage, this.errorStatusCode);
}

class GetCartCubit extends Cubit<GetCartState> {
  final CartRepository _cartRepository;
  GetCartCubit(this._cartRepository) : super(GetCartInitial());

  //to getCart user
  getCartUser({String? userId, String? cityId, String? isDeliveryOrder}) {
    //emitting GetCartProgress state
    emit(GetCartProgress());
    //GetCart user with given user id details in api
    _cartRepository
        .getCartData(userId, cityId, isDeliveryOrder: isDeliveryOrder)
        .then((value) => emit(GetCartSuccess(value)))
        .catchError((e) {
          ApiMessageAndCodeException apiMessageAndCodeException = e;

          emit(
            GetCartFailure(
              apiMessageAndCodeException.errorMessage.toString(),
              apiMessageAndCodeException.errorStatusCode.toString(),
            ),
          );
        });
  }

  CartModel getCartModel() {
    if (state is GetCartSuccess) {
      return (state as GetCartSuccess).cartModel;
    } else {
      return CartModel();
    }
  }

  void clearCartModel() {
    if (state is GetCartSuccess) {
      emit(GetCartInitial());
    }
  }

  getProductDetailsData(String id, ProductDetails productDetails) {
    if (state is GetCartSuccess) {
      final cartModel = (state as GetCartSuccess).cartModel;

      // Check if data is not null before accessing
      if (cartModel.data != null && cartModel.data!.isNotEmpty) {
        return cartModel.data!
            .firstWhere(
              (element) => element.id == id,
              orElse: () => Data(productDetails: [productDetails]),
            )
            .productDetails;
      }
    }
    return [productDetails];
  }

  void updateCartList(CartModel cartModel) {
    emit(GetCartSuccess(cartModel));
  }

  String getDeliveryStatus() {
    if (state is GetCartSuccess) {
      final cartModel = (state as GetCartSuccess).cartModel;

      // Check if data array is not empty before accessing
      if (cartModel.data != null &&
          cartModel.data!.isNotEmpty &&
          cartModel.data![0].productDetails != null &&
          cartModel.data![0].productDetails!.isNotEmpty &&
          cartModel.data![0].productDetails![0].partnerDetails != null &&
          cartModel.data![0].productDetails![0].partnerDetails!.isNotEmpty) {
        return cartModel
            .data![0]
            .productDetails![0]
            .partnerDetails![0]
            .permissions!
            .deliveryOrders!;
      }
    }
    return '0';
  }

  String cartPartnerId() {
    if (state is GetCartSuccess) {
      final cartModel = (state as GetCartSuccess).cartModel;

      // Check if data array is not empty before accessing
      if (cartModel.data != null &&
          cartModel.data!.isNotEmpty &&
          cartModel.data![0].productDetails != null &&
          cartModel.data![0].productDetails!.isNotEmpty &&
          cartModel.data![0].productDetails![0].partnerDetails != null &&
          cartModel.data![0].productDetails![0].partnerDetails!.isNotEmpty) {
        return cartModel
            .data![0]
            .productDetails![0]
            .partnerDetails![0]
            .partnerId!;
      }
    }
    return '';
  }
}
