import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:location_geocoder/geocoder.dart';
import 'package:project/utils/constants.dart';

/// Geocoding and reverse geocoding through requests to Google APIs.
class GetLocationByLatLong {
  static const _host = "${databaseUrl}get_location_details_by_lat_long";

  final String apiKey;
  final String? language;

  final HttpClient _httpClient;

  GetLocationByLatLong(this.apiKey, {this.language})
    : _httpClient = HttpClient();

  Future<List<Address>> findAddressesFromCoordinates(
    Coordinates coordinates,
  ) async {
    try {
      final body = {
        // "key": apiKey,
        "latitude": "${coordinates.latitude}",
        "longitude": "${coordinates.longitude}",

        // if (language != null) "language": language,
      };
      return _send(body);
    } catch (e) {
      print('errorolaksmdl k4t $e');
      rethrow;
    }
  }

  Future<List<Address>> _send(Map<String, dynamic> body) async {
    final uri = Uri.parse(_host);
    final request = await _httpClient.postUrl(uri);

    // Set the correct content type
    request.headers.contentType = ContentType(
      "application",
      "x-www-form-urlencoded",
      charset: "utf-8",
    );

    // Convert Map body -> form data string
    final formData = Uri(queryParameters: body).query;

    // Write the form data into the request
    request.write(formData);

    final response = await request.close();
    final responseBody = await utf8.decoder.bind(response).join();

    var data = jsonDecode(responseBody);
    log('>> > $data and ${data.runtimeType}');

    // Check if data is valid and contains the expected structure
    if (data == null || data['data'] == null) {
      log('Invalid response: data or data["data"] is null');
      return [];
    }

    // Check if the API returned an error (e.g. unauthorized key)
    if (data['error'] == true) {
      log('API error: ${data['message']}');
      return [];
    }

    // Check if data['data'] is a Map (single result) or something else
    var responseData = data['data'];
    List results;

    if (responseData is Map) {
      // Single result wrapped in a Map
      results = [responseData];
    } else if (responseData is List) {
      // Multiple results
      results = responseData;
    } else {
      // Unexpected type
      log('Unexpected data type: ${responseData.runtimeType}');
      return [];
    }

    print('Lakjsndlakmnsdlkamsdlkamsdkamlkdsm');
    return results
        .where((item) => item is Map) // Filter out non-Map items
        .map(_convertAddress)
        .map<Address>((map) => Address.fromMap(map))
        .toList();
  }

  Map? _convertCoordinates(dynamic geometry) {
    if (geometry == null) return null;

    var location = geometry['location'];
    if (location == null) return null;

    return {'latitude': location['lat'], 'longitude': location['lng']};
  }

  Map _convertAddress(dynamic data) {
    var result = {};

    // Safely handle potential null or invalid data
    if (data is! Map) {
      log('_convertAddress received non-Map data: ${data.runtimeType}');
      return result;
    }

    result['coordinates'] = _convertCoordinates(data['geometry']);
    result['addressLine'] = data['formatted_address'];

    var addressComponents = data['address_components'];

    // Check if address_components exists and is a list
    if (addressComponents == null || addressComponents is! List) {
      log('address_components is null or not a List');
      return result;
    }

    for (var item in addressComponents) {
      if (item is! Map) continue; // Skip non-Map items

      var types = item['types'];
      if (types == null || types is! List) continue; // Skip if types is invalid

      if (types.contains('route')) {
        result['thoroughfare'] = item['long_name'];
      } else if (types.contains('street_number')) {
        result['subThoroughfare'] = item['long_name'];
      } else if (types.contains('country')) {
        result['countryName'] = item['long_name'];
        result['countryCode'] = item['short_name'];
      } else if (types.contains('locality')) {
        result['locality'] = item['long_name'];
      } else if (types.contains('postal_code')) {
        result['postalCode'] = item['long_name'];
      } else if (types.contains('administrative_area_level_1')) {
        result['adminArea'] = item['long_name'];
      } else if (types.contains('administrative_area_level_2')) {
        result['subAdminArea'] = item['long_name'];
      } else if (types.contains('sublocality') ||
          types.contains('sublocality_level_1')) {
        result['subLocality'] = item['long_name'];
      } else if (types.contains('premise')) {
        result['featureName'] = item['long_name'];
      }

      result['featureName'] = result['featureName'] ?? result['addressLine'];
    }

    return result;
  }
}
