import 'dart:async';
import 'dart:convert';
import 'package:project/cubit/address/cityDeliverableCubit.dart';
import 'package:project/cubit/auth/authCubit.dart';
import 'package:project/cubit/cart/getCartCubit.dart';
import 'package:project/ui/styles/color.dart';
import 'package:project/ui/styles/design.dart';
import 'package:project/utils/api.dart';
import 'package:project/utils/string.dart'; 
import 'package:project/ui/screen/order/thank_you_for_order.dart';
import 'package:project/utils/apiBodyParameterLabels.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

class PhonePeWebView extends StatefulWidget {
  final String? url,
      from,
      orderId,
      amount,
      userId,
      mobile,
      phonepeTransactionId;

  const PhonePeWebView({
    Key? key,
    this.url,
    this.from,
    this.orderId,
    this.amount,
    this.userId,
    this.mobile,
    this.phonepeTransactionId,
  }) : super(key: key);

  @override
  State<StatefulWidget> createState() {
    return StatePhonePeWebView();
  }
}

class StatePhonePeWebView extends State<PhonePeWebView> {
  String message = "";
  bool isloading = true;
  GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  late final WebViewController _controller;
  DateTime? currentBackPressTime;
  bool _isProcessing = false;
  double? width, height;

  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      print('\n═══════════════════════════════════════════════════════');
      print('PhonePe WebView Initialized');
      print('From: ${widget.from}');
      print('Order ID: ${widget.orderId}');
      print('Amount: ${widget.amount}');
      print('URL: ${widget.url}');
      print('═══════════════════════════════════════════════════════\n');
    }
    webViewInitiliased();
  }

  webViewInitiliased() {
    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    final WebViewController controller =
        WebViewController.fromPlatformCreationParams(params);

    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (kDebugMode) {
              print('PhonePe WebView is loading (progress : $progress%)');
            }
          },
          onPageStarted: (String url) {
            if (kDebugMode) {
              print('PhonePe Page started loading: $url');
            }
          },
          onPageFinished: (String url) {
            if (kDebugMode) {
              print('PhonePe Page finished loading: $url');
            }
            setState(() {
              isloading = false;
            });
          },
          onWebResourceError: (WebResourceError error) {
            if (kDebugMode) {
              print('''
PhonePe Page resource error:
  code: ${error.errorCode}
  description: ${error.description}
  errorType: ${error.errorType}
  isForMainFrame: ${error.isForMainFrame}
          ''');
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            if (kDebugMode) {
              print(
                '\n═══════════════════════════════════════════════════════',
              );
              print('🔄 PhonePe WebView - Navigation Request');
              print('URL: ${request.url}');
              print('isMainFrame: ${request.isMainFrame}');
              print(
                '═══════════════════════════════════════════════════════\n',
              );
            }

            // Check if URL contains TransactionID parameter (payment completed)
            if (request.url.contains('TransactionID=') ||
                request.url.contains('transactionId=') ||
                request.url.contains('transaction_id=')) {
              if (mounted) {
                setState(() {
                  isloading = true;
                });
              }

              String responseUrl = request.url;
              if (kDebugMode) {
                print('\n🎯 PhonePe Redirect URL DETECTED!');
                print('Full URL: $responseUrl');
              }
              if (kDebugMode) {
                print('\n🎯 PhonePe Payment redirect detected!');
                print('Calling phonepe_check_status API to verify payment...');
                print(
                  'PhonePe Transaction ID: ${widget.phonepeTransactionId}\n',
                );
              }

              // Call phonepe_check_status API to verify payment status
              checkPaymentStatus();

              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ),
      )
      ..addJavaScriptChannel(
        'Toaster',
        onMessageReceived: (JavaScriptMessage message) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(message.message)));
        },
      )
      ..loadRequest(Uri.parse(widget.url!));

    // Enable debugging for Android
    if (controller.platform is AndroidWebViewController) {
      AndroidWebViewController.enableDebugging(true);
      (controller.platform as AndroidWebViewController)
          .setMediaPlaybackRequiresUserGesture(false);
    }

    _controller = controller;
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;
    return Scaffold(
      key: scaffoldKey,
      appBar: AppBar(
        leading: InkWell(
          onTap: () {
            DateTime now = DateTime.now();
            if (currentBackPressTime == null ||
                now.difference(currentBackPressTime!) >
                    const Duration(seconds: 2)) {
              currentBackPressTime = now;
              setSnackbar(
                StringsRes.dontPressBackDuringPayment,
              );
            } else {
              if (widget.from == "order" && widget.orderId != null) {
                if (!_isProcessing) deleteOrder();
              } else {
                Navigator.pop(context);
              }
            }
          },
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: width! / 20.0),
            child: SvgPicture.asset(
              DesignConfig.setSvgPath("back_icon"),
              width: 32,
              height: 32,
              fit: BoxFit.scaleDown,
            ),
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.onSurface,
        shadowColor: Theme.of(context).colorScheme.onSurface,
        elevation: 0,
        centerTitle: true,
        title: Text(
          StringsRes.appName,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSecondary,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, dynamic) {
          if (!didPop) onWillPop();
        },
        child: Container(
          margin: EdgeInsetsDirectional.only(top: height! / 80.0),
          decoration: DesignConfig.boxDecorationContainer(
            Theme.of(context).colorScheme.onSurface,
            10.0,
          ),
          width: width,
          child: Container(
            margin: EdgeInsetsDirectional.only(
              start: width! / 20.0,
              end: width! / 20.0,
              top: height! / 50.0,
            ),
            child: Stack(
              children: <Widget>[
                WebViewWidget(controller: _controller),
                isloading
                    ? Center(
                      child: CircularProgressIndicator(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    )
                    : const SizedBox(width: 0, height: 0),
                message.trim().isEmpty
                    ? Container()
                    : Center(
                      child: Container(
                        color: Theme.of(context).colorScheme.primary,
                        padding: const EdgeInsets.all(5),
                        margin: const EdgeInsets.all(5),
                        child: Text(
                          message,
                          style: const TextStyle(color: white),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> onWillPop() {
    DateTime now = DateTime.now();
    if (currentBackPressTime == null ||
        now.difference(currentBackPressTime!) > const Duration(seconds: 2)) {
      currentBackPressTime = now;
      setSnackbar(StringsRes.dontPressBackDuringPayment);
      return Future.value(false);
    }
    if (widget.from == "order" && widget.orderId != null) {
      if (!_isProcessing) deleteOrder();
    }
    return Future.value(true);
  }

  Future<void> checkPaymentStatus() async {
    if (kDebugMode) {
      print('\n→ Checking PhonePe payment status...');
      print('Transaction ID to check: ${widget.phonepeTransactionId}');
    }

    if (widget.phonepeTransactionId == null ||
        widget.phonepeTransactionId!.isEmpty) {
      if (kDebugMode) {
        print('❌ No phonepe transaction ID available');
      }
      setSnackbar(StringsRes.paymentVerificationFailed);
      if (mounted) {
        setState(() {
          isloading = false;
        });
      }
      Navigator.of(context).pop();
      return;
    }

    try {
      var parameter = {phonepeTransactionIdKey: widget.phonepeTransactionId};

      if (kDebugMode) {
        print('API Call: ${Api.phonepeCheckStatusUrl}');
        print('Parameters: $parameter');
      }

      Response response = await post(
        Uri.parse(Api.phonepeCheckStatusUrl),
        body: parameter,
        headers: Api.getHeaders(),
      ).timeout(const Duration(seconds: 50));

      var getdata = json.decode(response.body);

      if (kDebugMode) {
        print('\n✅ PhonePe Check Status Response:');
        print(json.encode(getdata));
      }

      bool error = getdata["error"];

      if (!error) {
        String paymentState =
            getdata["data"]["state"]?.toString().toUpperCase() ?? "";

        if (kDebugMode) {
          print('\n💳 Payment State: $paymentState');
        }

        if (mounted) {
          setState(() {
            isloading = false;
          });
        }

        // Check payment state
        if (paymentState == "COMPLETED" || paymentState == "PENDING") {
          // Success or Pending - Navigate to Thank You screen
          if (kDebugMode) {
            print(
              '✅ Payment Successful/Pending - Navigating to Thank You screen',
            );
          }

          if (widget.from == "order") {
            // Cart payment flow
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (context) => ThankYouForOrderScreen(
                      orderId: widget.orderId.toString(),
                    ),
              ),
            ).then((onValue) {
              context.read<GetCartCubit>().clearCartModel();
            });
          } else if (widget.from == "wallet") {
            Navigator.of(context).pop();
          }
        } else if (paymentState == "FAILED") {
          // Payment Failed
          if (kDebugMode) {
            print('❌ Payment Failed');
          }

          if (mounted) {
            setState(() {
              message = "Payment Failed";
            });
          }

          Timer(const Duration(seconds: 1), () async {
            if (widget.from == "order" && widget.orderId != null) {
              await deleteOrder(); // This will pop both webview and payment screen
            } else {
              Navigator.pop(context);
            }
          });
        } else {
          // Unknown state
          if (kDebugMode) {
            print('⚠️ Unknown payment state: $paymentState');
          }
          setSnackbar(StringsRes.paymentStatusUnclear);
          Navigator.of(context).pop();
        }
      } else {
        // API returned error
        String errorMessage = getdata["message"] ?? "Failed to verify payment";
        if (kDebugMode) {
          print('❌ API Error: $errorMessage');
        }
        if (mounted) {
          setState(() {
            isloading = false;
          });
        }
        Navigator.of(context).pop();
      }
    } on TimeoutException catch (_) {
      if (kDebugMode) {
        print('❌ Timeout while checking payment status');
      }
      setSnackbar(StringsRes.somethingMsg);
      if (mounted) {
        setState(() {
          isloading = false;
        });
      }
      Navigator.of(context).pop();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error checking payment status: $e');
      }
      setSnackbar(StringsRes.failedToVerifyPayment);
      if (mounted) {
        setState(() {
          isloading = false;
        });
      }
      Navigator.of(context).pop();
    }
  }

  Future<void> deleteOrder() async {
    _isProcessing = true;
    if (kDebugMode) {
      print('\n→ PhonePe: Deleting order ${widget.orderId}');
    }

    try {
      var parameter = {
        orderIdKey: widget.orderId,
        cityIdKey: context.read<CityDeliverableCubit>().getCityId(),
      };

      Response response = await post(
        Uri.parse(Api.deleteOrderUrl),
        body: parameter,
        headers: Api.getHeaders(),
      ).timeout(const Duration(seconds: 50));

      var getdata = json.decode(response.body);

      if (kDebugMode) {
        print('Delete Order Response: $getdata');
      }

      bool error = getdata['error'];
      if (!error) {
        if (kDebugMode) {
          print('Order deleted successfully');
          print('Popping webview and payment screen...');
        }
      }

      if (mounted) {
        setState(() {
          isloading = false;
        });
        context.read<GetCartCubit>().getCartUser(
          userId: context.read<AuthCubit>().getId(),
          cityId: context.read<CityDeliverableCubit>().getCityId(),
        );
        Navigator.of(context).pop(); // pop webview
        Navigator.of(context).pop(); // pop payment screen → back to cart
      }
    } catch (_) {
      _isProcessing = false;
      if (mounted) {
        setState(() {
          isloading = false;
        });
        Navigator.of(context).pop(); // pop webview
        Navigator.of(context).pop(); // pop payment screen → back to cart
      }
    }
  }

  setSnackbar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          textAlign: TextAlign.center,
          style: const TextStyle(color: black),
        ),
        backgroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 1.0,
      ),
    );
  }
}
