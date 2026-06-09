import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:paytmpayments_allinonesdk/paytmpayments_allinonesdk.dart';
import 'package:project/cubit/address/addressCubit.dart';
import 'package:project/cubit/address/cityDeliverableCubit.dart';
import 'package:project/cubit/auth/authCubit.dart';
import 'package:project/data/model/cartModel.dart';
import 'package:project/cubit/cart/getCartCubit.dart';
import 'package:project/cubit/home/search/filterCubit.dart';
import 'package:project/cubit/systemConfig/systemConfigCubit.dart';
import 'package:project/ui/screen/payment/Stripe_Service.dart';
import 'package:project/ui/screen/payment/midtransWebView.dart';
import 'package:project/ui/screen/payment/payment_radio.dart';
import 'package:project/ui/screen/payment/paypal_webview_screen.dart';
import 'package:project/ui/screen/payment/phonepe_webview_screen.dart';
import 'package:project/ui/screen/cart/cart_screen.dart';
import 'package:project/ui/screen/settings/no_internet_screen.dart';
import 'package:project/ui/screen/order/thank_you_for_order.dart';
import 'package:project/ui/widgets/buttomContainer.dart';
import 'package:project/ui/widgets/simmer/cartSimmer.dart';
import 'package:project/utils/api.dart';
import 'package:project/utils/apiBodyParameterLabels.dart';
import 'package:project/utils/constants.dart';
import 'package:project/utils/internetConnectivity.dart';
import 'package:project/utils/labelKeys.dart';
import 'package:project/utils/uiUtils.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:project/ui/styles/color.dart';
import 'package:project/ui/styles/design.dart';
import 'package:project/utils/string.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_paystack/flutter_paystack.dart';
import 'package:http/http.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class PaymentScreen extends StatefulWidget {
  final CartModel? cartModel;
  final String? addNote;
  const PaymentScreen({Key? key, this.cartModel, this.addNote})
    : super(key: key);

  @override
  PaymentScreenState createState() => PaymentScreenState();
  static Route<dynamic> route(RouteSettings routeSettings) {
    Map arguments = routeSettings.arguments as Map;
    return CupertinoPageRoute(
      builder:
          (_) => BlocProvider<FilterCubit>(
            create: (_) => FilterCubit(),
            child: PaymentScreen(
              cartModel: arguments['cartModel'] as CartModel,
              addNote: arguments['addNote'],
            ),
          ),
    );
  }
}

bool codAllowed = true;
String? bankName, bankNo, acName, acNo, exDetails;

class PaymentScreenState extends State<PaymentScreen> {
  double? width, height;
  List<ConnectivityResult> _connectionStatus = [ConnectivityResult.none];
  final Connectivity _connectivity = Connectivity();
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  int? addressIndex;
  String? startingDate;
  CartModel cartModel = CartModel();

  late bool cod = false,
      paypal = false,
      razorpay = false,
      paumoney = false,
      paystack = false,
      flutterwave = false,
      stripe = false,
      paytm = true,
      gpay = false,
      midtrans = false,
      phonepe = false;
  List<RadioModel> paymentModel = [];

  List<String?> paymentMethodList = [];
  List<String> paymentIconList = [
    'cash_delivery',
    'paypal',
    'rozerpay',
    'paystack',
    'flutterwave',
    'stripe',
    'paytm',
    'midtrans',
    'phonepe',
  ];

  Razorpay? _razorpay;
  final payStackPlugin = PaystackPlugin();
  bool _placeOrder = false;
  final plugin = PaystackPlugin();
  String addressId = "";
  List<String> codAllowedList = [];

  @override
  void initState() {
    super.initState();
    context.read<SystemConfigCubit>().getSystemConfig(
      context.read<AuthCubit>().getId(),
    );
    getDateTime();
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

    _razorpay = Razorpay();
    _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    Future.delayed(Duration.zero, () {
      paymentMethodList = [
        UiUtils.getTranslatedLabel(context, caseOnDeliveryLblLabel),
        UiUtils.getTranslatedLabel(context, payPalLblLabel),
        UiUtils.getTranslatedLabel(context, razorpayLblLabel),
        UiUtils.getTranslatedLabel(context, payStackLblLabel),
        UiUtils.getTranslatedLabel(context, flutterWaveLblLabel),
        UiUtils.getTranslatedLabel(context, stripeLblLabel),
        UiUtils.getTranslatedLabel(context, paytmLblLabel),
        UiUtils.getTranslatedLabel(context, midtransLable),
        UiUtils.getTranslatedLabel(context, phonePeLable),
      ];
    });
    if (context.read<GetCartCubit>().getCartModel().variantId!.isEmpty) {
      Future.delayed(Duration.zero, () async {
        await context.read<GetCartCubit>().getCartUser(
          userId: context.read<AuthCubit>().getId(),
          cityId: context.read<CityDeliverableCubit>().getCityId(),
        );
      }).then((value) => codeMethodCheck());
    }
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
  }

  double total() {
    if (isUseWallet == true) {
      if (orderTypeIndex.toString() == "0") {
        return (context.read<GetCartCubit>().getCartModel().overallAmount! +
            deliveryCharge +
            deliveryTip -
            promoAmt -
            walletBalanceUsed);
      } else {
        return (context.read<GetCartCubit>().getCartModel().overallAmount! +
            deliveryTip -
            promoAmt -
            walletBalanceUsed);
      }
    } else {
      if (orderTypeIndex.toString() == "0") {
        return (context.read<GetCartCubit>().getCartModel().overallAmount! +
            deliveryCharge +
            deliveryTip -
            promoAmt +
            walletBalanceUsed);
      } else {
        return (context.read<GetCartCubit>().getCartModel().overallAmount! +
            deliveryTip -
            promoAmt +
            walletBalanceUsed);
      }
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    placeOrder(response.paymentId);
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    var getdata = json.decode(response.message!);
    String errorMsg = getdata["error"]["description"];
    UiUtils.setSnackBar(errorMsg, errorMsg, context, false, type: "2");

    if (mounted) {
      setState(() {
        _placeOrder = false;
      });
    }
  }

  void _handleExternalWallet(ExternalWalletResponse response) {}

  Future<void> getDateTime() async {
    try {
      var parameter = {
        typeKey: paymentMethodKey,
        userIdKey: context.read<AuthCubit>().getId(),
      };
      Response response = await post(
        Uri.parse(Api.getSettingsUrl),
        body: parameter,
        headers: Api.getHeaders(),
      ).timeout(const Duration(seconds: 50));

      if (response.statusCode == 200) {
        var getdata = json.decode(response.body);

        bool error = getdata["error"];
        if (!error) {
          var data = getdata["data"];

          var payment = data["payment_method"];
          print("payment:$payment");

          paypal = payment["paypal_payment_method"] == "1" ? true : false;
          paumoney = payment["payumoney_payment_method"] == "1" ? true : false;
          flutterwave =
              payment["flutterwave_payment_method"] == "1" ? true : false;
          razorpay = payment["razorpay_payment_method"] == "1" ? true : false;
          paystack = payment["paystack_payment_method"] == "1" ? true : false;
          stripe = payment["stripe_payment_method"] == "1" ? true : false;
          paytm = payment["paytm_payment_method"] == "1" ? true : false;
          midtrans = payment["midtrans_payment_method"] == "1" ? true : false;
          phonepe = payment['phonepe_payment_method'] == '1' ? true : false;

          for (int i = 0; i < cartModel.data!.length; i++) {
            codAllowedList.add(
              cartModel.data![i].productDetails![0].codAllowed!,
            );
            print("codData$codAllowedList");
          }
          if (codAllowedList.contains("0")) {
            cod = false;
            codAllowed = false;
          } else {
            codAllowed = data["is_cod_allowed"] == 1 ? true : false;
            cod =
                codAllowed
                    ? payment["cod_method"] == "1"
                        ? true
                        : false
                    : false;
          }

          if (razorpay) razorpayId = payment["razorpay_key_id"];
          if (paystack) {
            paystackId = payment["paystack_key_id"];

            await plugin.initialize(publicKey: paystackId!);
          }
          if (stripe) {
            stripeId = payment['stripe_publishable_key'];
            stripeSecret = payment['stripe_secret_key'];
            stripeCurCode = payment['stripe_currency_code'];
            stripeMode = payment['stripe_mode'] ?? 'test';
            StripeService.secret = stripeSecret;

            StripeService.init(stripeId, stripeMode);
          }
          if (paytm) {
            paytmMerId = payment['paytm_merchant_id'];
            paytmMerKey = payment['paytm_merchant_key'];
            payTesting =
                payment['paytm_payment_mode'] == 'sandbox' ? true : false;
          }
          if (midtrans) {
            midTranshMerchandId = payment['midtrans_merchant_id'];
            midtransPaymentMethod = payment['midtrans_payment_method'];
            midtransPaymentMode = payment['midtrans_payment_mode'];
            midtransServerKey = payment['midtrans_server_key'];
            midtrasClientKey = payment['midtrans_client_key'];
          }
          if (phonepe) {}

          for (int i = 0; i < paymentMethodList.length; i++) {
            paymentModel.add(
              RadioModel(
                isSelected: i == selectedMethod ? true : false,
                name: paymentMethodList[i],
                img: paymentIconList[i],
              ),
            );
          }
        } else {}
      }
      if (mounted) {
        setState(() {});
      }
    } on TimeoutException catch (_) {}
  }

  doPayment() {
    print("[DO_PAYMENT] paymentMethod: '$paymentMethod', isUseWallet: $isUseWallet, selectedMethod: $selectedMethod");
    if (paymentMethod == UiUtils.getTranslatedLabel(context, payPalLblLabel)) {
      placeOrder('');
    } else if (paymentMethod ==
        UiUtils.getTranslatedLabel(context, razorpayLblLabel)) {
      razorpayPayment();
      setState(() {
        _placeOrder = false;
      });
    } else if (paymentMethod ==
        UiUtils.getTranslatedLabel(context, payStackLblLabel)) {
      payStackPayment(context);
    } else if (paymentMethod ==
        UiUtils.getTranslatedLabel(context, flutterWaveLblLabel)) {
      placeOrder('');
    } else if (paymentMethod ==
        UiUtils.getTranslatedLabel(context, stripeLblLabel)) {
      stripePayment();
    } else if (paymentMethod ==
        UiUtils.getTranslatedLabel(context, paytmLblLabel)) {
      paytmPayment();
    } else if (paymentMethod ==
        UiUtils.getTranslatedLabel(context, phonePeLable)) {
      placeOrder('');
    } else {
      placeOrder('');
    }
  }

  void paytmPayment() async {
    String? paymentResponse;

    String orderId = DateTime.now().millisecondsSinceEpoch.toString();

    String callBackUrl =
        '${payTesting ? 'https://securegw-stage.paytm.in' : 'https://securegw.paytm.in'}/theia/paytmCallback?ORDER_ID=$orderId';

    var parameter = {
      amountKey: "${total().toStringAsFixed(2)}",
      userIdKey: context.read<AuthCubit>().getId(),
      orderIdKey: orderId,
    };

    try {
      final response = await post(
        Uri.parse(Api.generatePaytmTxnTokenUrl),
        body: parameter,
        headers: Api.getHeaders(),
      );

      var getdata = json.decode(response.body);

      print("response:${getdata}==${parameter}");

      bool error = getdata["error"];

      if (!error) {
        String txnToken = getdata["txn_token"];

        setState(() {
          paymentResponse = txnToken;
        });

        var paytmResponse = PaytmPaymentsAllinonesdk().startTransaction(
          paytmMerId ?? "",
          orderId,
          total().toStringAsFixed(2),
          txnToken,
          callBackUrl,
          payTesting,
          false,
        );
        /*  var paytmResponse = PaytmPaymentsAllinonesdk().startTransaction(
            callBackUrl: callBackUrl,
            mId: paytmMerId!,
            orderId: orderId,
            txnToken: txnToken,
            txnAmount: total().toStringAsFixed(2),
            staging: payTesting); */
        paytmResponse.then((value) {
          _placeOrder = false;
          setState(() {});
          if (value!['error']) {
            paymentResponse = value['errorMessage'];

            if (value['response'] != "") {
              addTransaction(
                value['response']['TXNID'],
                orderId,
                value['response']['STATUS'] ?? '',
                paymentResponse,
                false,
              );
            }
          } else {
            if (value['response'] != "") {
              paymentResponse = value['response']['STATUS'];
              if (paymentResponse == "TXN_SUCCESS") {
                placeOrder(value['response']['TXNID']);
              } else {
                addTransaction(
                  value['response']['TXNID'],
                  orderId,
                  value['response']['STATUS'],
                  value['errorMessage'] ?? '',
                  false,
                );
              }
            }
          }
          UiUtils.setSnackBar(
            UiUtils.getTranslatedLabel(context, paymentLabel),
            paymentResponse!,
            context,
            false,
            type: "1",
          );
        });
      } else {
        if (getdata["status_code"].toString() == "102") {
          reLogin(context);
        }
        if (mounted) {
          setState(() {
            _placeOrder = false;
          });
        }
        if (!mounted) return;
        UiUtils.setSnackBar(
          UiUtils.getTranslatedLabel(context, paymentLabel),
          getdata["message"],
          context,
          false,
          type: "2",
        );
      }
    } catch (e) {
      print(e);
    }
  }

  razorpayPayment() async {
    String? contact = context.read<AuthCubit>().getMobile();
    String? email = context.read<AuthCubit>().getEmail();
    String? name = context.read<AuthCubit>().getName();

    String? amt = ((total()) * 100).toStringAsFixed(2);

    if (contact != '' && email != '') {
      var options = {
        key: razorpayId,
        amountKey: "${(double.parse(amt) + deliveryTip).toStringAsFixed(2)}",
        nameKey: name,
        'prefill': {contactKey: contact, emailKey: email},
      };

      try {
        _razorpay!.open(options);
      } catch (e) {
        if (mounted) {
          setState(() {
            _placeOrder = false;
          });
        }
        debugPrint(e.toString());
      }
    } else {
      if (mounted) {
        setState(() {
          _placeOrder = false;
        });
      }
      if (email == '') {
        UiUtils.setSnackBar(
          UiUtils.getTranslatedLabel(context, emailLabel),
          StringsRes.emailWarning,
          context,
          false,
          type: "2",
        );
      } else if (contact == '') {
        UiUtils.setSnackBar(
          UiUtils.getTranslatedLabel(context, phoneNumberLabel),
          StringsRes.phoneWarning,
          context,
          false,
          type: "2",
        );
      }
    }
  }

  payStackPayment(BuildContext context) async {
    await payStackPlugin.initialize(publicKey: paystackId!);
    if (!mounted) return;
    String? email = context.read<AuthCubit>().getEmail();
    int amountdata = (total() * 100).toInt();
    Charge charge =
        Charge()
          ..amount = amountdata
          ..reference = _getReference()
          ..email = email;

    try {
      CheckoutResponse response = await payStackPlugin.checkout(
        context,
        method: CheckoutMethod.card,
        charge: charge,
      );
      if (response.status) {
        placeOrder(response.reference);
      } else {
        UiUtils.setSnackBar(
          UiUtils.getTranslatedLabel(context, paymentLabel),
          response.message,
          context,
          false,
          type: "2",
        );
        if (mounted) {
          setState(() {
            _placeOrder = false;
          });
        }
      }
    } catch (e) {
      setState(() {
        _placeOrder = false;
      });
      rethrow;
    }
  }

  String _getReference() {
    String platform;
    if (Platform.isIOS) {
      platform = 'iOS';
    } else {
      platform = 'Android';
    }

    return 'ChargedFrom${platform}_${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<void> phonepeWebPayment(String orderId, double totalAmount) async {
    try {
      if (kDebugMode) {
        print('\n═══════════════════════════════════════════════════════');
        print('PhonePe Web Payment Initiated');
        print('Order ID: $orderId');
        print('Total Amount: $totalAmount');
        print('═══════════════════════════════════════════════════════\n');
      }

      // Get user's mobile number
      String mobile =
          (context.read<AddressCubit>().gerCurrentAddress().mobile == ""
              ? context.read<SystemConfigCubit>().getMobile()
              : context.read<AddressCubit>().gerCurrentAddress().mobile) ??
          "";

      var parameter = {
        userIdKey: context.read<AuthCubit>().getId(),
        amountKey: totalAmount.toStringAsFixed(2),
        typeKey: "cart",
        orderIdKey: orderId,
        mobileKey: mobile,
      };

      if (kDebugMode) {
        print('PhonePe Web: Request parameters - $parameter');
      }

      Response response = await post(
        Uri.parse(Api.phonepeWebUrl),
        body: parameter,
        headers: Api.getHeaders(),
      ).timeout(const Duration(seconds: 50));

      if (kDebugMode) {
        print('\n═══════════════════════════════════════════════════════');
        print('PhonePe Web API Response:');
        print('Status Code: ${response.statusCode}');
        print('Response Body: ${response.body}');
        print('═══════════════════════════════════════════════════════\n');
      }

      var getdata = json.decode(response.body);

      if (kDebugMode) {
        print('Parsed Response Data:');
        print('Full getdata: $getdata');
        print('error field: ${getdata['error']}');
        print('data field: ${getdata['data']}');
        print('url field: ${getdata['url']}');
        print('message field: ${getdata['message']}');
        print('transaction_id field: ${getdata['transaction_id']}\n');
      }

      bool error = getdata['error'];

      if (!error) {
        String paymentUrl = getdata['url'];
        String phonepeTransactionId =
            getdata['transaction_id']?.toString() ?? "";

        if (kDebugMode) {
          print('✅ Payment URL extracted successfully');
          print('Payment URL: $paymentUrl');
          print('PhonePe Transaction ID: $phonepeTransactionId');
          print('Opening webview...\n');
        }

        if (mounted) {
          setState(() {
            _placeOrder = false;
          });
        }

        // Navigate to PhonePe WebView
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (context) => PhonePeWebView(
                  url: paymentUrl,
                  from: "order",
                  orderId: orderId,
                  amount: totalAmount.toStringAsFixed(2),
                  userId: context.read<AuthCubit>().getId(),
                  mobile: mobile,
                  phonepeTransactionId: phonepeTransactionId,
                ),
          ),
        );
      } else {
        String errorMessage =
            getdata['message'] ?? 'Failed to generate payment URL';

        if (kDebugMode) {
          print('PhonePe Web: Error - $errorMessage');
        }

        if (mounted) {
          setState(() {
            _placeOrder = false;
          });
        }

        UiUtils.setSnackBar(
          UiUtils.getTranslatedLabel(context, paymentLabel),
          errorMessage,
          context,
          false,
          type: "2",
        );

        await deleteOrder(orderId);
      }
    } on TimeoutException catch (e) {
      if (kDebugMode) {
        print('PhonePe Web: Request timeout - $e');
      }

      if (mounted) {
        setState(() {
          _placeOrder = false;
        });
      }

      UiUtils.setSnackBar(
        UiUtils.getTranslatedLabel(context, paymentLabel),
        'Request timeout. Please try again.',
        context,
        false,
        type: "2",
      );

      await deleteOrder(orderId);
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('PhonePe Web: Exception - $e');
        print('Stack trace: $stackTrace');
      }

      if (mounted) {
        setState(() {
          _placeOrder = false;
        });
      }

      UiUtils.setSnackBar(
        UiUtils.getTranslatedLabel(context, paymentLabel),
        'Failed to initiate payment: ${e.toString()}',
        context,
        false,
        type: "2",
      );

      await deleteOrder(orderId);
    }
  }

  Future<void> placeOrder(String? tranId) async {
    try {
      if (kDebugMode) {
        print('\n╔═══════════════════════════════════════════════════════╗');
        print('║         PLACE ORDER API CALL - STARTED              ║');
        print('╚═══════════════════════════════════════════════════════╝');
      }

      String? varientId, quantity;

      print(
        "cartMdel:${cartModel.variantId}----${(context.read<GetCartCubit>().getCartModel().variantId)}",
      );
      varientId = cartModel.variantId!.join(",");
      for (int i = 0; i < cartModel.data!.length; i++) {
        quantity =
            quantity != null
                ? "$quantity,${cartModel.data![i].qty!}"
                : cartModel.data![i].qty!;
      }

      String? payVia;
      if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, caseOnDeliveryLblLabel)) {
        payVia = "COD";
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, payPalLblLabel)) {
        payVia = "PayPal";
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, razorpayLblLabel)) {
        payVia = "RazorPay";
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, payStackLblLabel)) {
        payVia = "Paystack";
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, flutterWaveLblLabel)) {
        payVia = "Flutterwave";
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, stripeLblLabel)) {
        payVia = "Stripe";
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, paytmLblLabel)) {
        payVia = "Paytm";
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, walletLabel)) {
        payVia = "Wallet";
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, midtransLable)) {
        payVia = "midtrans";
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, phonePeLable)) {
        payVia = "phonepe";
      }

      var parameter = {
        userIdKey: context.read<AuthCubit>().getId(),
        mobileKey:
            context.read<AddressCubit>().gerCurrentAddress().mobile == ""
                ? context.read<SystemConfigCubit>().getMobile()
                : context.read<AddressCubit>().gerCurrentAddress().mobile,
        productVariantIdKey: varientId,
        quantityKey: quantity,
        totalKey: cartModel.finalTotal!.toStringAsFixed(2),
        finalTotalKey: total().toStringAsFixed(2),
        deliveryChargeKey:
            orderTypeIndex.toString() == "0" ? deliveryCharge.toString() : "0",
        taxAmountKey: taxAmount.toString(),
        promoCodeKey: promoCode ?? "",
        taxPercentageKey: taxPercentage.toString(),
        latitudeKey: latitude.toString(),
        longitudeKey: longitude.toString(),
        paymentMethodKey: payVia,
        addressIdKey: orderTypeIndex.toString() == "0" ? selAddress : "",
        isWalletUsedKey: isUseWallet! ? "1" : "0",
        walletBalanceUsedKey: walletBalanceUsed.toString(),
        orderNoteKey: widget.addNote,
        deliveryTipKey: deliveryTip.toString(),
        isSelfPickUpKey: orderTypeIndex.toString(),
      };

      // Add promo code and address if applicable
      if (isPromoValid!) {
        parameter[promoCodeKey] = promoCode;
      }
      if (orderTypeIndex.toString() == "0") {
        parameter[addressIdKey] = selAddress;
      }

      // Set active_status based on payment method
      if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, payPalLblLabel)) {
        parameter["active_status"] = waitingKey;
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, stripeLblLabel)) {
        parameter["active_status"] = waitingKey;
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, midtransLable)) {
        parameter["active_status"] = waitingKey;
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, phonePeLable)) {
        parameter["active_status"] = draftKey;
      } else if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, flutterWaveLblLabel)) {
        parameter["active_status"] = waitingKey;
      }

      if (kDebugMode) {
        print('\n--- Request Details ---');
        print('API URL: ${Api.placeOrderUrl}');
        print('Payment Method: $paymentMethod ($payVia)');
        print('Transaction ID: $tranId');
      }

      // Print body AFTER all parameters are added
      print("body:$parameter");

      if (kDebugMode) {
        print('\n--- Authorization ---');
        print('Headers: ${Api.getHeaders()}');
      }

      if (kDebugMode) {
        print('\n--- Order Status Configuration ---');
        print('Payment Method: $paymentMethod → $payVia');
        print(
          'Active Status Set: ${parameter["active_status"] ?? "Not set (will be placed/confirmed immediately)"}',
        );

        if (paymentMethod ==
            UiUtils.getTranslatedLabel(context, phonePeLable)) {
          print('✓ DRAFT Order - Payment required before confirmation');
          print('  → Order will be created with status: "$draftKey"');
          print('  → Cart will be cleared by backend');
          print('  → If payment fails, order will be deleted');
        } else if (parameter["active_status"] == waitingKey) {
          print('✓ WAITING Order - Payment in progress');
          print('  → Order created with status: "$waitingKey"');
        } else {
          print('✓ PLACED Order - No payment gateway (COD/Wallet)');
          print('  → Order confirmed immediately');
        }
      }

      if (kDebugMode) {
        print('\n--- Sending Request ---');
        print('Making POST request to Place Order API...');
      }

      Response response = await post(
        Uri.parse(Api.placeOrderUrl),
        body: parameter,
        headers: Api.getHeaders(),
      ).timeout(const Duration(seconds: 50));

      if (kDebugMode) {
        print('\n--- Response Received ---');
        print('Status Code: ${response.statusCode}');
        print('Response Body: ${response.body}');
      }

      print(response.statusCode);
      if (response.statusCode == 200) {
        var getdata = json.decode(response.body);
        print(getdata);
        bool error = getdata["error"];
        String? msg = getdata["message"];

        if (kDebugMode) {
          print('\n--- Response Parsed ---');
          print('Error: $error');
          print('Message: $msg');
        }

        if (!error) {
          String orderId = getdata["order_id"].toString();

          if (kDebugMode) {
            print('\n✓ Order Created Successfully!');
            print('Order ID: $orderId');
            print('Payment Method: $payVia');
            print('╔═══════════════════════════════════════════════════════╗');
            print('║       PLACE ORDER API CALL - COMPLETED             ║');
            print('╚═══════════════════════════════════════════════════════╝');
          }

          print("[PLACE_ORDER] Routing check - paymentMethod: '$paymentMethod'");
          print("[PLACE_ORDER] phonePeLable value: '${UiUtils.getTranslatedLabel(context, phonePeLable)}'");
          print("[PLACE_ORDER] phonePe match: ${paymentMethod == UiUtils.getTranslatedLabel(context, phonePeLable)}");

          if (paymentMethod ==
              UiUtils.getTranslatedLabel(context, razorpayLblLabel)) {
            addTransaction(tranId, orderId, "success", msg, true);
          } else if (paymentMethod ==
              UiUtils.getTranslatedLabel(context, payPalLblLabel)) {
            paypalPayment(orderId);
          } else if (paymentMethod ==
              UiUtils.getTranslatedLabel(context, stripeLblLabel)) {
            addTransaction(
              stripePayId,
              orderId,
              tranId == "succeeded" ? placedKey : waitingKey,
              msg,
              true,
            );
          } else if (paymentMethod ==
              UiUtils.getTranslatedLabel(context, payStackLblLabel)) {
            addTransaction(tranId, orderId, "success", msg, true);
          } else if (paymentMethod ==
              UiUtils.getTranslatedLabel(context, paytmLblLabel)) {
            addTransaction(tranId, orderId, "success", msg, true);
          } else if (paymentMethod ==
              UiUtils.getTranslatedLabel(context, midtransLable)) {
            midtrasPayment(orderId, waitingKey, msg, true);
          } else if (paymentMethod ==
              UiUtils.getTranslatedLabel(context, phonePeLable)) {
            if (kDebugMode) {
              print(
                '\n→ Proceeding to PhonePe payment with Order ID: $orderId',
              );
            }
            double paymentAmount = total();
            phonepeWebPayment(orderId, paymentAmount);
          } else if (paymentMethod ==
              UiUtils.getTranslatedLabel(context, flutterWaveLblLabel)) {
            clearAll();
            context.read<GetCartCubit>().clearCartModel();
            flutterWavePayment(orderId);
          } else {
            clearAll();

            await Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (context) =>
                        ThankYouForOrderScreen(orderId: orderId.toString()),
              ),
            );
            context.read<GetCartCubit>().clearCartModel();
          }
          context.read<SystemConfigCubit>().getSystemConfig(
            context.read<AuthCubit>().getId(),
          );
        } else {
          if (kDebugMode) {
            print('\n✗ Order Creation Failed');
            print('Error: $error');
            print('Message: $msg');
            print('Status Code: ${getdata["status_code"]}');
            print('╔═══════════════════════════════════════════════════════╗');
            print('║     PLACE ORDER API CALL - FAILED                   ║');
            print('╚═══════════════════════════════════════════════════════╝');
          }

          if (getdata["status_code"].toString() == "102") {
            reLogin(context);
          }
          if (!mounted) return;
          UiUtils.setSnackBar(
            UiUtils.getTranslatedLabel(context, paymentLabel),
            msg!,
            context,
            false,
            type: "2",
          );
          if (mounted) {
            setState(() {
              _placeOrder = false;
            });
          }
        }
      } else {
        if (kDebugMode) {
          print('\n✗ HTTP Error');
          print('Status Code: ${response.statusCode}');
          print('Response Body: ${response.body}');
          print('╔═══════════════════════════════════════════════════════╗');
          print('║     PLACE ORDER API CALL - HTTP ERROR              ║');
          print('╚═══════════════════════════════════════════════════════╝');
        }
      }
    } on TimeoutException catch (e) {
      if (kDebugMode) {
        print('\n✗ Timeout Exception in placeOrder');
        print('Error: $e');
        print('╔═══════════════════════════════════════════════════════╗');
        print('║     PLACE ORDER API CALL - TIMEOUT                  ║');
        print('╚═══════════════════════════════════════════════════════╝');
      }

      if (mounted) {
        setState(() {
          _placeOrder = false;
        });
      }
      UiUtils.setSnackBar(
        UiUtils.getTranslatedLabel(context, paymentLabel),
        StringsRes.somethingMsg,
        context,
        false,
        type: "2",
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('\n✗ Exception in placeOrder');
        print('Error Type: ${e.runtimeType}');
        print('Error: $e');
        print('Stack Trace: $stackTrace');
        print('╔═══════════════════════════════════════════════════════╗');
        print('║     PLACE ORDER API CALL - EXCEPTION               ║');
        print('╚═══════════════════════════════════════════════════════╝');
      }

      if (mounted) {
        setState(() {
          _placeOrder = false;
        });
      }
      UiUtils.setSnackBar(
        UiUtils.getTranslatedLabel(context, paymentLabel),
        e.toString(),
        context,
        false,
        type: "2",
      );
    }
  }

  Future<void> paypalPayment(String orderId) async {
    try {
      var parameter = {
        userIdKey: context.read<AuthCubit>().getId(),
        orderIdKey: orderId,
        amountKey: total().toStringAsFixed(2),
      };
      Response response = await post(
        Uri.parse(Api.getPaypalLinkUrl),
        body: parameter,
        headers: Api.getHeaders(),
      ).timeout(const Duration(seconds: 50));

      var getdata = json.decode(response.body);

      bool error = getdata["error"];
      String? msg = getdata["message"];
      if (!error) {
        String? data = getdata["data"];
        Navigator.push(
          context,
          CupertinoPageRoute(
            builder:
                (BuildContext context) => PaypalWebView(
                  url: data,
                  from: "order",
                  orderId: orderId,
                  addNote: widget.addNote,
                ),
          ),
        );
      } else {
        if (getdata["status_code"].toString() == "102") {
          reLogin(context);
        }
        UiUtils.setSnackBar(
          UiUtils.getTranslatedLabel(context, paymentLabel),
          msg!,
          context,
          false,
          type: "2",
        );
      }
    } on TimeoutException catch (_) {
      UiUtils.setSnackBar(
        UiUtils.getTranslatedLabel(context, paymentLabel),
        StringsRes.somethingMsg,
        context,
        false,
        type: "2",
      );
    }
  }

  clearAll() {
    finalTotal = 0;
    subTotal = 0;
    taxPercentage = 0;
    deliveryCharge = 0;
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {});

    promoAmt = 0;
    remWalBal = 0;
    walletBalanceUsed = 0;
    paymentMethod = '';
    promoCode = '';
    couponId = null;
    isPromoValid = false;
    isUseWallet = false;
    isPayLayShow = true;
    selectedMethod = null;
    orderTypeIndex = 0;
  }

  midtrasPayment(
    String orderID,
    String? status,
    String? msg,
    bool redirect,
  ) async {
    try {
      setState(() {
        _placeOrder = true;
      });

      var parameter = {
        amountKey: "${total().toStringAsFixed(2)}",
        userIdKey: context.read<AuthCubit>().getId(),
        orderIdKey: orderID,
      };
      await post(
            Uri.parse(Api.createMidtransTransactionUrl),
            body: parameter,
            headers: Api.getHeaders(),
          )
          .timeout(const Duration(seconds: 50))
          .then(
            (result) {
              var getdata = json.decode(result.body);
              bool error = getdata['error'];
              String? msg = getdata['message'];
              if (!error) {
                var data = getdata['data'];

                String redirectUrl = data['redirect_url'];
                setState(() {
                  _placeOrder = false;
                });
                Navigator.push(
                  context,
                  CupertinoPageRoute(
                    builder:
                        (BuildContext context) => MidTrashWebview(
                          url: redirectUrl,
                          from: 'order',
                          orderId: orderID,
                        ),
                  ),
                ).then((value) async {
                  if (value == 'true') {
                    setState(() {
                      _placeOrder = true;
                    });
                  } else {}
                });
              } else {
                UiUtils.setSnackBar(
                  UiUtils.getTranslatedLabel(context, paymentLabel),
                  msg.toString(),
                  context,
                  false,
                  type: "2",
                );
              }
            },
            onError: (error) {
              UiUtils.setSnackBar(
                UiUtils.getTranslatedLabel(context, paymentLabel),
                error.toString(),
                context,
                false,
                type: "2",
              );
            },
          );
    } on TimeoutException catch (_) {
      UiUtils.setSnackBar(
        UiUtils.getTranslatedLabel(context, paymentLabel),
        StringsRes.somethingMsg,
        context,
        false,
        type: "2",
      );
    }
  }

  Future<Map<String, dynamic>> updateOrderStatus({
    required String status,
    required String orderId,
  }) async {
    var parameter = {orderIdKey: orderId, statusKey: status};
    var response = await post(
      Uri.parse(Api.updateOrderStatusUrl),
      body: parameter,
      headers: Api.getHeaders(),
    ).timeout(const Duration(seconds: 50));
    print('order update status result****$response');
    var result = json.decode(response.body);
    return {'error': result['error'], 'message': result['message']};
  }

  Future<void> deleteOrder(String orderId) async {
    try {
      var parameter = {
        orderIdKey: orderId,
        cityIdKey: context.read<CityDeliverableCubit>().getCityId(),
      };

      Response response = await post(
        Uri.parse(Api.deleteOrderUrl),
        body: parameter,
        headers: Api.getHeaders(),
      ).timeout(const Duration(seconds: 50));
      var getdata = json.decode(response.body);
      print('getdata*****delete order****$getdata');
      bool error = getdata['error'];
      if (!error) {}

      if (mounted) {
        setState(() {});
      }

      Navigator.of(context).pop();
    } on TimeoutException catch (_) {
      UiUtils.setSnackBar(
        UiUtils.getTranslatedLabel(context, paymentLabel),
        StringsRes.somethingMsg,
        context,
        false,
        type: "2",
      );

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print('deleteOrder error: $e');
      if (mounted) {
        UiUtils.setSnackBar(
          UiUtils.getTranslatedLabel(context, paymentLabel),
          StringsRes.somethingMsg,
          context,
          false,
          type: "2",
        );
        setState(() {
          _placeOrder = false;
        });
      }
    }
  }

  stripePayment() async {
    int amountdata = (total() * 100).toInt();
    var response = await StripeService.payWithPaymentSheet(
      amount: amountdata.toString(),
      currency: stripeCurCode,
      from: "order",
      context: context,
    );

    if (response.message == "Transaction successful") {
      placeOrder(response.status);
    } else if (response.status == 'pending' || response.status == "captured") {
      placeOrder(response.status);
    } else {
      if (mounted) {
        setState(() {
          _placeOrder = false;
        });
      }
    }
    if (response.status == 'succeeded') {
      UiUtils.setSnackBar(
        UiUtils.getTranslatedLabel(context, paymentLabel),
        response.message!,
        context,
        false,
        type: "1",
      );
    } else {
      print("error:${response.status}--${response.message}");
      UiUtils.setSnackBar(
        UiUtils.getTranslatedLabel(context, paymentLabel),
        response.message!,
        context,
        false,
        type: "2",
      );
    }
  }

  Future<void> addTransaction(
    String? tranId,
    String orderID,
    String? status,
    String? msg,
    bool redirect,
  ) async {
    print("stripe");
    try {
      var parameter = {
        userIdKey: context.read<AuthCubit>().getId(),
        orderIdKey: orderID,
        typeKey: paymentMethod,
        txnIdKey: tranId,
        amountKey: total().toStringAsFixed(2),
        statusKey: status,
        messageKey: msg,
      };
      Response response = await post(
        Uri.parse(Api.addTransactionUrl),
        body: parameter,
        headers: Api.getHeaders(),
      ).timeout(const Duration(seconds: 50));

      var getdata = json.decode(response.body);
      print("data:$getdata-----$parameter");

      bool error = getdata["error"];

      if (!error) {
        if (redirect) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) =>
                      ThankYouForOrderScreen(orderId: orderID.toString()),
            ),
          );
          context.read<GetCartCubit>().clearCartModel();
        }
      } else {
        if (getdata["status_code"].toString() == "102") {
          reLogin(context);
        }
        if (!mounted) return;
        UiUtils.setSnackBar(
          UiUtils.getTranslatedLabel(context, paymentLabel),
          msg!,
          context,
          false,
          type: "2",
        );
      }
    } on TimeoutException catch (_) {
      UiUtils.setSnackBar(
        UiUtils.getTranslatedLabel(context, paymentLabel),
        StringsRes.somethingMsg,
        context,
        false,
        type: "2",
      );
    }
  }

  Future<void> flutterWavePayment(String orderId) async {
    try {
      setState(() {
        _placeOrder = true;
      });
      var parameter = {
        referenceKey: orderId,
        // amountKey: "${total().toStringAsFixed(2)}",
        userIdKey: context.read<AuthCubit>().getId(),
      };

      Response response = await post(
        Uri.parse(Api.flutterwaveWebviewUrl),
        body: parameter,
        headers: Api.getHeaders(),
      ).timeout(const Duration(seconds: 50));
      print("payment" + response.body.toString());
      if (response.statusCode == 200) {
        var getdata = json.decode(response.body);

        bool error = getdata["error"];
        String? msg = getdata["message"];
        if (!error) {
          var data = getdata["link"];
          setState(() {
            _placeOrder = false;
          });
          // if (!mounted) return;
          Navigator.push(
            context,
            CupertinoPageRoute(
              builder:
                  (BuildContext context) => PaypalWebView(
                    url: data,
                    from: "order",
                    addNote: widget.addNote,
                    orderId: orderId,
                  ),
            ),
          ).then((value) async {
            setState(() {
              _placeOrder = false;
            });
          });
        } else {
          if (mounted) {
            setState(() {
              _placeOrder = false;
            });
          }
          if (getdata["status_code"].toString() == "102") {
            reLogin(context);
          }
          if (!mounted) return;
          UiUtils.setSnackBar(
            UiUtils.getTranslatedLabel(context, paymentLabel),
            msg!,
            context,
            false,
            type: "2",
          );
        }
      }
    } on TimeoutException catch (_) {
      UiUtils.setSnackBar(
        UiUtils.getTranslatedLabel(context, paymentLabel),
        StringsRes.somethingMsg,
        context,
        false,
        type: "2",
      );
    }
  }

  codeMethodCheck() {
    for (int i = 0; i < cartModel.data!.length; i++) {
      codAllowedList.add(cartModel.data![i].productDetails![0].codAllowed!);
      print("codData$codAllowedList");
    }
    if (codAllowedList.contains("0")) {
      if (paymentMethod ==
          UiUtils.getTranslatedLabel(context, caseOnDeliveryLblLabel)) {
        cod = false;
        codAllowed = false;
      }
    }
  }

  @override
  void dispose() {
    if (_razorpay != null) _razorpay!.clear();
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
                  UiUtils.getTranslatedLabel(context, paymentLabel),
                  const PreferredSize(
                    preferredSize: Size.zero,
                    child: SizedBox(),
                  ),
                ),
                bottomNavigationBar: ButtonContainer(
                  color: Theme.of(context).colorScheme.secondary,
                  height: height,
                  width: width,
                  text: UiUtils.getTranslatedLabel(context, placeOrderLabel),
                  start: width! / 40.0,
                  end: width! / 40.0,
                  bottom: height! / 55.0,
                  top: 0,
                  status: _placeOrder,
                  borderColor: Theme.of(context).colorScheme.secondary,
                  textColor: white,
                  onPressed: () {
                    if (paymentMethod == null || paymentMethod!.isEmpty) {
                      setState(() {
                        _placeOrder = false;
                      });

                      UiUtils.setSnackBar(
                        UiUtils.getTranslatedLabel(context, paymentLabel),
                        StringsRes.selectPaymentMethod,
                        context,
                        false,
                        type: "2",
                      );
                    } else {
                      if (paymentMethod ==
                          UiUtils.getTranslatedLabel(
                            context,
                            caseOnDeliveryLblLabel,
                          )) {
                        if (codAllowedList.contains("0")) {
                          UiUtils.setSnackBar(
                            UiUtils.getTranslatedLabel(context, paymentLabel),
                            StringsRes.selectAnotherPaymentMethod,
                            context,
                            false,
                            type: "2",
                          );
                        } else {
                          if (mounted) {
                            setState(() {
                              _placeOrder = true;
                            });
                          }
                          doPayment();
                        }
                      } else {
                        if (mounted) {
                          setState(() {
                            _placeOrder = true;
                          });
                        }
                        doPayment();
                      }
                    }
                  },
                ),
                body: BlocBuilder<AuthCubit, AuthState>(
                  builder: (context, state) {
                    return (context.read<AuthCubit>().state is AuthInitial ||
                            context.read<AuthCubit>().state is Unauthenticated)
                        ? Container()
                        : BlocConsumer<GetCartCubit, GetCartState>(
                          bloc: context.read<GetCartCubit>(),
                          listener: (context, state) {},
                          builder: (context, state) {
                            if (state is GetCartProgress ||
                                state is GetCartInitial) {
                              return CartSimmer(width: width!, height: height!);
                            }
                            if (state is GetCartFailure) {
                              return Center(
                                child: Text(
                                  state.errorMessage.toString(),
                                  textAlign: TextAlign.center,
                                ),
                              );
                            }
                            final cartList =
                                (state as GetCartSuccess).cartModel;
                            cartModel = cartList;

                            return Container(
                              height: height!,
                              margin: EdgeInsetsDirectional.only(
                                top: height! / 80.0,
                              ),
                              padding: EdgeInsetsDirectional.only(
                                start: width! / 20.0,
                                end: width! / 20.0,
                              ),
                              width: width,
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: EdgeInsetsDirectional.only(
                                        start: width! / 30.0,
                                        end: width! / 30.0,
                                        top: height! / 40.0,
                                        bottom: height! / 40.0,
                                      ),
                                      decoration:
                                          DesignConfig.boxDecorationContainer(
                                            Theme.of(
                                              context,
                                            ).colorScheme.onSurface,
                                            10.0,
                                          ),
                                      child: Row(
                                        children: [
                                          Text(
                                            UiUtils.getTranslatedLabel(
                                              context,
                                              totalBillLabel,
                                            ),
                                            style: TextStyle(
                                              color:
                                                  Theme.of(
                                                    context,
                                                  ).colorScheme.onSecondary,
                                              fontWeight: FontWeight.w600,
                                              fontStyle: FontStyle.normal,
                                              fontSize: 12.0,
                                            ),
                                          ),
                                          const Spacer(),
                                          BlocBuilder<
                                            SystemConfigCubit,
                                            SystemConfigState
                                          >(
                                            builder: (context, state) {
                                              return Text(
                                                "${context.read<SystemConfigCubit>().getCurrency()}${total().toStringAsFixed(2)}",
                                                style: TextStyle(
                                                  color:
                                                      Theme.of(
                                                        context,
                                                      ).colorScheme.primary,
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle: FontStyle.normal,
                                                  fontSize: 14.0,
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                    BlocBuilder<
                                      SystemConfigCubit,
                                      SystemConfigState
                                    >(
                                      builder: (context, state) {
                                        return Container(
                                          margin: EdgeInsetsDirectional.only(
                                            top: height! / 80.0,
                                          ),
                                          decoration:
                                              DesignConfig.boxDecorationContainer(
                                                Theme.of(
                                                  context,
                                                ).colorScheme.onSurface,
                                                10.0,
                                              ),
                                          child:
                                              context
                                                              .read<
                                                                SystemConfigCubit
                                                              >()
                                                              .getWallet() !=
                                                          "0" &&
                                                      context
                                                          .read<
                                                            SystemConfigCubit
                                                          >()
                                                          .getWallet()
                                                          .isNotEmpty &&
                                                      context
                                                              .read<
                                                                SystemConfigCubit
                                                              >()
                                                              .getWallet() !=
                                                          ""
                                                  ? Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.start,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Padding(
                                                        padding:
                                                            EdgeInsetsDirectional.only(
                                                              top:
                                                                  height! /
                                                                  60.0,
                                                              start:
                                                                  width! / 30.0,
                                                            ),
                                                        child: Text(
                                                          UiUtils.getTranslatedLabel(
                                                            context,
                                                            walletLabel,
                                                          ),
                                                          style: TextStyle(
                                                            color:
                                                                Theme.of(
                                                                      context,
                                                                    )
                                                                    .colorScheme
                                                                    .onSecondary,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            fontStyle:
                                                                FontStyle
                                                                    .normal,
                                                            fontSize: 14.0,
                                                          ),
                                                        ),
                                                      ),
                                                      Padding(
                                                        padding:
                                                            EdgeInsetsDirectional.only(
                                                              top:
                                                                  height! /
                                                                  80.0,
                                                            ),
                                                        child: Divider(
                                                          color: lightFont
                                                              .withValues(
                                                                alpha: 0.50,
                                                              ),
                                                          height: 1.0,
                                                        ),
                                                      ),
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 8.0,
                                                            ),
                                                        child: CheckboxListTile(
                                                          checkboxShape:
                                                              RoundedRectangleBorder(
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      10,
                                                                    ),
                                                              ),
                                                          dense: true,
                                                          activeColor:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .primary,
                                                          contentPadding:
                                                              const EdgeInsets.all(
                                                                0,
                                                              ),
                                                          value: isUseWallet,
                                                          onChanged: context.read<SystemConfigCubit>().state is SystemConfigFetchInProgress ||
                                                                    double.parse(
                                                                      context
                                                                          .read<SystemConfigCubit>()
                                                                          .getWallet(),
                                                                    ) <= 0
                                                              ? null
                                                              : (
                                                            bool? value,
                                                          ) {
                                                            if (mounted) {
                                                              setState(() {
                                                                isUseWallet =
                                                                    value;
                                                                if (value!) {
                                                                  if (total() <=
                                                                      double.parse(
                                                                        context
                                                                            .read<
                                                                              SystemConfigCubit
                                                                            >()
                                                                            .getWallet(),
                                                                      )) {
                                                                    remWalBal =
                                                                        (double.parse(
                                                                              context
                                                                                  .read<
                                                                                    SystemConfigCubit
                                                                                  >()
                                                                                  .getWallet(),
                                                                            ) -
                                                                            total());
                                                                    walletBalanceUsed =
                                                                        total();
                                                                    paymentMethod =
                                                                        UiUtils.getTranslatedLabel(
                                                                          context,
                                                                          walletLabel,
                                                                        );

                                                                    isPayLayShow =
                                                                        false;
                                                                    selectedMethod =
                                                                        null;
                                                                    for (var element in paymentModel) {
                                                                      element.isSelected = false;
                                                                    }
                                                                  } else {
                                                                    remWalBal =
                                                                        0;
                                                                    walletBalanceUsed = double.parse(
                                                                      context
                                                                          .read<
                                                                            SystemConfigCubit
                                                                          >()
                                                                          .getWallet(),
                                                                    );
                                                                    isPayLayShow =
                                                                        true;
                                                                  }
                                                                } else {
                                                                  print("[WALLET] Deselected - paymentMethod before reset: '$paymentMethod', selectedMethod: $selectedMethod");
                                                                  remWalBal = double.parse(
                                                                    context
                                                                        .read<
                                                                          SystemConfigCubit
                                                                        >()
                                                                        .getWallet(),
                                                                  );

                                                                  walletBalanceUsed =
                                                                      0;
                                                                  isPayLayShow =
                                                                      true;
                                                                  paymentMethod =
                                                                      '';
                                                                  selectedMethod =
                                                                      null;
                                                                  for (var element in paymentModel) {
                                                                    element.isSelected = false;
                                                                  }
                                                                  print("[WALLET] After deselect - paymentMethod: '$paymentMethod', selectedMethod: $selectedMethod");
                                                                }
                                                              });
                                                            }
                                                          },
                                                          title: Text(
                                                            isUseWallet!
                                                                ? UiUtils.getTranslatedLabel(
                                                                  context,
                                                                  remainingBalanceLabel,
                                                                )
                                                                : UiUtils.getTranslatedLabel(
                                                                  context,
                                                                  balanceLabel,
                                                                ),
                                                            style: TextStyle(
                                                              color: double.parse(
                                                                        context.read<SystemConfigCubit>().getWallet(),
                                                                      ) <= 0
                                                                  ? Theme.of(context).disabledColor
                                                                  : Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .onSecondary,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w400,
                                                              fontStyle:
                                                                  FontStyle
                                                                      .normal,
                                                              fontSize: 12.0,
                                                            ),
                                                          ),
                                                          subtitle: Text(
                                                            isUseWallet!
                                                                ? "${context.read<SystemConfigCubit>().getCurrency()}${remWalBal.toStringAsFixed(2)}"
                                                                : "${context.read<SystemConfigCubit>().getCurrency()}${double.parse(context.read<SystemConfigCubit>().getWallet()).toStringAsFixed(2)}",
                                                            style: TextStyle(
                                                              color: double.parse(
                                                                        context.read<SystemConfigCubit>().getWallet(),
                                                                      ) <= 0
                                                                  ? Theme.of(context).disabledColor
                                                                  : Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .primary,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              fontStyle:
                                                                  FontStyle
                                                                      .normal,
                                                              fontSize: 16.0,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  )
                                                  : Container(),
                                        );
                                      },
                                    ),
                                    isPayLayShow!
                                        ? Container(
                                          decoration:
                                              DesignConfig.boxDecorationContainer(
                                                Theme.of(
                                                  context,
                                                ).colorScheme.onSurface,
                                                10.0,
                                              ),
                                          margin: EdgeInsetsDirectional.only(
                                            top: height! / 80.0,
                                          ),
                                          child: Column(
                                            children: [
                                              Row(
                                                children: [
                                                  Padding(
                                                    padding:
                                                        EdgeInsetsDirectional.only(
                                                          top: height! / 60.0,
                                                          start: width! / 30.0,
                                                        ),
                                                    child: Text(
                                                      UiUtils.getTranslatedLabel(
                                                        context,
                                                        paymentMethodLabel,
                                                      ),
                                                      style: TextStyle(
                                                        color:
                                                            Theme.of(context)
                                                                .colorScheme
                                                                .onSecondary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontStyle:
                                                            FontStyle.normal,
                                                        fontSize: 14.0,
                                                      ),
                                                    ),
                                                  ),
                                                  const Spacer(),
                                                ],
                                              ),
                                              Padding(
                                                padding:
                                                    EdgeInsetsDirectional.only(
                                                      top: height! / 80.0,
                                                      bottom: height! / 80.0,
                                                    ),
                                                child: Divider(
                                                  color: lightFont.withValues(
                                                    alpha: 0.50,
                                                  ),
                                                  height: 1.0,
                                                ),
                                              ),
                                              ListView.builder(
                                                shrinkWrap: true,
                                                physics:
                                                    const NeverScrollableScrollPhysics(),
                                                itemCount:
                                                    paymentMethodList.length,
                                                itemBuilder: (context, index) {
                                                  if (index == 0 && cod) {
                                                    return paymentItem(index);
                                                  } else if (index == 1 &&
                                                      paypal) {
                                                    return paymentItem(index);
                                                  } else if (index == 2 &&
                                                      razorpay) {
                                                    return paymentItem(index);
                                                  } else if (index == 3 &&
                                                      paystack) {
                                                    return paymentItem(index);
                                                  } else if (index == 4 &&
                                                      flutterwave) {
                                                    return paymentItem(index);
                                                  } else if (index == 5 &&
                                                      stripe) {
                                                    return paymentItem(index);
                                                  } else if (index == 6 &&
                                                      paytm) {
                                                    return paymentItem(index);
                                                  } else if (index == 7 &&
                                                      midtrans) {
                                                    return paymentItem(index);
                                                  } else if (index == 8 &&
                                                      phonepe) {
                                                    return paymentItem(index);
                                                  } else {
                                                    return Container();
                                                  }
                                                },
                                              ),
                                            ],
                                          ),
                                        )
                                        : Container(),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                  },
                ),
              ),
    );
  }

  Widget paymentItem(int index) {
    return InkWell(
      onTap: () {
        if (mounted) {
          setState(() {
            selectedMethod = index;
            paymentMethod = paymentMethodList[selectedMethod!]!;
            print("[PAYMENT_ITEM] index: $index, paymentMethod set to: '$paymentMethod', isUseWallet: $isUseWallet");

            for (var element in paymentModel) {
              element.isSelected = false;
            }
            paymentModel[index].isSelected = true;

            setState(() {
              _placeOrder = false;
            });
          });
        }
      },
      child:
          paymentModel.isNotEmpty
              ? RadioItem(paymentModel[index], height: height, width: width)
              : Container(),
    );
  }
}
