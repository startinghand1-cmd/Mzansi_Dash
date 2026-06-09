class OrderRatingModel {
  String? id;
  String? userId;
  String? orderId;
  String? rating;
  List<String>? images;
  String? comment;
  String? dateAdded;
  String? userName;
  String? userProfile;

  OrderRatingModel(
      {this.id,
      this.userId,
      this.orderId,
      this.rating,
      this.images,
      this.comment,
      this.dateAdded,
      this.userName,
      this.userProfile});

  OrderRatingModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    userId = json['user_id'];
    orderId = json['order_id'];
    rating = json['rating'];
    images = json['images'].cast<String>();
    comment = json['comment'];
    dateAdded = json['data_added'];  // Fixed: API returns 'data_added' not 'date_added'
    userName = json['user_name'];
    userProfile = json['user_profile'];
  }
}