import '../services/api_service.dart';

class BarberRepository {
  final ApiService _apiService;

  BarberRepository(this._apiService);

  Future<List> getBarbers() async {
    final response = await _apiService.get('/barbeiros');
    final List<dynamic> rawList = response is List ? response : [];
    return rawList
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }
}