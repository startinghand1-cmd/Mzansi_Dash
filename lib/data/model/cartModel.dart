import 'package:project/data/model/additionalCharges.dart';
import 'package:project/data/model/sectionsModel.dart';

class CartModel {
  bool? error;
  String? message;
  String? totalQuantity;
  String? subTotal;
  String? taxPercentage;
  String? taxAmount;
  double? overallAmount;
  double? finalTotal;
  int? totalArr;
  List<String>? variantId;
  List<Data>? data;
  List<AdditionalCharges>? additionalCharges;

  CartModel({
    this.error,
    this.message,
    this.totalQuantity,
    this.subTotal,
    this.taxPercentage,
    this.taxAmount,
    this.overallAmount,
    this.finalTotal,
    this.totalArr,
    this.variantId,
    this.data,
    this.additionalCharges,
  });

  CartModel updateCart(List<Data> data, String? totalQuantity, String? subTotal, String? taxPercentage, String? taxAmount, double? overallAmount,
      double? finalTotal,
      List<String>? variantId,
    List<AdditionalCharges>? additionalCharges) {
    return CartModel(
      data: data,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      subTotal: subTotal ?? subTotal,
      taxPercentage: taxPercentage ?? this.taxPercentage,
      taxAmount: taxAmount ?? taxAmount,
      overallAmount: overallAmount ?? this.overallAmount,
      finalTotal: finalTotal ?? this.finalTotal,
      variantId: variantId ?? this.variantId,
      additionalCharges: this.additionalCharges,
    );
  }

  CartModel.fromJson(Map<String, dynamic> json) {
    error = json['error'];
    message = json['message'];
    totalQuantity = json['total_quantity'];
    subTotal = json['sub_total'];
    taxPercentage = json['tax_percentage'];
    taxAmount = json['tax_amount'];
    overallAmount = json['overall_amount'] == null ? 0 : double.parse(json['overall_amount'].toString());
    finalTotal = json['final_total'] == null ? 0 : double.parse(json['final_total'].toString());
    totalArr = json['total_arr'];
    variantId = json['variant_id'] == null ? List<String>.from([]) : (json['variant_id'] as List).map((e) => e.toString()).toList();
    data = [];
    if (json['data'] != null) {
      json['data'].forEach((v) {
        data!.add(Data.fromJson(v));
      });
    }
    additionalCharges = [];
    if (json['additional_charges'] != null && json['additional_charges'].toString().isNotEmpty) {
      json['additional_charges'].forEach((v) {
        additionalCharges!.add(AdditionalCharges.fromJson(v));
      });
    }else{
      additionalCharges = [];
    }
  }
}

class Data {
  String? id;
  String? userId;
  String? productVariantId;
  String? qty;
  String? isSavedForLater;
  String? dateCreated;
  String? isPricesInclusiveTax;
  String? name;
  String? image;
  String? shortDescription;
  String? minimumOrderQuantity;
  String? quantityStepSize;
  String? totalAllowedQuantity;
  String? price;
  String? specialPrice;
  String? taxPercentage;
  List<ProductVariants>? productVariants;
  List<ProductDetails>? productDetails;

  Data(
      {this.id,
      this.userId,
      this.productVariantId,
      this.qty,
      this.isSavedForLater,
      this.dateCreated,
      this.isPricesInclusiveTax,
      this.name,
      this.image,
      this.shortDescription,
      this.minimumOrderQuantity,
      this.quantityStepSize,
      this.totalAllowedQuantity,
      this.price,
      this.specialPrice,
      this.taxPercentage,
      this.productVariants,
      this.productDetails});

  Data.fromJson(Map<String, dynamic> json) {
    id = json['id'] ?? "";
    userId = json['user_id'] ?? "";
    productVariantId = json['product_variant_id'] ?? "";
    qty = json['qty'] ?? "";
    isSavedForLater = json['is_saved_for_later'] ?? "";
    dateCreated = json['date_created'] ?? "";
    isPricesInclusiveTax = json['is_prices_inclusive_tax'] ?? "";
    name = json['name'] ?? "";
    image = json['image'] ?? "";
    shortDescription = json['short_description'] ?? "";
    minimumOrderQuantity = json['minimum_order_quantity'] ?? "";
    quantityStepSize = json['quantity_step_size'] ?? "";
    totalAllowedQuantity = json['total_allowed_quantity'] ?? "";
    price = json['price'].toString();
    specialPrice = json['special_price'].toString();
    taxPercentage = json['tax_percentage'] ?? "";
    if (json['product_variants'] != null) {
      productVariants = <ProductVariants>[];
      json['product_variants'].forEach((v) {
        productVariants!.add(ProductVariants.fromJson(v));
      });
    }
    if (json['product_details'] != null) {
      productDetails = <ProductDetails>[];
      json['product_details'].forEach((v) {
        productDetails!.add(ProductDetails.fromJson(v));
      });
    }
  }
}

class ProductVariants {
  String? id;
  String? productId;
  String? attributeValueIds;
  String? attributeSet;
  String? price;
  String? specialPrice;
  String? sku;
  String? stock;
  String? images;
  String? availability;
  String? status;
  String? dateAdded;
  String? varaintIds;
  String? attrName;
  String? variantValues;

  ProductVariants(
      {this.id,
      this.productId,
      this.attributeValueIds,
      this.attributeSet,
      this.price,
      this.specialPrice,
      this.sku,
      this.stock,
      this.images,
      this.availability,
      this.status,
      this.dateAdded,
      this.varaintIds,
      this.attrName,
      this.variantValues});

  ProductVariants.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    productId = json['product_id'];
    attributeValueIds = json['attribute_value_ids'];
    attributeSet = json['attribute_set'];
    price = json['price'];
    specialPrice = json['special_price'];
    sku = json['sku'];
    stock = json['stock'];
    images = json['images'];
    availability = json['availability'].toString();
    status = json['status'];
    dateAdded = json['date_added'];
    varaintIds = json['varaint_ids'];
    attrName = json['attr_name'];
    variantValues = json['variant_values'];
  }
}

class Variants {
  String? id;
  String? productId;
  String? attributeValueIds;
  String? attributeSet;
  String? price;
  String? specialPrice;
  String? sku;
  String? stock;
  String? availability;
  String? status;
  String? dateAdded;
  String? variantIds;
  String? attrName;
  String? variantValues;
  String? swatcheType;
  String? swatcheValue;
  String? cartCount;
  int? isPurchased;

  Variants(
      {this.id,
      this.productId,
      this.attributeValueIds,
      this.attributeSet,
      this.price,
      this.specialPrice,
      this.sku,
      this.stock,
      this.availability,
      this.status,
      this.dateAdded,
      this.variantIds,
      this.attrName,
      this.variantValues,
      this.swatcheType,
      this.swatcheValue,
      this.cartCount,
      this.isPurchased});

  Variants.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    productId = json['product_id'];
    attributeValueIds = json['attribute_value_ids'];
    attributeSet = json['attribute_set'];
    price = json['price'];
    specialPrice = json['special_price'];
    sku = json['sku'];
    stock = json['stock'];
    availability = json['availability'].toString();
    status = json['status'];
    dateAdded = json['date_added'];
    variantIds = json['variant_ids'];
    attrName = json['attr_name'];
    variantValues = json['variant_values'];
    swatcheType = json['swatche_type'];
    swatcheValue = json['swatche_value'];
    cartCount = json['cart_count'];
    isPurchased = json['is_purchased'];
  }
}
