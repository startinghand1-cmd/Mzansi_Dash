import 'package:project/data/model/orderModel.dart';
import 'package:project/utils/api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/utils/apiBodyParameterLabels.dart';

@immutable
abstract class ActiveOrderState {}

class ActiveOrderInitial extends ActiveOrderState {}

class ActiveOrderProgress extends ActiveOrderState {}

class ActiveOrderSuccess extends ActiveOrderState {
  final List<OrderModel> activeOrderList;
  final int totalData;
  final bool hasMore;
  ActiveOrderSuccess(this.activeOrderList, this.totalData, this.hasMore);
}

class ActiveOrderFailure extends ActiveOrderState {
  final String errorMessage, errorStatusCode;
  ActiveOrderFailure(this.errorMessage, this.errorStatusCode);
}

String? totalHasMore;

class ActiveOrderCubit extends Cubit<ActiveOrderState> {
  ActiveOrderCubit() : super(ActiveOrderInitial());
  Future<List<OrderModel>> _fetchData({
    required String limit,
    String? offset,
    required String? userId,
    String? id,
    String? activeStatus,
    String? isSelfPickup
  }) async {
    try {
      
      //body of post request
      final body = {
        limitKey: limit,
        offsetKey: offset ?? "",
        userIdKey: userId,
        idKey: id ?? "",
        isSelfPickUpKey: isSelfPickup ?? ""
      };

      if (offset == null) {
        body.remove(offset);
      }
      if(activeStatus!=null){
        body[activeStatusKey] = activeStatus;
      }
      final result = await Api.post(body: body, url: Api.getOrdersUrl, token: true, errorCode: true);

      // ========== DEBUGGING LOGS ==========
      print("╔════════════════════════════════════════════════════════════");
      print("║ 🔍 ACTIVE ORDERS API RESPONSE DEBUG");
      print("╠════════════════════════════════════════════════════════════");
      print("║ 📡 URL: ${Api.getOrdersUrl}");
      print("║ 📤 Request Body: $body");
      print("╠════════════════════════════════════════════════════════════");
      print("║ 📥 Full Response: $result");
      print("╠════════════════════════════════════════════════════════════");
      print("║ 📊 Total Orders: ${result['total']}");

      if (result['data'] != null && result['data'] is List) {
        final dataList = result['data'] as List;
        print("║ 📦 Number of Orders in Response: ${dataList.length}");

        for (int i = 0; i < dataList.length; i++) {
          final order = dataList[i];
          print("║");
          print("║ ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
          print("║ 📋 Order #${i + 1}:");
          print("║   • Order ID: ${order['id']}");
          print("║   • Active Status: ${order['active_status']}");

          // Check orderItems
          if (order['order_items'] != null) {
            if (order['order_items'] is List) {
              final items = order['order_items'] as List;
              print("║   • Order Items Count: ${items.length}");

              if (items.isEmpty) {
                print("║   ⚠️  WARNING: orderItems is EMPTY!");
              } else {
                for (int j = 0; j < items.length; j++) {
                  final item = items[j];
                  print("║     ├─ Item #${j + 1}:");
                  print("║     │  • Product Name: ${item['name'] ?? 'N/A'}");
                  print("║     │  • Quantity: ${item['quantity'] ?? 'N/A'}");

                  // Check partnerDetails
                  if (item['partner_details'] != null) {
                    if (item['partner_details'] is List) {
                      final partnerList = item['partner_details'] as List;
                      print("║     │  • Partner Details Count: ${partnerList.length}");

                      if (partnerList.isEmpty) {
                        print("║     │  ⚠️  WARNING: partnerDetails is EMPTY!");
                      } else {
                        print("║     │  • Partner Name: ${partnerList[0]['partner_name'] ?? 'N/A'}");
                      }
                    }
                  } else {
                    print("║     │  ⚠️  WARNING: partner_details is NULL!");
                  }
                }
              }
            }
          } else {
            print("║   ⚠️  WARNING: order_items is NULL!");
          }
        }
      } else {
        print("║ ⚠️  WARNING: 'data' is NULL or not a List!");
      }

      print("╚════════════════════════════════════════════════════════════");
      // ========== END DEBUGGING LOGS ==========

      totalHasMore = result['total'].toString();
      return (result['data'] as List).map((e) => OrderModel.fromJson(e)).toList();
    } catch (e) {
      
      ApiMessageAndCodeException apiMessageAndCodeException = e as ApiMessageAndCodeException;
      throw ApiMessageAndCodeException(errorMessage: apiMessageAndCodeException.errorMessage, errorStatusCode: apiMessageAndCodeException.errorStatusCode);
    }
  }

  void fetchActiveOrder(String limit, String userId, String id, String activeStatus, String isSelfPickup) {
    emit(ActiveOrderProgress());
    _fetchData(limit: limit, userId: userId, id: id, activeStatus: activeStatus, isSelfPickup: isSelfPickup).then((value) {
      final List<OrderModel> usersDetails = value;
      final total =  int.parse(totalHasMore!);
      emit(ActiveOrderSuccess(
        usersDetails,
        total,
        total > usersDetails.length,
      ));
    }).catchError((e) {
      ApiMessageAndCodeException apiMessageAndCodeException = e;
      
      emit(ActiveOrderFailure(apiMessageAndCodeException.errorMessage.toString(), apiMessageAndCodeException.errorStatusCode.toString()));
    });
  }

  void fetchMoreActiveOrderData(String limit, String? userId, String? id, String? activeStatus, String? isSelfPickup) {
    _fetchData(limit: limit, offset: (state as ActiveOrderSuccess).activeOrderList.length.toString(), userId: userId, id: id, activeStatus: activeStatus, isSelfPickup: isSelfPickup).then((value) {
      
      final oldState = (state as ActiveOrderSuccess);
      final List<OrderModel> usersDetails = value;
      final List<OrderModel> updatedUserDetails = List.from(oldState.activeOrderList);
      updatedUserDetails.addAll(usersDetails);
      emit(ActiveOrderSuccess(updatedUserDetails, oldState.totalData, oldState.totalData > updatedUserDetails.length));
    }).catchError((e) {
      ApiMessageAndCodeException apiMessageAndCodeException = e;
      
      emit(ActiveOrderFailure(apiMessageAndCodeException.errorMessage.toString(), apiMessageAndCodeException.errorStatusCode.toString()));
    });
  }

  bool hasMoreData() {
    if (state is ActiveOrderSuccess) {
      return (state as ActiveOrderSuccess).hasMore;
    } else {
      return false;
    }
  }
}
