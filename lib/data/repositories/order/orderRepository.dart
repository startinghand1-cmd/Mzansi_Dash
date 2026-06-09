import 'package:project/data/model/orderLiveTrackingModel.dart';
import 'package:project/data/model/orderModel.dart';
import 'package:project/data/repositories/order/orderRemoteDataSource.dart';
import 'package:project/utils/api.dart';

class OrderRepository {
  static final OrderRepository _orderRepository = OrderRepository._internal();
  late OrderRemoteDataSource _orderRemoteDataSource;

  factory OrderRepository() {
    _orderRepository._orderRemoteDataSource = OrderRemoteDataSource();
    return _orderRepository;
  }
  OrderRepository._internal();

  //to getOrder
  Future<OrderModel> updateOrderStatus(String? status, String? orderId, String? reason) async {
    try {
      OrderModel result = await _orderRemoteDataSource.updateOrderStatus(status: status, orderId: orderId, reason: reason);
      return result;
    } on ApiMessageAndCodeException catch (e) {
      ApiMessageAndCodeException apiMessageAndCodeException = e;
      throw ApiMessageAndCodeException(errorMessage: apiMessageAndCodeException.errorMessage.toString(), errorStatusCode: apiMessageAndCodeException.errorStatusCode.toString());
    }  catch (e) {
      throw ApiMessageAndCodeException(errorMessage: e.toString());
    }
  }

  //to getOrderLiveTracking
  Future<OrderLiveTrackingModel> getOrderLiveTrackingData(String? orderId) async {
    try {
      OrderLiveTrackingModel result = await _orderRemoteDataSource.getOrderLiveTracing(orderId: orderId);
      return result;
    } on ApiMessageAndCodeException catch (e) {
      ApiMessageAndCodeException apiMessageAndCodeException = e;
      throw ApiMessageAndCodeException(errorMessage: apiMessageAndCodeException.errorMessage.toString(), errorStatusCode: apiMessageAndCodeException.errorStatusCode.toString());
    }  catch (e) {
      throw ApiMessageAndCodeException(errorMessage: e.toString());
    }
  }

  //to reOrder
  Future<Map<String, dynamic>> reOrderData(
      {String? orderId, String? cityId}) async {
        try{
    final result = await _orderRemoteDataSource.reOrder(
        orderId: orderId, cityId: cityId);
    return Map.from(result);
        } on ApiMessageAndCodeException catch (e) {
      ApiMessageAndCodeException apiMessageAndCodeException = e;
      throw ApiMessageAndCodeException(errorMessage: apiMessageAndCodeException.errorMessage.toString(), errorStatusCode: apiMessageAndCodeException.errorStatusCode.toString());
    }  catch (e) {
      throw ApiMessageAndCodeException(errorMessage: e.toString());
    }
  }
}
