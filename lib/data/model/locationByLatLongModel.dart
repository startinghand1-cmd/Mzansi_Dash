// class LocationByLatLongModel {
//   final String? formattedAddress;
//   final double? latitude;
//   final double? longitude;
//   final String? postalCode;
//   final String? locality;
//   final String? country;
//   final String? adminArea;
//   final String? subAdminArea;
//   final String? subLocality;
//   final String? featureName;

//   LocationByLatLongModel({
//     this.formattedAddress,
//     this.latitude,
//     this.longitude,
//     this.postalCode,
//     this.locality,
//     this.country,
//     this.adminArea,
//     this.subAdminArea,
//     this.subLocality,
//     this.featureName,
//   });

//   factory LocationByLatLongModel.fromJson(Map<String, dynamic> json) {
//     final geometry = json['geometry']?['location'] ?? {};
//     final addressComponents = json['address_components'] ?? [];

//     String? postalCode;
//     String? locality;
//     String? country;
//     String? adminArea;
//     String? subAdminArea;
//     String? subLocality;
//     String? featureName;

//     for (var item in addressComponents) {
//       List types = item['types'];
//       if (types.contains('postal_code')) {
//         postalCode = item['long_name'];
//       } else if (types.contains('locality')) {
//         locality = item['long_name'];
//       } else if (types.contains('country')) {
//         country = item['long_name'];
//       } else if (types.contains('administrative_area_level_1')) {
//         adminArea = item['long_name'];
//       } else if (types.contains('administrative_area_level_2')) {
//         subAdminArea = item['long_name'];
//       } else if (types.contains('sublocality') ||
//           types.contains('sublocality_level_1')) {
//         subLocality = item['long_name'];
//       } else if (types.contains('premise')) {
//         featureName = item['long_name'];
//       }
//     }

//     return LocationByLatLongModel(
//       formattedAddress: json['formatted_address'],
//       latitude: (geometry['lat'] as num?)?.toDouble(),
//       longitude: (geometry['lng'] as num?)?.toDouble(),
//       postalCode: postalCode,
//       locality: locality,
//       country: country,
//       adminArea: adminArea,
//       subAdminArea: subAdminArea,
//       subLocality: subLocality,
//       featureName: featureName ?? json['formatted_address'],
//     );
//   }
// }
class LocationByLatLongModel {
  final String streetNumber;
  final String cityName;
  final String stateName;
  final String countryName;
  final String pinCode;
  final String landmark; // sublocality
  final String area; // route
  final String formattedAddress;
  final double latitude;
  final double longitude;
  final String placeId;

  LocationByLatLongModel({
    required this.streetNumber,
    required this.cityName,
    required this.stateName,
    required this.countryName,
    required this.pinCode,
    required this.landmark,
    required this.area,
    required this.formattedAddress,
    required this.latitude,
    required this.longitude,
    required this.placeId,
  });

  factory LocationByLatLongModel.fromJson(Map<String, dynamic> json) {
    String streetNumber = "";
    String cityName = "";
    String stateName = "";
    String countryName = "";
    String pinCode = "";
    String landmark = "";
    String area = "";

    final addressComponents = json["address_components"] as List<dynamic>?;
    if (addressComponents != null) {
      for (var component in addressComponents) {
        final types = component["types"] as List<dynamic>?;
        if (types != null) {
          if (types.contains("street_number")) {
            streetNumber = component["long_name"]?.toString() ?? "";
          }
          if (types.contains("locality")) {
            cityName = component["long_name"]?.toString() ?? "";
          }
          if (types.contains("administrative_area_level_1")) {
            stateName = component["long_name"]?.toString() ?? "";
          }
          if (types.contains("country")) {
            countryName = component["long_name"]?.toString() ?? "";
          }
          if (types.contains("postal_code")) {
            pinCode = component["long_name"]?.toString() ?? "";
          }
          if (types.contains("sublocality")) {
            landmark = component["long_name"]?.toString() ?? "";
          }
          if (types.contains("route")) {
            area = component["long_name"]?.toString() ?? "";
          }
        }
      }
    }

    final geometry = json["geometry"] as Map<String, dynamic>?;
    final location = geometry?["location"] as Map<String, dynamic>?;

    double latitude = 0.0;
    double longitude = 0.0;

    if (location != null) {
      latitude = (location["lat"] as num?)?.toDouble() ?? 0.0;
      longitude = (location["lng"] as num?)?.toDouble() ?? 0.0;
    }

    return LocationByLatLongModel(
      streetNumber: streetNumber,
      cityName: cityName,
      stateName: stateName,
      countryName: countryName,
      pinCode: pinCode,
      landmark: landmark,
      area: area,
      formattedAddress: json["formatted_address"] ?? "",
      latitude: latitude,
      longitude: longitude,
      placeId: json["place_id"] ?? "",
    );
  }
}
