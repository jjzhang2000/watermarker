import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

class GeocodingService {
  static final GeocodingService _instance = GeocodingService._internal();
  factory GeocodingService() => _instance;
  GeocodingService._internal();

  Future<String?> reverseGeocode(double latitude, double longitude) async {
    debugPrint('Geocoding: lat=$latitude, lon=$longitude');
    
    // Try OpenStreetMap first
    final osmResult = await _tryOpenStreetMap(latitude, longitude);
    if (osmResult != null) return osmResult;
    
    // Fallback: try BigDataCloud
    final bdcResult = await _tryBigDataCloud(latitude, longitude);
    if (bdcResult != null) return bdcResult;
    
    return null;
  }

  Future<String?> _tryOpenStreetMap(double latitude, double longitude) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=$latitude&lon=$longitude&zoom=14&addressdetails=1',
      );

      final httpClient = HttpClient();
      try {
        final request = await httpClient.getUrl(url);
        request.headers.set('User-Agent', 'PhotoWatermarker/1.0');
        request.headers.set('Accept', 'application/json');
        
        final response = await request.close().timeout(const Duration(seconds: 10));
        final body = await response.transform(utf8.decoder).join();

        debugPrint('OSM response: ${response.statusCode}');

        if (response.statusCode == 200) {
          final data = json.decode(body);
          final address = data['address'] as Map<String, dynamic>?;
          final displayName = data['display_name'] as String?;

          if (address != null) {
            return _formatAddress(address);
          } else if (displayName != null) {
            return _shortenDisplayName(displayName);
          }
        }
      } finally {
        httpClient.close();
      }
    } on HandshakeException catch (e) {
      debugPrint('OSM SSL error: $e');
    } on SocketException catch (e) {
      debugPrint('OSM network error: $e');
    } catch (e) {
      debugPrint('OSM error: $e');
    }
    return null;
  }

  Future<String?> _tryBigDataCloud(double latitude, double longitude) async {
    try {
      final url = Uri.parse(
        'https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=$latitude&longitude=$longitude&localityLanguage=zh',
      );

      final httpClient = HttpClient();
      try {
        final request = await httpClient.getUrl(url);
        request.headers.set('Accept', 'application/json');
        
        final response = await request.close().timeout(const Duration(seconds: 10));
        final body = await response.transform(utf8.decoder).join();

        debugPrint('BigDataCloud response: ${response.statusCode}');

        if (response.statusCode == 200) {
          final data = json.decode(body);
          final city = data['city'] as String?;
          final locality = data['locality'] as String?;
          final countryName = data['countryName'] as String?;
          final principalSubdivision = data['principalSubdivision'] as String?;

          final parts = <String>[];
          if (locality != null && locality.isNotEmpty) parts.add(locality);
          if (principalSubdivision != null && principalSubdivision.isNotEmpty &&
              !parts.contains(principalSubdivision)) {
            parts.add(principalSubdivision);
          }
          if (countryName != null && countryName.isNotEmpty) {
            if (countryName == '中华人民共和国' || countryName == '中華人民共和國') {
              parts.add('中国');
            } else {
              parts.add(countryName);
            }
          }

          if (parts.isNotEmpty) {
            return parts.join(', ');
          }
        }
      } finally {
        httpClient.close();
      }
    } on HandshakeException catch (e) {
      debugPrint('BigDataCloud SSL error: $e');
    } on SocketException catch (e) {
      debugPrint('BigDataCloud network error: $e');
    } catch (e) {
      debugPrint('BigDataCloud error: $e');
    }
    return null;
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
