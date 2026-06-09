class AdditionalCharges {
  String? chargesId;
  String? chargesName;
  String? chargesAmount;
  String? isRefundable;

  AdditionalCharges({this.chargesId, this.chargesName, this.chargesAmount, this.isRefundable});

  bool get isChargeRefundable => isRefundable == "1";

  AdditionalCharges.fromJson(Map<String, dynamic> json) {
    chargesId = json['charges_id'];
    chargesName = json['charges_name'];
    chargesAmount = json['charges_amount'];
    isRefundable = json['is_refundable'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['charges_id'] = this.chargesId;
    data['charges_name'] = this.chargesName;
    data['charges_amount'] = this.chargesAmount;
    data['is_refundable'] = this.isRefundable;
    return data;
  }
}
