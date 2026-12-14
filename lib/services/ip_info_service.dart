import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/ip_info.dart';

class IPInfoService {
  // Fetch details for public IP or a target IP/domain
  Future<IPInfo> fetchIPInfo([String target = '']) async {
    try {
      final endpoint = target.trim().isEmpty ? 'http://ip-api.com/json/' : 'http://ip-api.com/json/${target.trim()}';
      final response = await http.get(Uri.parse(endpoint)).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        if (data['status'] == 'success') {
          return IPInfo.fromJson(data);
        } else {
          throw Exception(data['message'] ?? 'Failed to load IP info');
        }
      } else {
        throw Exception('Server responded with code: ${response.statusCode}');
      }
    } catch (e) {
      // Return a dummy object if there is an error
      return IPInfo(
        ip: target.isNotEmpty ? target : 'Unknown IP',
        country: 'Offline/Error',
        countryCode: '--',
        regionName: 'Unknown Region',
        city: 'Unknown City',
        zip: '',
        lat: 0.0,
        lon: 0.0,
        timezone: 'UTC',
        isp: 'Error loading provider: $e',
        org: '',
        query: target,
      );
    }
  }
}
