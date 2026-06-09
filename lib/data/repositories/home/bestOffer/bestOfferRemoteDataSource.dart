import 'package:project/data/model/bestOfferModel.dart';
import 'package:project/utils/api.dart';
import 'package:project/utils/apiBodyParameterLabels.dart';


class BestOfferRemoteDataSource {
  Future<List<BestOfferModel>> getBestOffer(String cityId) async {
    try {
      final body = {cityIdKey: cityId};
      final result = await Api.post(body: body, url: Api.getOfferImagesUrl, token: true, errorCode: false);
      return (result['data'] as List).map((e) => BestOfferModel.fromJson(Map.from(e))).toList();
    } catch (e) {
      throw ApiMessageException(errorMessage: e.toString());
    }
  }
}
