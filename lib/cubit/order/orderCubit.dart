import 'package:project/data/model/orderModel.dart';
import 'package:project/utils/api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/utils/apiBodyParameterLabels.dart';

@immutable
abstract class OrderState {}

class OrderInitial extends OrderState {}

class OrderProgress extends OrderState {}

class OrderSuccess extends OrderState {
  final List<OrderModel> orderList;
  final int totalData;
  final bool hasMore;
  OrderSuccess(this.orderList, this.totalData, this.hasMore);
}

class OrderFailure extends OrderState {
  final String errorMessage, errorStatusCode;
  OrderFailure(this.errorMessage, this.errorStatusCode);
}

String? totalHasMore;

class OrderCubit extends Cubit<OrderState> {
  OrderCubit() : super(OrderInitial());
  Future<List<OrderModel>> _fetchData({
    required String limit,
    String? offset,
    required String? userId,
    String? id,
    String? activeStatus,
  }) async {
    try {
      print('============ ORDER FETCH DEBUG START ============');
      print('📋 Fetching orders with parameters:');
      print('  - limit: $limit');
      print('  - offset: ${offset ?? "null"}');
      print('  - userId: $userId');
      print('  - id: ${id ?? "null"}');
      print('  - activeStatus: ${activeStatus ?? "null"}');

      //body of post request
      final body = {
        limitKey: limit,
        offsetKey: offset ?? "",
        userIdKey: userId,
        idKey: id ?? "",
      };

      if (offset == null) {
        body.remove(offset);
      }
      if (activeStatus != null) {
        body[activeStatusKey] = activeStatus;
      }

      print('📦 Request Body: $body');
      print('🌐 API URL: ${Api.getOrdersUrl}');
      print('🔑 Using Token: true');

      final result = await Api.post(
        body: body,
        url: Api.getOrdersUrl,
        token: true,
        errorCode: true,
      );

      print('✅ API Response received successfully');
      print('📊 Total orders: ${result['total']}');
      print('📝 Data length: ${(result['data'] as List).length}');
      print('============ ORDER FETCH DEBUG END ============\n');

      totalHasMore = result['total'].toString();
      return (result['data'] as List)
          .map((e) => OrderModel.fromJson(e))
          .toList();
    } catch (e) {
      print('❌ ============ ORDER FETCH ERROR ============');
      print('Error Type: ${e.runtimeType}');
      print('Error Details: $e');
      if (e is ApiMessageAndCodeException) {
        print('Error Message: ${e.errorMessage}');
        print('Error Status Code: ${e.errorStatusCode}');
      }
      print('============ ORDER FETCH ERROR END ============\n');

      // Wrap any non-API exceptions into ApiMessageAndCodeException to avoid type cast crashes
      if (e is ApiMessageAndCodeException) {
        throw ApiMessageAndCodeException(
          errorMessage: e.errorMessage,
          errorStatusCode: e.errorStatusCode,
        );
      }
      throw ApiMessageAndCodeException(errorMessage: e.toString());
    }
  }

  void fetchOrder(String limit, String userId, String id, String activeStatus) {
    print('\n🟡 ============ FETCH ORDER CALLED ============');
    print('Parameters: limit=$limit, userId=$userId, id=$id, activeStatus=$activeStatus');
    print('⏳ Emitting OrderProgress state...');

    emit(OrderProgress());
    _fetchData(limit: limit, userId: userId, id: id, activeStatus: activeStatus)
        .then((value) {
          print('✅ Data fetched successfully');
          final List<OrderModel> usersDetails = value;
          final total = int.parse(totalHasMore!);
          print('📊 Total orders fetched: ${usersDetails.length}');
          print('📈 Total available: $total');
          print('📍 Has more: ${total > usersDetails.length}');
          print('✅ Emitting OrderSuccess state...');

          emit(OrderSuccess(usersDetails, total, total > usersDetails.length));
          print('🟡 ============ FETCH ORDER END ============\n');
        })
        .catchError((e) {
          print('❌ Fetch order failed in catchError');
          print('Error type: ${e.runtimeType}');
          print('Error details: $e');

          // Ensure we can emit a consistent failure even when e is a _TypeError, etc.
          final ApiMessageAndCodeException apiMessageAndCodeException =
              e is ApiMessageAndCodeException
                  ? e
                  : ApiMessageAndCodeException(errorMessage: e.toString());

          print('❌ Emitting OrderFailure state...');
          print('Error Message: ${apiMessageAndCodeException.errorMessage}');
          print('Error Status Code: ${apiMessageAndCodeException.errorStatusCode ?? "N/A"}');

          emit(
            OrderFailure(
              apiMessageAndCodeException.errorMessage.toString(),
              apiMessageAndCodeException.errorStatusCode?.toString() ?? "",
            ),
          );
          print('🟡 ============ FETCH ORDER END (WITH ERROR) ============\n');
        });
  }

  void fetchMoreOrderData(
    String limit,
    String? userId,
    String? id,
    String? activeStatus,
  ) {
    print('\n🟠 ============ FETCH MORE ORDER DATA CALLED ============');
    final currentOffset = (state as OrderSuccess).orderList.length.toString();
    print('Parameters: limit=$limit, userId=$userId, id=$id, activeStatus=$activeStatus');
    print('📍 Current offset: $currentOffset');

    _fetchData(
          limit: limit,
          offset: currentOffset,
          userId: userId,
          id: id,
          activeStatus: activeStatus,
        )
        .then((value) {
          print('✅ More data fetched successfully');
          final oldState = (state as OrderSuccess);
          final List<OrderModel> usersDetails = value;
          final List<OrderModel> updatedUserDetails = List.from(
            oldState.orderList,
          );
          updatedUserDetails.addAll(usersDetails);
          print('📊 New orders fetched: ${usersDetails.length}');
          print('📈 Total orders now: ${updatedUserDetails.length}');
          print('📍 Has more: ${oldState.totalData > updatedUserDetails.length}');
          print('✅ Emitting updated OrderSuccess state...');

          emit(
            OrderSuccess(
              updatedUserDetails,
              oldState.totalData,
              oldState.totalData > updatedUserDetails.length,
            ),
          );
          print('🟠 ============ FETCH MORE ORDER DATA END ============\n');
        })
        .catchError((e) {
          print('❌ Fetch more order data failed in catchError');
          print('Error type: ${e.runtimeType}');
          print('Error details: $e');

          final ApiMessageAndCodeException apiMessageAndCodeException =
              e is ApiMessageAndCodeException
                  ? e
                  : ApiMessageAndCodeException(errorMessage: e.toString());

          print('❌ Emitting OrderFailure state...');
          print('Error Message: ${apiMessageAndCodeException.errorMessage}');
          print('Error Status Code: ${apiMessageAndCodeException.errorStatusCode ?? "N/A"}');

          emit(
            OrderFailure(
              apiMessageAndCodeException.errorMessage.toString(),
              apiMessageAndCodeException.errorStatusCode?.toString() ?? "",
            ),
          );
          print('🟠 ============ FETCH MORE ORDER DATA END (WITH ERROR) ============\n');
        });
  }

  bool hasMoreData() {
    if (state is OrderSuccess) {
      return (state as OrderSuccess).hasMore;
    } else {
      return false;
    }
  }

  void updateOrderRateData(OrderModel orderModel) {
    if (state is OrderSuccess) {
      List<OrderModel> currentOrder = (state as OrderSuccess).orderList;
      bool hasMore = (state as OrderSuccess).hasMore;
      int totalData = (state as OrderSuccess).totalData;
      int i = currentOrder.indexWhere((element) => element.id == orderModel.id);
      currentOrder[i] = orderModel;

      emit(
        OrderSuccess(List<OrderModel>.from(currentOrder), totalData, hasMore),
      );
    }
  }
}
