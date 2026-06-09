import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:project/app/routes.dart';
import 'package:project/cubit/notificatiion/notificationCubit.dart';
import 'package:project/ui/screen/settings/no_internet_screen.dart';
import 'package:project/ui/widgets/noDataContainer.dart';
import 'package:project/ui/widgets/simmer/notificationSimmer.dart';
import 'package:project/utils/constants.dart';
import 'package:project/utils/labelKeys.dart';
import 'package:project/utils/uiUtils.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:project/ui/styles/design.dart';
import 'package:project/utils/string.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';

import 'package:project/utils/internetConnectivity.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  NotificationScreenState createState() => NotificationScreenState();
  static Route<dynamic> route(RouteSettings routeSettings) {
    return CupertinoPageRoute(
        builder: (_) => BlocProvider<NotificationCubit>(
              create: (_) => NotificationCubit(),
              child: const NotificationScreen(),
            ));
  }
}

class NotificationScreenState extends State<NotificationScreen> {
  double? width, height;
  ScrollController controller = ScrollController();
  List<ConnectivityResult> _connectionStatus = [ConnectivityResult.none];
  final Connectivity _connectivity = Connectivity();
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  @override
  void initState() {
    CheckInternet.initConnectivity().then((List<ConnectivityResult> results) {
      if (results.isNotEmpty) {
        setState(() {
          _connectionStatus = results;
        });
      }
    });

    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((List<ConnectivityResult> results) {
      if (results.isNotEmpty) {
        CheckInternet.updateConnectionStatus(results).then((value) {
          setState(() {
            _connectionStatus = value;
          });
        });
      }
    });
    controller.addListener(scrollListener);
    Future.delayed(Duration.zero, () {
      context.read<NotificationCubit>().fetchNotification(perPage);
    });
    super.initState();
  }

  scrollListener() {
    if (controller.position.maxScrollExtent == controller.offset) {
      if (context.read<NotificationCubit>().hasMoreData()) {
        context.read<NotificationCubit>().fetchMoreNotificationData(perPage);
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    _connectivitySubscription.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
    super.dispose();
  }

  Widget noNotificationData(){
    return NoDataContainer(
                  image: "no_notification",
                  title: UiUtils.getTranslatedLabel(context, noNotificationFoundLabel),
                  subTitle: UiUtils.getTranslatedLabel(context, noNotificationFoundSubTitleLabel),
                  width: width!,
                  height: height!);
  }

  Widget notificationData() {
    return BlocConsumer<NotificationCubit, NotificationState>(
        bloc: context.read<NotificationCubit>(),
        listener: (context, state) {},
        builder: (context, state) {
          if (state is NotificationProgress || state is NotificationInitial) {
            return NotificationSimmer(width: width, height: height);
          }
          if (state is NotificationFailure) {
            return noNotificationData(); 
          }
          final notificationList = (state as NotificationSuccess).notificationList;
          final hasMore = state.hasMore;
          return notificationList.isEmpty
              ? noNotificationData()
              : ListView.builder(
                controller: controller,
                itemCount: notificationList.length + (hasMore ? 1 : 0),
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const BouncingScrollPhysics(),
                itemBuilder: (context, index) {
                  if (hasMore && index == notificationList.length) {
                    return Center(child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary),
                    ));
                  }
                  return GestureDetector(
                          onTap: () {
                            if (notificationList[index].type == "categories") {
                              Navigator.of(context).pushNamed(Routes.cuisineDetail,
                                  arguments: {'categoryId': notificationList[index].typeId!, 'name': UiUtils.getTranslatedLabel(context, deliciousCuisineLabel)});
                            } else {
                              UiUtils.setSnackBar(UiUtils.getTranslatedLabel(context, notificationLabel), StringsRes.normalNotification, context, false, type: "1");
                            }
                          },
                          child: Container(
                              margin: EdgeInsetsDirectional.only(start: width! / 20.0, end: width! / 20.0, bottom: height! / 50.0),
                              decoration: DesignConfig.boxDecorationContainer(Theme.of(context).colorScheme.onSurface, 10.0),
                              width: width,
                              child: Padding(
                                padding: EdgeInsetsDirectional.only(
                                    top: width! / 32.0, bottom: width! / 32.0, start: width! / 32.0, end: width! / 32.0),
                                child: Row(
                                  children: [
                                    Container(
                                        height: 39.0,
                                        width: 39.0,
                                        decoration: DesignConfig.boxDecorationContainer(Theme.of(context).colorScheme.onSurface, 10.0),
                                        margin: EdgeInsetsDirectional.only(end: width! / 32.0),
                                        child: notificationList[index].image==""?SvgPicture.asset(
                                                DesignConfig.setSvgPath("notification_thumb"),
                                                width: 10.0,
                                                height: 10.0,
                                              ): ClipRRect(
                                                  borderRadius: const BorderRadius.all(Radius.circular(5.0)),
                                                  child: DesignConfig.imageWidgets(notificationList[index].image!, 40.0, 40.0, "2"))),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.start,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            notificationList[index].title!,
                                            textAlign: TextAlign.start,
                                            style: TextStyle(color: Theme.of(context).colorScheme.onSecondary, fontSize: 14, fontWeight: FontWeight.w500),
                                            maxLines: 2,
                                          ),
                                          
                                          Text(notificationList[index].message!,
                                              textAlign: TextAlign.start,
                                              maxLines: 2,
                                              style: TextStyle(color: Theme.of(context).colorScheme.onSecondary, fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                        );
                },
              );
        });
  }

  Future<void> refreshList() async {
    context.read<NotificationCubit>().fetchNotification(perPage);
  }

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarIconBrightness: Brightness.dark,
      ),
      child: _connectionStatus == connectivityCheck
          ? const NoInternetScreen()
          : Scaffold(
              appBar: DesignConfig.appBar(context, width!, UiUtils.getTranslatedLabel(context, notificationLabel), const PreferredSize(
                                preferredSize: Size.zero,child:SizedBox())),
              body: Container(
                  margin: EdgeInsetsDirectional.only(top: height! / 80.0),
                  
                  width: width, height: height! / 1.1,
                  child: RefreshIndicator(onRefresh: refreshList, color: Theme.of(context).colorScheme.primary, child: notificationData())),
            ),
    );
  }
}
