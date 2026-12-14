class IPInfo {
  final String ip;
  final String country;
  final String countryCode;
  final String regionName;
  final String city;
  final String zip;
  final double lat;
  final double lon;
  final String timezone;
  final String isp;
  final String org;
  final String query;

  IPInfo({
    required this.ip,
    required this.country,
    required this.countryCode,
    required this.regionName,
    required this.city,
    required this.zip,
    required this.lat,
    required this.lon,
    required this.timezone,
    required this.isp,
    required this.org,
    required this.query,
  });

  factory IPInfo.fromJson(Map<String, dynamic> json) {
    return IPInfo(
      ip: json['query'] ?? json['ip'] ?? '',
      country: json['country'] ?? '',
      countryCode: json['countryCode'] ?? '',
      regionName: json['regionName'] ?? '',
      city: json['city'] ?? '',
      zip: json['zip'] ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
      lon: (json['lon'] as num?)?.toDouble() ?? 0.0,
      timezone: json['timezone'] ?? '',
      isp: json['isp'] ?? '',
      org: json['org'] ?? '',
      query: json['query'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'ip': ip,
        'country': country,
        'countryCode': countryCode,
        'regionName': regionName,
        'city': city,
        'zip': zip,
        'lat': lat,
        'lon': lon,
        'timezone': timezone,
        'isp': isp,
        'org': org,
        'query': query,
      };
}
