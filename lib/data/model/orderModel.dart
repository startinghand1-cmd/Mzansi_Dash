import 'package:project/data/model/addOnsDataModel.dart';
import 'package:project/data/model/additionalCharges.dart';

class OrderModel {
  String? id;
  String? userId;
  String? riderId;
  String? addressId;
  String? mobile;
  String? total;
  String? deliveryCharge;
  String? isDeliveryChargeReturnable;
  String? walletBalance;
  String? totalPayable;
  String? promoCode;
  String? promoDiscount;
  String? discount;
  String? finalTotal;
  String? paymentMethod;
  String? latitude;
  String? longitude;
  String? address;
  String? deliveryTime;
  String? deliveryDate;
  List<List>? status;
  String? activeStatus;
  String? dateAdded;
  String? otp;
  String? isSelfPickUp;
  String? ownerNote;
  String? selfPickupTime;
  String? reason;
  String? notes;
  String? deliveryTip;
  String? username;
  String? countryCode;
  String? name;
  String? riderMobile;
  String? riderName;
  String? riderImage;
  String? riderRating;
  String? riderNoOfRatings;
  String? totalTaxPercent;
  String? totalTaxAmount;
  String? invoiceHtml;
  List<OrderItems>? orderItems;
  String? orderProductRating;
  String? orderRiderRating;
  List<AdditionalCharges>? additionalCharges;

  OrderModel({
    this.id,
    this.userId,
    this.riderId,
    this.addressId,
    this.mobile,
    this.total,
    this.deliveryCharge,
    this.isDeliveryChargeReturnable,
    this.walletBalance,
    this.totalPayable,
    this.promoCode,
    this.promoDiscount,
    this.discount,
    this.finalTotal,
    this.paymentMethod,
    this.latitude,
    this.longitude,
    this.address,
    this.deliveryTime,
    this.deliveryDate,
    this.status,
    this.activeStatus,
    this.dateAdded,
    this.otp,
    this.isSelfPickUp,
    this.ownerNote,
    this.selfPickupTime,
    this.reason,
    this.notes,
    this.deliveryTip,
    this.username,
    this.countryCode,
    this.name,
    this.riderMobile,
    this.riderName,
    this.riderImage,
    this.riderRating,
    this.riderNoOfRatings,
    this.totalTaxPercent,
    this.totalTaxAmount,
    this.invoiceHtml,
    this.orderItems,
    this.orderProductRating,
    this.orderRiderRating,
    this.additionalCharges,
  });

  OrderModel.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();
    userId = json['user_id']?.toString();
    riderId = json['rider_id']?.toString();
    addressId = json['address_id']?.toString();
    mobile = json['mobile']?.toString();
    total = json['total']?.toString();
    deliveryCharge = json['delivery_charge']?.toString();
    isDeliveryChargeReturnable =
        json['is_delivery_charge_returnable']?.toString();
    walletBalance = json['wallet_balance']?.toString();
    totalPayable = json['total_payable']?.toString();
    promoCode = json['promo_code']?.toString();
    promoDiscount = json['promo_discount']?.toString();
    discount = json['discount']?.toString();
    finalTotal = json['final_total']?.toString();
    paymentMethod = json['payment_method']?.toString();
    latitude = json['latitude']?.toString();
    longitude = json['longitude']?.toString();
    address = json['address']?.toString();
    deliveryTime = json['delivery_time']?.toString();
    deliveryDate = json['delivery_date']?.toString();
    if (json['status'] is List) {
      status = <List>[];
      (json['status'] as List).forEach((v) {
        status!.add(v);
      });
    } else {
      status = <List>[];
    }
    activeStatus = json['active_status']?.toString();
    dateAdded = json['date_added']?.toString();
    otp = json['otp']?.toString();
    isSelfPickUp = json['is_self_pick_up']?.toString();
    ownerNote = json['owner_note']?.toString();
    selfPickupTime = json['self_pickup_time']?.toString();
    reason = json['reason']?.toString();
    notes = json['notes']?.toString();
    deliveryTip = json['delivery_tip']?.toString();
    username = json['username']?.toString();
    countryCode = json['country_code']?.toString();
    name = json['name']?.toString();
    riderMobile = json['rider_mobile']?.toString();
    riderName = json['rider_name']?.toString();
    riderImage = json['rider_image']?.toString();
    riderRating = json['rider_rating']?.toString();
    riderNoOfRatings = json['rider_no_of_ratings']?.toString();
    totalTaxPercent = json['total_tax_percent']?.toString();
    totalTaxAmount = json['total_tax_amount']?.toString();
    invoiceHtml = json['invoice_html']?.toString();
    if (json['order_items'] is List) {
      orderItems = <OrderItems>[];
      (json['order_items'] as List).forEach((v) {
        orderItems!.add(OrderItems.fromJson(v));
      });
    } else {
      orderItems = <OrderItems>[];
    }
    orderProductRating = json["order_product_rating"] ?? "";
    orderRiderRating = json["order_rider_rating"] ?? "";
    additionalCharges = [];
    if (json['additional_charges'] != null && json['additional_charges'].toString().isNotEmpty) {
      json['additional_charges'].forEach((v) {
        additionalCharges!.add(AdditionalCharges.fromJson(v));
      });
    }else{
      additionalCharges = [];
    }
  }

  OrderModel copyWith({
    String? id,
    String? userId,
    String? riderId,
    String? addressId,
    String? mobile,
    String? total,
    String? deliveryCharge,
    String? isDeliveryChargeReturnable,
    String? walletBalance,
    String? totalPayable,
    String? promoCode,
    String? promoDiscount,
    String? discount,
    String? finalTotal,
    String? paymentMethod,
    String? latitude,
    String? longitude,
    String? address,
    String? deliveryTime,
    String? deliveryDate,
    List<List>? status,
    String? activeStatus,
    String? dateAdded,
    String? otp,
    String? isSelfPickUp,
    String? ownerNote,
    String? selfPickupTime,
    String? reason,
    String? notes,
    String? deliveryTip,
    String? username,
    String? countryCode,
    String? name,
    String? riderMobile,
    String? riderName,
    String? riderImage,
    String? riderRating,
    String? riderNoOfRatings,
    String? totalTaxPercent,
    String? totalTaxAmount,
    String? invoiceHtml,
    List<OrderItems>? orderItems,
    String? orderProductRating,
    String? orderRiderRating,
    List<AdditionalCharges>? additionalCharges
  }) {
    return OrderModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      riderId: riderId ?? this.riderId,
      addressId: addressId ?? this.addressId,
      mobile: mobile ?? this.mobile,
      total: total ?? this.total,
      deliveryCharge: deliveryCharge ?? this.deliveryCharge,
      isDeliveryChargeReturnable:
          isDeliveryChargeReturnable ?? this.isDeliveryChargeReturnable,
      walletBalance: walletBalance ?? this.walletBalance,
      totalPayable: totalPayable ?? this.totalPayable,
      promoCode: promoCode ?? this.promoCode,
      promoDiscount: promoDiscount ?? this.promoDiscount,
      discount: discount ?? this.discount,
      finalTotal: finalTotal ?? this.finalTotal,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      deliveryTime: deliveryTime ?? this.deliveryTime,
      deliveryDate: deliveryDate ?? this.deliveryDate,
      status: status ?? this.status,
      activeStatus: activeStatus ?? this.activeStatus,
      dateAdded: dateAdded ?? this.dateAdded,
      otp: otp ?? this.otp,
      isSelfPickUp: isSelfPickUp ?? this.isSelfPickUp,
      ownerNote: ownerNote ?? this.ownerNote,
      selfPickupTime: selfPickupTime ?? this.selfPickupTime,
      reason: reason ?? this.reason,
      notes: notes ?? this.notes,
      deliveryTip: deliveryTip ?? this.deliveryTip,
      username: username ?? this.username,
      countryCode: countryCode ?? this.countryCode,
      name: name ?? this.name,
      riderMobile: riderMobile ?? this.riderMobile,
      riderName: riderName ?? this.riderName,
      riderImage: riderImage ?? this.riderImage,
      riderRating: riderRating ?? this.riderRating,
      riderNoOfRatings: riderNoOfRatings ?? this.riderNoOfRatings,
      totalTaxPercent: totalTaxPercent ?? this.totalTaxPercent,
      totalTaxAmount: totalTaxAmount ?? this.totalTaxAmount,
      invoiceHtml: invoiceHtml ?? this.invoiceHtml,
      orderItems: orderItems ?? this.orderItems,
      orderProductRating: orderProductRating ?? this.orderProductRating,
      orderRiderRating: orderRiderRating ?? this.orderRiderRating,
      additionalCharges: additionalCharges ?? this.additionalCharges,
    );
  }
}

class OrderItems {
  String? id;
  String? userId;
  String? orderId;
  String? partnerId;
  String? isCredited;
  String? productName;
  String? variantName;
  List<AddOnsDataModel>? addOns;
  String? productVariantId;
  String? quantity;
  String? price;
  String? discountedPrice;
  String? taxPercent;
  String? taxAmount;
  String? discount;
  String? subTotal;
  String? dateAdded;
  String? productId;
  String? isCancelable;
  String? cancelableTill;
  String? isReturnable;
  String? image;
  String? name;
  String? indicator;
  String? type;
  String? orderCounter;
  List<RestaurantDetails>? partnerDetails;
  String? varaintIds;
  String? variantValues;
  String? attrName;
  String? imageSm;
  String? imageMd;

  OrderItems({
    this.id,
    this.userId,
    this.orderId,
    this.partnerId,
    this.isCredited,
    this.productName,
    this.variantName,
    this.productVariantId,
    this.quantity,
    this.price,
    this.discountedPrice,
    this.taxPercent,
    this.taxAmount,
    this.discount,
    this.subTotal,
    this.dateAdded,
    this.productId,
    this.isCancelable,
    this.cancelableTill,
    this.isReturnable,
    this.image,
    this.name,
    this.indicator,
    this.type,
    this.orderCounter,
    this.partnerDetails,
    this.varaintIds,
    this.variantValues,
    this.attrName,
    this.imageSm,
    this.imageMd,
  });

  OrderItems.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();
    userId = json['user_id']?.toString();
    orderId = json['order_id']?.toString();
    partnerId = json['partner_id']?.toString();
    isCredited = json['is_credited']?.toString();
    productName = json['product_name']?.toString();
    variantName = json['variant_name']?.toString();
    if (json['add_ons'] is List) {
      addOns = <AddOnsDataModel>[];
      (json['add_ons'] as List).forEach((v) {
        addOns!.add(AddOnsDataModel.fromJson(v));
      });
    } else {
      addOns = <AddOnsDataModel>[];
    }
    productVariantId = json['product_variant_id']?.toString();
    quantity = json['quantity']?.toString();
    price = json['price']?.toString();
    discountedPrice = json['discounted_price']?.toString();
    taxPercent = json['tax_percent']?.toString();
    taxAmount = json['tax_amount']?.toString();
    discount = json['discount']?.toString();
    subTotal = json['sub_total']?.toString();
    dateAdded = json['date_added']?.toString();
    productId = json['product_id']?.toString();
    isCancelable = json['is_cancelable']?.toString();
    cancelableTill = json['cancelable_till']?.toString() ?? "";
    isReturnable = json['is_returnable']?.toString();
    image = json['image']?.toString();
    name = json['name']?.toString();
    indicator = json['indicator']?.toString();
    type = json['type']?.toString();
    orderCounter = json['order_counter']?.toString();
    if (json['partner_details'] is List) {
      partnerDetails = <RestaurantDetails>[];
      (json['partner_details'] as List).forEach((v) {
        partnerDetails!.add(RestaurantDetails.fromJson(v));
      });
    } else {
      partnerDetails = <RestaurantDetails>[];
    }
    varaintIds = json['varaint_ids']?.toString();
    variantValues = json['variant_values']?.toString();
    attrName = json['attr_name']?.toString();
    imageSm = json['image_sm']?.toString();
    imageMd = json['image_md']?.toString();
  }
}

class RestaurantDetails {
  String? partnerId;
  String? isFavorite;
  String? isRestroOpen;
  String? partnerCookTime;
  String? distance;
  String? ownerName;
  String? email;
  List<String>? tags;
  String? mobile;
  String? partnerAddress;
  String? cityId;
  String? cityName;
  String? fcmId;
  String? latitude;
  String? longitude;
  String? balance;
  String? slug;
  String? partnerName;
  String? description;
  String? partnerIndicator;
  List<String>? gallery;
  String? partnerRating;
  String? noOfRatings;
  String? accountNumber;
  String? accountName;
  String? bankCode;
  String? bankName;
  String? cookingTime;
  String? status;
  String? commission;
  String? partnerProfile;
  String? nationalIdentityCard;
  String? addressProof;
  String? taxNumber;
  String? dateAdded;

  RestaurantDetails({
    this.partnerId,
    this.isFavorite,
    this.isRestroOpen,
    this.partnerCookTime,
    this.distance,
    this.ownerName,
    this.email,
    this.tags,
    this.mobile,
    this.partnerAddress,
    this.cityId,
    this.cityName,
    this.fcmId,
    this.latitude,
    this.longitude,
    this.balance,
    this.slug,
    this.partnerName,
    this.description,
    this.partnerIndicator,
    this.gallery,
    this.partnerRating,
    this.noOfRatings,
    this.accountNumber,
    this.accountName,
    this.bankCode,
    this.bankName,
    this.cookingTime,
    this.status,
    this.commission,
    this.partnerProfile,
    this.nationalIdentityCard,
    this.addressProof,
    this.taxNumber,
    this.dateAdded,
  });

  RestaurantDetails.fromJson(Map<String, dynamic> json) {
    partnerId = json['partner_id'];
    isFavorite = json['is_favorite'];
    isRestroOpen = json['is_restro_open'];
    partnerCookTime = json['partner_cook_time'];
    distance = json['distance'];
    ownerName = json['owner_name'];
    email = json['email'];
    tags = json['tags'] != null ? json['tags'].cast<String>() : [];
    mobile = json['mobile'];
    partnerAddress = json['partner_address'];
    cityId = json['city_id'];
    cityName = json['city_name'];
    fcmId = json['fcm_id'];
    latitude = json['latitude'];
    longitude = json['longitude'];
    balance = json['balance'];
    slug = json['slug'];
    partnerName = json['partner_name'];
    description = json['description'];
    partnerIndicator = json['partner_indicator'];
    gallery = json['gallery'] != null ? json['gallery'].cast<String>() : [];
    partnerRating = json['partner_rating'];
    noOfRatings = json['no_of_ratings'];
    accountNumber = json['account_number'];
    accountName = json['account_name'];
    bankCode = json['bank_code'];
    bankName = json['bank_name'];
    cookingTime = json['cooking_time'];
    status = json['status'];
    commission = json['commission'];
    partnerProfile = json['partner_profile'];
    nationalIdentityCard = json['national_identity_card'];
    addressProof = json['address_proof'];
    taxNumber = json['tax_number'];
    dateAdded = json['date_added'];
  }
}
