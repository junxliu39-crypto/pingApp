import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:io';

class DnsRecord {
  final String name;
  final int type;
  final String typeName;
  final int ttl;
  final String data;

  DnsRecord({
    required this.name,
    required this.type,
    required this.typeName,
    required this.ttl,
    required this.data,
  });

  factory DnsRecord.fromJson(Map<String, dynamic> json) {
    final typeCode = json['type'] as int;
    return DnsRecord(
      name: json['name'] as String? ?? '',
      type: typeCode,
      typeName: _getTypeName(typeCode),
      ttl: json['TTL'] as int? ?? 0,
      data: json['data'] as String? ?? '',
    );
  }

  static String _getTypeName(int type) {
    switch (type) {
      case 1:
        return 'A';
      case 2:
        return 'NS';
      case 5:
        return 'CNAME';
      case 6:
        return 'SOA';
      case 15:
        return 'MX';
      case 16:
        return 'TXT';
      case 28:
        return 'AAAA';
      default:
        return 'TYPE-$type';
    }
  }
}

class DnsService {
  // Query DNS records using Cloudflare DoH
  Future<List<DnsRecord>> query(String domain, String type) async {
    final cleanDomain = domain.trim();
    if (cleanDomain.isEmpty) return [];

    try {
      final url = Uri.parse('https://cloudflare-dns.com/dns-query?name=$cleanDomain&type=$type');
      
      // Cloudflare DoH requires application/dns-json header
      final response = await http.get(
        url,
        headers: {'Accept': 'application/dns-json'},
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        if (data.containsKey('Answer')) {
          final List<dynamic> answers = data['Answer'];
          return answers.map((item) => DnsRecord.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {
      // Fallback: If offline or API fails, try local system resolution for A records
      if (type.toUpperCase() == 'A' || type.toUpperCase() == 'AAAA') {
        try {
          final lookups = await InternetAddress.lookup(cleanDomain);
          return lookups.map((addr) {
            return DnsRecord(
              name: cleanDomain,
              type: addr.type == InternetAddressType.IPv6 ? 28 : 1,
              typeName: addr.type == InternetAddressType.IPv6 ? 'AAAA' : 'A',
              ttl: 300, // Default TTL mock
              data: addr.address,
            );
          }).toList();
        } catch (_) {}
      }
    }
    return [];
  }
}
