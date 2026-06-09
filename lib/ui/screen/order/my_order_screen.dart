import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:project/app/routes.dart';
import 'package:project/cubit/address/cityDeliverableCubit.dart';
import 'package:project/cubit/auth/authCubit.dart';
import 'package:project/cubit/order/reOrderCubit.dart';
import 'package:project/data/model/addOnsDataModel.dart';
import 'package:project/cubit/order/orderCubit.dart';
import 'package:project/cubit/order/updateOrderStatusCubit.dart';
import 'package:project/data/model/orderModel.dart';
import 'package:project/cubit/systemConfig/systemConfigCubit.dart';
import 'package:project/data/repositories/order/orderRepository.dart';
import 'package:project/ui/screen/cart/cart_screen.dart';
import 'package:project/ui/screen/settings/no_internet_screen.dart';
import 'package:project/ui/styles/dashLine.dart';
import 'package:project/ui/widgets/simmer/myOrderSimmer.dart';
import 'package:project/ui/widgets/noDataContainer.dart';
import 'package:project/ui/widgets/smallButtomContainer.dart';
import 'package:project/utils/apiBodyParameterLabels.dart';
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
import 'package:flutter_svg/svg.dart';
import 'dart:ui' as ui;

import 'package:project/utils/internetConnectivity.dart';
import 'package:intl/intl.dart';

class MyOrderScreen extends StatefulWidget {
  const MyOrderScreen({Key? key}) : super(key: key);

  @override
  MyOrderScreenState createState() => MyOrderScreenState();
  static Route<dynamic> route(RouteSettings routeSettings) {
    return CupertinoPageRoute(builder: (_) => const MyOrderScreen());
  }
}

class MyOrderScreenState extends State<MyOrderScreen> {
  double? width, height;
  ScrollController orderController = ScrollController();
  List<ConnectivityResult> _connectionStatus = [ConnectivityResult.none];
  final Connectivity _connectivity = Connectivity();
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  RegExp regex = RegExp(r'([^\d]00)(?=[^\d]|$)');
  bool enableList = false;
  int? _selectedIndex;
  String? reason = "";
  var inputFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

  var outputFormat = DateFormat('dd,MMMM yyyy hh:mm a');

  @override
  void initState() {
    super.initState();
    print('\n🟢 ============ MY ORDER SCREEN INIT ============');

    CheckInternet.initConnectivity().then((List<ConnectivityResult> results) {
      if (results.isNotEmpty) {
        setState(() {
          _connectionStatus = results;
        });
        print('📶 Connectivity Status: $results');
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
          print('📶 Connectivity Changed: $value');
        });
      }
    });
    orderController.addListener(orderScrollListener);
    Future.delayed(Duration.zero, () {
      final userId = context.read<AuthCubit>().getId();
      print('👤 User ID from AuthCubit: $userId');
      print('📄 Per Page: $perPage');
      print('🚀 Initiating fetchOrder...');

      context.read<OrderCubit>().fetchOrder(
        perPage,
        userId,
        "",
        "",
      );
    });
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    print('🟢 ============ MY ORDER SCREEN INIT END ============\n');
  }

  orderScrollListener() {
    if (orderController.position.maxScrollExtent == orderController.offset) {
      print('\n📜 ============ SCROLL TO BOTTOM DETECTED ============');
      final hasMore = context.read<OrderCubit>().hasMoreData();
      print('Has More Data: $hasMore');

      if (hasMore) {
        final userId = context.read<AuthCubit>().getId();
        print('👤 User ID: $userId');
        print('📄 Per Page: $perPage');
        print('🚀 Fetching more orders...');

        context.read<OrderCubit>().fetchMoreOrderData(
          perPage,
          userId,
          "",
          "",
        );
      } else {
        print('⏹️ No more data to fetch');
      }
      print('📜 ============ SCROLL LISTENER END ============\n');
    }
  }

  onChanged(int position, StateSetter setState) {

    setState(() {
      _selectedIndex = position;
      enableList = !enableList;
      
    });
  }

  Widget selectType(StateSetter setState) {
    return Container(
      decoration: DesignConfig.boxDecorationContainerCardShadow(
        Theme.of(context).colorScheme.onSurface,
        shadow,
        10.0,
        0.0,
        0.0,
        10.0,
        0.0,
      ),
      margin: EdgeInsetsDirectional.only(top: height! / 99.0),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                enableList = !enableList;
              });
            },
            child: Container(
              decoration: DesignConfig.boxDecorationContainer(
                textFieldBackground,
                10.0,
              ),
              padding: EdgeInsetsDirectional.only(
                start: width! / 40.0,
                end: width! / 99.0,
                top: height! / 99.0,
                bottom: height! / 99.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _selectedIndex != null
                          ? reasonList[_selectedIndex!]
                          : UiUtils.getTranslatedLabel(
                            context,
                            selectReasonLabel,
                          ),
                      style: TextStyle(
                        fontSize: 12.0,
                        color: Theme.of(context).colorScheme.onSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(
                    enableList ? Icons.expand_less : Icons.expand_more,
                    size: 24.0,
                    color: Theme.of(context).colorScheme.onSecondary,
                  ),
                ],
              ),
            ),
          ),
          enableList
              ? Column(
                children: List.generate(reasonList.length, (position) {
                  return InkWell(
                    onTap: () {
                      onChanged(position, setState);
                      reason = reasonList[position];
                    },
                    child: Container(
                      padding: EdgeInsetsDirectional.only(
                        start: width! / 40.0,
                        end: width! / 40.0,
                        top: height! / 99.0,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reasonList[position],
                            style: TextStyle(
                              fontSize: 12.0,
                              color: Theme.of(context).colorScheme.onSecondary,
                            ),
                          ),
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              top: height! / 99.0,
                            ),
                            child: Divider(
                              color: lightFont.withValues(alpha: 0.10),
                              height: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              )
              : Container(),
        ],
      ),
    );
  }

  Future cancel(BuildContext context, String? status, String? orderId) {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return AlertDialog(
              shape: DesignConfig.setRoundedBorder(
                Theme.of(context).colorScheme.onSurface,
                25.0,
                false,
              ),

              content: SizedBox(
                height: enableList ? height! / 1.32 : height! / 1.62,
                child: Column(
                  children: [
                    SvgPicture.asset(DesignConfig.setSvgPath("order_cancel")),
                    Text(
                      UiUtils.getTranslatedLabel(context, heyWaitLabel),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSecondary,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5.0),
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: width! / 20.0,
                        end: width! / 20.0,
                      ),
                      child: Text(
                        UiUtils.getTranslatedLabel(
                          context,
                          cancelDialogSubTitleLabel,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    SizedBox(height: height! / 40.0),
                    selectType(setState),
                    (reason == "" || reason!.isEmpty)
                        ? Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: width! / 20.0,
                            end: width! / 20.0,
                          ),
                          child: Text(
                            UiUtils.getTranslatedLabel(
                              context,
                              pleaseSelectReasonLabel,
                            ),
                            textAlign: TextAlign.left,
                            maxLines: 2,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        )
                        : const SizedBox(),
                    BlocConsumer<
                      UpdateOrderStatusCubit,
                      UpdateOrderStatusState
                    >(
                      bloc: context.read<UpdateOrderStatusCubit>(),
                      listener: (context, state) {
                        if (state is UpdateOrderStatusSuccess) {
                          context.read<OrderCubit>().updateOrderRateData(
                            state.orderModel,
                          );
                          Navigator.of(context, rootNavigator: true).pop(true);
                        }
                      },
                      builder: (context, state) {
                        print(state.toString());
                        if (state is UpdateOrderStatusFailure) {
                          return Column(
                            children: [
                              Text(
                                state.errorMessage,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: InkWell(
                                      onTap: () {
                                        Navigator.of(
                                          context,
                                          rootNavigator: true,
                                        ).pop(true);
                                      },
                                      child: Container(
                                        margin: EdgeInsetsDirectional.only(
                                          top: height! / 99.0,
                                          end: width! / 99.0,
                                        ),
                                        width: width!,
                                        padding: EdgeInsetsDirectional.only(
                                          top: height! / 65.0,
                                          bottom: height! / 65.0,
                                        ),
                                        decoration:
                                            DesignConfig.boxDecorationContainerBorder(
                                              Theme.of(
                                                context,
                                              ).colorScheme.onSecondary,
                                              Theme.of(
                                                context,
                                              ).colorScheme.onSurface,
                                              100.0,
                                            ),
                                        child: Text(
                                          UiUtils.getTranslatedLabel(
                                            context,
                                            cancelLabel,
                                          ),
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          style: TextStyle(
                                            color:
                                                Theme.of(
                                                  context,
                                                ).colorScheme.onSecondary,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        } else {
                          return Row(
                            children: [
                              Expanded(
                                flex: 1,
                                child: InkWell(
                                  onTap: () {
                                    Navigator.of(
                                      context,
                                      rootNavigator: true,
                                    ).pop(true);
                                  },
                                  child: Container(
                                    margin: EdgeInsetsDirectional.only(
                                      top: height! / 99.0,
                                      end: width! / 99.0,
                                    ),
                                    width: width!,
                                    padding: EdgeInsetsDirectional.only(
                                      top: height! / 65.0,
                                      bottom: height! / 65.0,
                                    ),
                                    decoration:
                                        DesignConfig.boxDecorationContainerBorder(
                                          Theme.of(
                                            context,
                                          ).colorScheme.secondary,
                                          Theme.of(
                                            context,
                                          ).colorScheme.onSurface,
                                          100.0,
                                        ),
                                    child: Text(
                                      UiUtils.getTranslatedLabel(
                                        context,
                                        noLabel,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color:
                                            Theme.of(
                                              context,
                                            ).colorScheme.onSecondary,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: InkWell(
                                  onTap: () {
                                    if (reason == "" || reason!.isEmpty) {
                                    } else {
                                      context
                                          .read<UpdateOrderStatusCubit>()
                                          .getUpdateOrderStatus(
                                            status: status,
                                            orderId: orderId,
                                            reason: reason,
                                          );
                                    }
                                  },
                                  child: Container(
                                    margin: EdgeInsetsDirectional.only(
                                      top: height! / 99.0,
                                    ),
                                    width: width!,
                                    padding: EdgeInsetsDirectional.only(
                                      top: height! / 65.0,
                                      bottom: height! / 65.0,
                                    ),
                                    decoration:
                                        DesignConfig.boxDecorationContainer(
                                          Theme.of(context).colorScheme.error,
                                          100.0,
                                        ),
                                    child: Text(
                                      UiUtils.getTranslatedLabel(
                                        context,
                                        cancelOrderLabel,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      style: const TextStyle(
                                        color: white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future paymentFailed(BuildContext context) {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: DesignConfig.setRounded(25.0),

          content: SizedBox(
            height: height! / 2.0,
            child: Column(
              children: [
                SvgPicture.asset(DesignConfig.setSvgPath("payment_failed")),
                Text(
                  UiUtils.getTranslatedLabel(context, paymentFailedLabel),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSecondary,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5.0),
                Text(
                  UiUtils.getTranslatedLabel(
                    context,
                    paymentFailedSubTitleLabel,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: height! / 40.0),
                InkWell(
                  onTap: () {
                    Navigator.of(context, rootNavigator: true).pop(true);
                  },
                  child: Container(
                    margin: EdgeInsetsDirectional.only(
                      top: height! / 99.0,
                      end: width! / 99.0,
                    ),
                    width: width!,
                    padding: EdgeInsetsDirectional.only(
                      top: height! / 65.0,
                      bottom: height! / 65.0,
                    ),
                    decoration: DesignConfig.boxDecorationContainer(
                      Theme.of(context).colorScheme.secondary,
                      100.0,
                    ),
                    child: Text(
                      UiUtils.getTranslatedLabel(context, tryAgainLabel),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: const TextStyle(
                        color: white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  bool isStatusAfter(String currentStatus, String compareStatus) {
    // Define the order of the statuses
    List<String> statusOrder = [
      pendingKey,
      confirmedKey,
      preparingKey,
      readyForPickupKey,
      outForDeliveryKey,
    ];

    int currentIndex = statusOrder.indexOf(currentStatus);
    int compareIndex = statusOrder.indexOf(compareStatus);

    // Return true if currentStatus comes after compareStatus in the list
    return compareIndex > currentIndex;
  }

  Widget noOrder() {
    return NoDataContainer(
      image: "empty_order",
      title: UiUtils.getTranslatedLabel(context, noOrderYetLabel),
      subTitle: UiUtils.getTranslatedLabel(context, noOrderYetSubTitleLabel),
      width: width!,
      height: height!,
    );
  }

  Widget myOrder() {
    return BlocConsumer<OrderCubit, OrderState>(
      bloc: context.read<OrderCubit>(),
      listener: (context, state) {
        print('\n🔔 ============ ORDER STATE CHANGE (LISTENER) ============');
        print('State Type: ${state.runtimeType}');

        if (state is OrderFailure) {
          print('❌ Order Failure Detected');
          print('Error Message: ${state.errorMessage}');
          print('Error Status Code: ${state.errorStatusCode}');

          if (state.errorStatusCode.toString() == "102") {
            print('⚠️ Status Code 102 - Triggering reLogin');
            reLogin(context);
          }
        } else if (state is OrderSuccess) {
          print('✅ Order Success');
          print('Total Orders: ${state.orderList.length}');
          print('Has More: ${state.hasMore}');
        }
        print('🔔 ============ ORDER STATE CHANGE END ============\n');
      },
      builder: (context, state) {
        print('\n🎨 ============ ORDER BUILDER TRIGGERED ============');
        print('Building UI for state: ${state.runtimeType}');

        if (state is OrderProgress || state is OrderInitial) {
          print('⏳ Showing shimmer loading...');
          print('🎨 ============ ORDER BUILDER END ============\n');
          return MyOrderSimmer(length: 5, width: width!, height: height!);
        }
        if (state is OrderFailure) {
          print('❌ Building failure UI');
          print('Error Message: ${state.errorMessage}');
          print('Error Status Code: ${state.errorStatusCode}');
          print('🎨 ============ ORDER BUILDER END ============\n');

          return (state.errorMessage.toString() == "No Order(s) Found !" ||
                  state.errorStatusCode.toString() == "102")
              ? noOrder()
              : Center(
                child: Text(
                  state.errorMessage.toString(),
                  textAlign: TextAlign.center,
                ),
              );
        }
        final orderList = (state as OrderSuccess).orderList;
        final hasMore = state.hasMore;
        print('✅ Building success UI with ${orderList.length} orders');
        print('🎨 ============ ORDER BUILDER END ============\n');

        return orderList.isEmpty
            ? noOrder()
            : SizedBox(
              height: height! / 1.1,
              child: ListView.builder(
                shrinkWrap: true,
                controller: orderController,
                physics: const BouncingScrollPhysics(),
                itemCount: orderList.length,
                itemBuilder: (BuildContext context, index) {
                  List<bool> cancelStatus = [];
                  List<String> cancelStatusType = [];
                  int k = 0;
                  if (!((orderList[index].orderItems?.isNotEmpty) ?? false) ||
                      !(((orderList[index]
                              .orderItems
                              ?.first
                              .partnerDetails
                              ?.isNotEmpty) ??
                          false))) {
                    return const SizedBox.shrink();
                  }
                  for (
                    int j = 0;
                    j < orderList[index].orderItems!.length;
                    j++
                  ) {
                    if (orderList[index].orderItems![j].isCancelable == "1") {
                      cancelStatus.add(true);
                      cancelStatusType.add(
                        orderList[index].orderItems![j].cancelableTill!,
                      );
                    } else {
                      cancelStatus.add(false);
                      cancelStatusType.add(
                        orderList[index].orderItems![j].cancelableTill!,
                      );
                    }
                  }
                  var status = "";
                  if (orderList[index].activeStatus == deliveredKey) {
                    status = UiUtils.getTranslatedLabel(
                      context,
                      deliveredLabel,
                    );
                  } else if (orderList[index].activeStatus == pendingKey) {
                    status = UiUtils.getTranslatedLabel(
                      context,
                      pendingLbLabel,
                    );
                  } else if (orderList[index].activeStatus == waitingKey) {
                    status = UiUtils.getTranslatedLabel(
                      context,
                      awaitingLbLabel,
                    );
                  } else if (orderList[index].activeStatus == receivedKey) {
                    status = UiUtils.getTranslatedLabel(
                      context,
                      pendingLbLabel,
                    );
                  } else if (orderList[index].activeStatus ==
                      outForDeliveryKey) {
                    status = UiUtils.getTranslatedLabel(
                      context,
                      outForDeliveryLbLabel,
                    );
                  } else if (orderList[index].activeStatus == confirmedKey) {
                    status = UiUtils.getTranslatedLabel(
                      context,
                      confirmedLbLabel,
                    );
                  } else if (orderList[index].activeStatus == cancelledKey) {
                    status = UiUtils.getTranslatedLabel(context, cancelLabel);
                  } else if (orderList[index].activeStatus == preparingKey) {
                    status = UiUtils.getTranslatedLabel(
                      context,
                      preparingLbLabel,
                    );
                  } else if (orderList[index].activeStatus ==
                      readyForPickupKey) {
                    status = UiUtils.getTranslatedLabel(context, pickupLabel);
                  } else if (orderList[index].activeStatus == draftKey) {
                    status = UiUtils.getTranslatedLabel(context, draftLabel);
                  } else {
                    status = "";
                  }
                  var inputDate = inputFormat.parse(
                    orderList[index].dateAdded!,
                  ); // <-- dd/MM 24H format
                  var outputDate = outputFormat.format(inputDate);
                  return hasMore && index == (orderList.length - 1)
                      ? Center(
                        child: CircularProgressIndicator(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      )
                      : BlocProvider(
                        create: (context) => ReOrderCubit(OrderRepository()),
                        child: Builder(
                          builder: (context) {
                            return GestureDetector(
                              onTap: () {
                                print(orderList[index].activeStatus);
                                Navigator.of(context).pushNamed(
                                  Routes.orderDetail,
                                  arguments: {
                                    'id': orderList[index].id!,
                                    'riderId': orderList[index].riderId!,
                                    'riderName': orderList[index].riderName!,
                                    'riderRating':
                                        orderList[index].riderRating!,
                                    'riderImage': orderList[index].riderImage!,
                                    'riderMobile':
                                        orderList[index].riderMobile!,
                                    'riderNoOfRating':
                                        orderList[index].riderNoOfRatings!,
                                    'isSelfPickup':
                                        orderList[index].isSelfPickUp!,
                                    'from':
                                        orderList[index].activeStatus ==
                                                "delivered"
                                            ? 'orderDeliverd'
                                            : 'orderDetail',
                                  },
                                );
                              },
                              child: Container(
                                padding: EdgeInsetsDirectional.only(
                                  start: 0.0,
                                  top: 0,
                                  end: 0,
                                  bottom: height! / 80.0,
                                ),

                                width: width!,
                                margin: EdgeInsetsDirectional.only(
                                  top: index == 0 ? 0.0 : height! / 70.0,
                                  start: width! / 20.0,
                                  end: width! / 20.0,
                                ),
                                decoration: DesignConfig.boxDecorationContainer(
                                  Theme.of(context).colorScheme.onSurface,
                                  10.0,
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      decoration:
                                          DesignConfig.boxDecorationContainerHalf(
                                            Theme.of(
                                              context,
                                            ).colorScheme.onSurface,
                                          ),
                                      padding: EdgeInsetsDirectional.only(
                                        start: width! / 40.0,
                                        top: height! / 99.0,
                                        end: width! / 40.0,
                                        bottom: height! / 99.0,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.start,
                                        children: [
                                          ClipRRect(
                                            borderRadius:
                                                const BorderRadius.all(
                                                  Radius.circular(10.0),
                                                ),
                                            child: DesignConfig.imageWidgets(
                                              orderList[index]
                                                  .orderItems![0]
                                                  .partnerDetails![0]
                                                  .partnerProfile!,
                                              50.0,
                                              50.0,
                                              "2",
                                            ),
                                          ),
                                          Expanded(
                                            child: Padding(
                                              padding:
                                                  EdgeInsetsDirectional.only(
                                                    start: width! / 60.0,
                                                  ),
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.start,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Padding(
                                                    padding:
                                                        const EdgeInsetsDirectional.only(
                                                          bottom: 0.0,
                                                        ),
                                                    child: Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .start,
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .end,
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            orderList[index]
                                                                .orderItems![0]
                                                                .partnerDetails![0]
                                                                .partnerName!,
                                                            textAlign:
                                                                TextAlign.start,
                                                            maxLines: 1,
                                                            style: TextStyle(
                                                              color:
                                                                  Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .onSecondary,
                                                              fontSize: 14,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500,
                                                            ),
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                        ),
                                                        SizedBox(
                                                          width: width! / 50.0,
                                                        ),
                                                        FittedBox(
                                                          fit: BoxFit.fitWidth,
                                                          child: Container(
                                                            alignment:
                                                                Alignment
                                                                    .topLeft,
                                                            padding:
                                                                const EdgeInsetsDirectional.only(
                                                                  top: 4.5,
                                                                  bottom: 4.5,
                                                                  start: 4.5,
                                                                  end: 4.5,
                                                                ),

                                                            decoration: DesignConfig.boxDecorationContainerBorder(
                                                              orderList[index]
                                                                          .activeStatus ==
                                                                      deliveredKey
                                                                  ? Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .onPrimary
                                                                  : orderList[index]
                                                                          .activeStatus ==
                                                                      cancelledKey
                                                                  ? Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .error
                                                                  : blueColor,
                                                              orderList[index]
                                                                          .activeStatus ==
                                                                      deliveredKey
                                                                  ? Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .onPrimary
                                                                      .withValues(
                                                                        alpha:
                                                                            0.10,
                                                                      )
                                                                  : orderList[index]
                                                                          .activeStatus ==
                                                                      cancelledKey
                                                                  ? Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .error
                                                                      .withValues(
                                                                        alpha:
                                                                            0.10,
                                                                      )
                                                                  : blueColor
                                                                      .withValues(
                                                                        alpha:
                                                                            0.10,
                                                                      ),
                                                              4.0,
                                                            ),
                                                            child: Text(
                                                              status,
                                                              style: TextStyle(
                                                                fontSize: 12,
                                                                color:
                                                                    orderList[index].activeStatus ==
                                                                            deliveredKey
                                                                        ? Theme.of(
                                                                          context,
                                                                        ).colorScheme.onPrimary
                                                                        : orderList[index].activeStatus ==
                                                                            cancelledKey
                                                                        ? Theme.of(
                                                                          context,
                                                                        ).colorScheme.error
                                                                        : blueColor,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Text(
                                                    orderList[index]
                                                        .orderItems![0]
                                                        .partnerDetails![0]
                                                        .partnerAddress
                                                        .toString(),
                                                    textAlign: TextAlign.start,
                                                    style: const TextStyle(
                                                      color: lightFont,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.normal,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2.0),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.start,
                                                    children: [
                                                      SvgPicture.asset(
                                                        DesignConfig.setSvgPath(
                                                          "delivery_time",
                                                        ),
                                                        colorFilter:
                                                            const ColorFilter.mode(
                                                              lightFont,
                                                              BlendMode.srcIn,
                                                            ),
                                                        fit: BoxFit.scaleDown,
                                                        width: 7.0,
                                                        height: 12.3,
                                                      ),
                                                      const SizedBox(
                                                        width: 5.0,
                                                      ),
                                                      Text(
                                                        orderList[index]
                                                            .orderItems![0]
                                                            .partnerDetails![0]
                                                            .partnerCookTime!
                                                            .toString()
                                                            .replaceAll(
                                                              regex,
                                                              '',
                                                            ),
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: const TextStyle(
                                                          color: lightFont,
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.normal,
                                                          overflow:
                                                              TextOverflow
                                                                  .ellipsis,
                                                        ),
                                                        maxLines: 2,
                                                      ),
                                                    ],
                                                  ),
                                                  SizedBox(
                                                    height: height! / 99.0,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      children: List.generate(orderList[index].orderItems!.length, (
                                        i,
                                      ) {
                                        k = i;
                                        OrderItems data =
                                            orderList[index].orderItems![i];
                                        return InkWell(
                                          onTap: () {},
                                          child: Container(
                                            padding: EdgeInsetsDirectional.only(
                                              bottom: height! / 99.0,
                                            ),
                                            width: width!,
                                            margin: EdgeInsetsDirectional.only(
                                              top: height! / 99.0,
                                              start: width! / 40.0,
                                              end: width! / 60.0,
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.start,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    data.indicator == "1"
                                                        ? SvgPicture.asset(
                                                          DesignConfig.setSvgPath(
                                                            "veg_icon",
                                                          ),
                                                          width: 15,
                                                          height: 15,
                                                        )
                                                        : data.indicator == "2"
                                                        ? SvgPicture.asset(
                                                          DesignConfig.setSvgPath(
                                                            "non_veg_icon",
                                                          ),
                                                          width: 15,
                                                          height: 15,
                                                        )
                                                        : const SizedBox(
                                                          height: 15,
                                                          width: 15.0,
                                                        ),
                                                    const SizedBox(width: 5.0),
                                                    Text(
                                                      "${data.quantity!} x ",
                                                      textAlign:
                                                          Directionality.of(
                                                                    context,
                                                                  ) ==
                                                                  ui
                                                                      .TextDirection
                                                                      .rtl
                                                              ? TextAlign.right
                                                              : TextAlign.left,
                                                      style: const TextStyle(
                                                        color: lightFont,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        overflow:
                                                            TextOverflow
                                                                .ellipsis,
                                                      ),
                                                      maxLines: 1,
                                                    ),
                                                    Expanded(
                                                      child: Text(
                                                        data.name!,
                                                        textAlign:
                                                            Directionality.of(
                                                                      context,
                                                                    ) ==
                                                                    ui
                                                                        .TextDirection
                                                                        .rtl
                                                                ? TextAlign
                                                                    .right
                                                                : TextAlign
                                                                    .left,
                                                        style: TextStyle(
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .onSecondary,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          overflow:
                                                              TextOverflow
                                                                  .ellipsis,
                                                        ),
                                                        maxLines: 1,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                orderList[index]
                                                            .orderItems![i]
                                                            .attrName !=
                                                        ""
                                                    ? Padding(
                                                      padding:
                                                          EdgeInsetsDirectional.only(
                                                            start:
                                                                width! / 20.0,
                                                          ),
                                                      child: Row(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .start,
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            "${orderList[index].orderItems![i].attrName!} : ",
                                                            textAlign:
                                                                TextAlign.left,
                                                            style:
                                                                const TextStyle(
                                                                  color:
                                                                      lightFont,
                                                                  fontSize: 10,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                ),
                                                          ),
                                                          Text(
                                                            orderList[index]
                                                                .orderItems![i]
                                                                .variantValues!,
                                                            textAlign:
                                                                TextAlign.left,
                                                            style:
                                                                const TextStyle(
                                                                  color:
                                                                      lightFont,
                                                                  fontSize: 10,
                                                                ),
                                                          ),
                                                        ],
                                                      ),
                                                    )
                                                    : Container(),
                                                Padding(
                                                  padding:
                                                      EdgeInsetsDirectional.only(
                                                        start: width! / 20.0,
                                                        end: width! / 99.0,
                                                      ),
                                                  child: Wrap(
                                                    spacing: 5.0,
                                                    runSpacing: 2.0,
                                                    direction: Axis.horizontal,
                                                    children: List.generate(
                                                      orderList[index]
                                                          .orderItems![i]
                                                          .addOns!
                                                          .length,
                                                      (j) {
                                                        AddOnsDataModel
                                                        addOnData =
                                                            orderList[index]
                                                                .orderItems![i]
                                                                .addOns![j];
                                                        return Text(
                                                          "${addOnData.qty!} x ${addOnData.title!}, ",
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: const TextStyle(
                                                            color:
                                                                lightFontColor,
                                                            fontSize: 10,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                          maxLines: 2,
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                    Padding(
                                      padding: EdgeInsetsDirectional.only(
                                        top: height! / 99.0,
                                        bottom: height! / 80.0,
                                        start: width! / 40.0,
                                        end: width! / 40.0,
                                      ),
                                      child: const DashLineView(
                                        fillRate: 0.7,
                                        direction: Axis.horizontal,
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsetsDirectional.only(
                                        start: width! / 40.0,
                                        end: width! / 40.0,
                                      ),
                                      child: Row(
                                        children: [
                                          Text(
                                            outputDate.toString(),
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: lightFont,
                                              fontSize: 10,
                                              fontWeight: FontWeight.normal,
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            context
                                                    .read<SystemConfigCubit>()
                                                    .getCurrency() +
                                                orderList[index].finalTotal!,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color:
                                                  Theme.of(
                                                    context,
                                                  ).colorScheme.onSecondary,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                              letterSpacing: 0.96,
                                            ),
                                          ),
                                          Icon(
                                            Icons.arrow_forward_ios,
                                            color:
                                                Theme.of(
                                                  context,
                                                ).colorScheme.onSecondary,
                                            size: 12.0,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsetsDirectional.only(
                                        top: height! / 99.0,
                                        bottom: height! / 70.0,
                                        start: width! / 40.0,
                                        end: width! / 40.0,
                                      ),
                                      child: const DashLineView(
                                        fillRate: 0.7,
                                        direction: Axis.horizontal,
                                      ),
                                    ),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        (orderList[index].activeStatus ==
                                                    preparingKey ||
                                                orderList[index].activeStatus ==
                                                    cancelledKey)
                                            ? const SizedBox()
                                            : (orderList[index].activeStatus ==
                                                    deliveredKey &&
                                                orderList[index]
                                                        .orderProductRating !=
                                                    "")
                                            ? Row(
                                              mainAxisSize: MainAxisSize.min,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  "${UiUtils.getTranslatedLabel(context, youRatedLabel)} :",
                                                  style: TextStyle(
                                                    color:
                                                        Theme.of(
                                                          context,
                                                        ).colorScheme.secondary,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                Container(
                                                  margin:
                                                      EdgeInsetsDirectional.only(
                                                        start: width! / 40.0,
                                                        end: width! / 40.0,
                                                      ),
                                                  padding:
                                                      EdgeInsetsDirectional.only(
                                                        start: width! / 60.0,
                                                        end: width! / 60.0,
                                                        top: 5.0,
                                                        bottom: 5.0,
                                                      ),
                                                  decoration:
                                                      DesignConfig.boxDecorationContainer(
                                                        yellowColor,
                                                        4.0,
                                                      ),
                                                  child: Row(
                                                    children: [
                                                      Text(
                                                        "${double.parse(orderList[index].orderProductRating ?? "0.0").toStringAsFixed(2).replaceAll(regex, '')} ",
                                                        style: TextStyle(
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .secondary,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                      Icon(
                                                        Icons.star,
                                                        color:
                                                            Theme.of(context)
                                                                .colorScheme
                                                                .secondary,
                                                        size: 15.0,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            )
                                            : SmallButtonContainer(
                                              color:
                                                  Theme.of(
                                                    context,
                                                  ).colorScheme.onSurface,
                                              height: height,
                                              width: width,
                                              text:
                                                  orderList[index]
                                                              .activeStatus ==
                                                          deliveredKey
                                                      ? UiUtils.getTranslatedLabel(
                                                        context,
                                                        rateLabel,
                                                      )
                                                      : (cancelStatus[k] ==
                                                              true &&
                                                          ((cancelStatusType[k] ==
                                                                  "") ||
                                                              (isStatusAfter(
                                                                orderList[index]
                                                                    .activeStatus!,
                                                                cancelStatusType[k],
                                                              ))))
                                                      ? UiUtils.getTranslatedLabel(
                                                        context,
                                                        cancelLabel,
                                                      )
                                                      : "",
                                              start: width! / 40.0,
                                              end: width! / 99.0,
                                              bottom: 0,
                                              top: 0,
                                              radius: 5.0,
                                              status: false,
                                              borderColor:
                                                  orderList[index].activeStatus ==
                                                              deliveredKey ||
                                                          (cancelStatus[k] ==
                                                                  true &&
                                                              ((cancelStatusType[k] ==
                                                                      "") ||
                                                                  (isStatusAfter(
                                                                    orderList[index]
                                                                        .activeStatus!,
                                                                    cancelStatusType[k],
                                                                  ))))
                                                      ? Theme.of(
                                                        context,
                                                      ).colorScheme.secondary
                                                      : Theme.of(
                                                        context,
                                                      ).colorScheme.onSurface,
                                              textColor:
                                                  Theme.of(
                                                    context,
                                                  ).colorScheme.onSecondary,
                                              onTap: () {
                                                if (mounted) {
                                                  print(
                                                    orderList[index]
                                                        .activeStatus,
                                                  );
                                                  if (orderList[index]
                                                          .activeStatus ==
                                                      deliveredKey) {
                                                    Navigator.of(
                                                      context,
                                                    ).pushNamed(
                                                      Routes.productRating,
                                                      arguments: {
                                                        'orderId':
                                                            orderList[index]
                                                                .id!,
                                                      },
                                                    );
                                                  } else if (cancelStatus[k] ==
                                                          true &&
                                                      ((cancelStatusType[k] ==
                                                              "") ||
                                                          (isStatusAfter(
                                                            orderList[index]
                                                                .activeStatus!,
                                                            cancelStatusType[k],
                                                          )))) {
                                                    print(cancelStatus[k]);
                                                    if (orderList[index]
                                                            .activeStatus ==
                                                        cancelledKey) {
                                                      UiUtils.setSnackBar(
                                                        UiUtils.getTranslatedLabel(
                                                          context,
                                                          orderLabel,
                                                        ),
                                                        StringsRes
                                                            .orderCantCancel,
                                                        context,
                                                        false,
                                                        type: "2",
                                                      );
                                                    } else {
                                                      context
                                                          .read<
                                                            UpdateOrderStatusCubit
                                                          >()
                                                          .clearOrderStatus();
                                                      cancel(
                                                        context,
                                                        cancelledKey,
                                                        orderList[index].id!,
                                                      );
                                                    }
                                                  } else {}
                                                }
                                              },
                                            ),
                                        orderList[index].activeStatus ==
                                                outForDeliveryKey
                                            ? SmallButtonContainer(
                                              color:
                                                  Theme.of(
                                                    context,
                                                  ).colorScheme.secondary,
                                              height: height,
                                              width: width,
                                              text: UiUtils.getTranslatedLabel(
                                                context,
                                                trackOrderLabel,
                                              ),
                                              start: width! / 99.0,
                                              end: width! / 40.0,
                                              bottom: 0,
                                              top: 0,
                                              radius: 5.0,
                                              status:
                                                  (state is ReOrderProgress)
                                                      ? true
                                                      : false,
                                              borderColor:
                                                  Theme.of(
                                                    context,
                                                  ).colorScheme.secondary,
                                              textColor: white,
                                              onTap: () {
                                                if (orderList[index]
                                                        .activeStatus ==
                                                    outForDeliveryKey) {
                                                  Navigator.of(
                                                    context,
                                                  ).pushNamed(
                                                    Routes.orderTracking,
                                                    arguments: {
                                                      'id':
                                                          orderList[index].id!,
                                                      'riderId':
                                                          orderList[index]
                                                              .riderId!,
                                                      'riderName':
                                                          orderList[index]
                                                              .riderName!,
                                                      'riderRating':
                                                          orderList[index]
                                                              .riderRating!,
                                                      'riderImage':
                                                          orderList[index]
                                                              .riderImage!,
                                                      'riderMobile':
                                                          orderList[index]
                                                              .riderMobile!,
                                                      'riderNoOfRating':
                                                          orderList[index]
                                                              .riderNoOfRatings!,
                                                      'latitude': double.parse(
                                                        orderList[index]
                                                            .latitude!,
                                                      ),
                                                      'longitude': double.parse(
                                                        orderList[index]
                                                            .longitude!,
                                                      ),
                                                      'latitudeRes': double.parse(
                                                        orderList[index]
                                                            .orderItems![0]
                                                            .partnerDetails![0]
                                                            .latitude!,
                                                      ),
                                                      'longitudeRes': double.parse(
                                                        orderList[index]
                                                            .orderItems![0]
                                                            .partnerDetails![0]
                                                            .longitude!,
                                                      ),
                                                      'orderAddress':
                                                          orderList[index]
                                                              .address,
                                                      'partnerAddress':
                                                          orderList[index]
                                                              .orderItems![0]
                                                              .partnerDetails![0]
                                                              .partnerAddress!,
                                                    },
                                                  );
                                                } else {}
                                              },
                                            )
                                            : (orderList[index].activeStatus ==
                                                    deliveredKey ||
                                                orderList[index].activeStatus ==
                                                    cancelledKey)
                                            ? BlocConsumer<
                                              ReOrderCubit,
                                              ReOrderState
                                            >(
                                              bloc:
                                                  context.read<ReOrderCubit>(),
                                              listener: (context, state) {
                                                if (state is ReOrderSuccess) {
                                                  Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder:
                                                          (context) =>
                                                              const CartScreen(),
                                                    ),
                                                  );
                                                } else if (state
                                                    is ReOrderFailure) {
                                                  UiUtils.setSnackBar(
                                                    UiUtils.getTranslatedLabel(
                                                      context,
                                                      addToCartLabel,
                                                    ),
                                                    state.errorMessage,
                                                    context,
                                                    false,
                                                    type: "2",
                                                  );
                                                }
                                              },
                                              builder: (context, state) {
                                                print("state: $state");
                                                return SmallButtonContainer(
                                                  color:
                                                      Theme.of(
                                                        context,
                                                      ).colorScheme.secondary,
                                                  height: height,
                                                  width: width,
                                                  text:
                                                      UiUtils.getTranslatedLabel(
                                                        context,
                                                        reOrderLabel,
                                                      ),
                                                  start: width! / 99.0,
                                                  end: width! / 40.0,
                                                  bottom: 0,
                                                  top: 0,
                                                  radius: 5.0,
                                                  status:
                                                      (state is ReOrderProgress)
                                                          ? true
                                                          : false,
                                                  borderColor:
                                                      Theme.of(
                                                        context,
                                                      ).colorScheme.secondary,
                                                  textColor: white,
                                                  onTap: () {
                                                    if (orderList[index]
                                                            .activeStatus ==
                                                        outForDeliveryKey) {
                                                      Navigator.of(
                                                        context,
                                                      ).pushNamed(
                                                        Routes.orderTracking,
                                                        arguments: {
                                                          'id':
                                                              orderList[index]
                                                                  .id!,
                                                          'riderId':
                                                              orderList[index]
                                                                  .riderId!,
                                                          'riderName':
                                                              orderList[index]
                                                                  .riderName!,
                                                          'riderRating':
                                                              orderList[index]
                                                                  .riderRating!,
                                                          'riderImage':
                                                              orderList[index]
                                                                  .riderImage!,
                                                          'riderMobile':
                                                              orderList[index]
                                                                  .riderMobile!,
                                                          'riderNoOfRating':
                                                              orderList[index]
                                                                  .riderNoOfRatings!,
                                                          'latitude':
                                                              double.parse(
                                                                orderList[index]
                                                                    .latitude!,
                                                              ),
                                                          'longitude':
                                                              double.parse(
                                                                orderList[index]
                                                                    .longitude!,
                                                              ),
                                                          'latitudeRes': double.parse(
                                                            orderList[index]
                                                                .orderItems![0]
                                                                .partnerDetails![0]
                                                                .latitude!,
                                                          ),
                                                          'longitudeRes': double.parse(
                                                            orderList[index]
                                                                .orderItems![0]
                                                                .partnerDetails![0]
                                                                .longitude!,
                                                          ),
                                                          'orderAddress':
                                                              orderList[index]
                                                                  .address,
                                                          'partnerAddress':
                                                              orderList[index]
                                                                  .orderItems![0]
                                                                  .partnerDetails![0]
                                                                  .partnerAddress!,
                                                        },
                                                      );
                                                    } else {
                                                      context
                                                          .read<ReOrderCubit>()
                                                          .reOrder(
                                                            orderId:
                                                                orderList[index]
                                                                    .id,
                                                            cityId:
                                                                context.read<CityDeliverableCubit>().getCityId(),
                                                          );
                                                    }
                                                  },
                                                );
                                              },
                                            )
                                            : const SizedBox.shrink(),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      );
                },
              ),
            );
      },
    );
  }

  Future<void> refreshList() async {
    print('\n🔄 ============ REFRESH TRIGGERED ============');
    final userId = context.read<AuthCubit>().getId();
    print('👤 User ID: $userId');
    print('📄 Per Page: $perPage');
    print('🚀 Refreshing orders...');

    context.read<OrderCubit>().fetchOrder(
      perPage,
      userId,
      "",
      "",
    );
    print('🔄 ============ REFRESH END ============\n');
  }

  @override
  void dispose() {
    orderController.dispose();
    _connectivitySubscription.cancel();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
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
                  width!,
                  UiUtils.getTranslatedLabel(context, myOrderLabel),
                  const PreferredSize(
                    preferredSize: Size.zero,
                    child: SizedBox(),
                  ),
                ),
                body: Container(
                  height: height,
                  margin: EdgeInsetsDirectional.only(top: height! / 80.0),
                  width: width,
                  child: RefreshIndicator(
                    onRefresh: refreshList,
                    color: Theme.of(context).colorScheme.primary,
                    child: myOrder(),
                  ),
                ),
              ),
    );
  }
}
