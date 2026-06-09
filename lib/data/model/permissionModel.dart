class Permissions {
  String? customerPrivacy;
  String? viewOrderOtp;
  String? assignRider;
  String? isEmailSettingOn;
  String? deliveryOrders;
  String? selfPickup;

  Permissions({this.customerPrivacy, this.viewOrderOtp, this.assignRider, this.isEmailSettingOn, this.deliveryOrders, this.selfPickup});

  Permissions.fromJson(Map<String, dynamic> json) {
    customerPrivacy = json['customer_privacy'];
    viewOrderOtp = json['view_order_otp'];
    assignRider = json['assign_rider'];
    isEmailSettingOn = json['is_email_setting_on'];
    deliveryOrders = json['delivery_orders'];
    selfPickup = json['self_pickup'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['customer_privacy'] = customerPrivacy;
    data['view_order_otp'] = viewOrderOtp;
    data['assign_rider'] = assignRider;
    data['is_email_setting_on'] = isEmailSettingOn;
    data['delivery_orders'] = deliveryOrders;
    data['self_pickup'] = selfPickup;
    return data;
  }

}
