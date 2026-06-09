import 'package:project/data/model/sliderModel.dart';
import 'package:project/utils/api.dart';
import 'package:project/utils/apiBodyParameterLabels.dart';


class SliderRemoteDataSource {
  Future<List<SliderModel>> getSlider(String cityId) async {
    try {
      final body = {cityIdKey: cityId};
      final result = await Api.post(body: body, url: Api.getSliderImagesUrl, token: true, errorCode: false);
      return (result['data'] as List).map((e) => SliderModel.fromJson(Map.from(e))).toList();
    } catch (e) {
      throw ApiMessageException(errorMessage: e.toString());
    }
  }
}
