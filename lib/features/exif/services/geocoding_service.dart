import 'dart:convert';
import 'package:http/http.dart' as http;

class GeocodingService {
  static final GeocodingService _instance = GeocodingService._internal();
  factory GeocodingService() => _instance;
  GeocodingService._internal();

  Future<String?> reverseGeocode(double latitude, double longitude) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=$latitude&lon=$longitude&zoom=14&addressdetails=1',
      );

      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'PhotoWatermarker/1.0',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final address = data['address'] as Map<String, dynamic>?;
        final displayName = data['display_name'] as String?;

        if (address != null) {
          return _formatAddress(address);
        } else if (displayName != null) {
          return _shortenDisplayName(displayName);
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  String _formatAddress(Map<String, dynamic> address) {
    final parts = <String>[];

    final city = address['city'] ?? address['town'] ?? address['village'] ?? address['municipality'];
    final county = address['county'];
    final state = address['state'] ?? address['province'];
    final country = address['country'];

    if (city != null) parts.add(city.toString());
    if (county != null && county != city) parts.add(county.toString());
    if (state != null) parts.add(state.toString());
    if (country != null) parts.add(country.toString());

    if (parts.isEmpty) {
      final suburb = address['suburb'] ?? address['neighbourhood'];
      if (suburb != null) parts.add(suburb.toString());
    }

    return parts.isNotEmpty ? parts.join(', ') : '未知地点';
  }

  String _shortenDisplayName(String displayName) {
    final parts = displayName.split(', ');
    if (parts.length <= 3) return displayName;
    return parts.take(3).join(', ');
  }
}
