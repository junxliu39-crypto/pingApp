import 'dart:convert';

class PingResponseItem {
  final int seq;
  final int? ttl;
  final double? timeMs;
  final String status;
  final String ip;

  PingResponseItem({
    required this.seq,
    this.ttl,
    this.timeMs,
    required this.status,
    required this.ip,
  });

  Map<String, dynamic> toJson() => {
        'seq': seq,
        'ttl': ttl,
        'timeMs': timeMs,
        'status': status,
        'ip': ip,
      };

  factory PingResponseItem.fromJson(Map<String, dynamic> json) =>
      PingResponseItem(
        seq: json['seq'] as int,
        ttl: json['ttl'] as int?,
        timeMs: (json['timeMs'] as num?)?.toDouble(),
        status: json['status'] as String,
        ip: json['ip'] as String? ?? '',
      );
}

class PingSession {
  final String id;
  final String host;
  final DateTime timestamp;
  final int packetsSent;
  final int packetsReceived;
  final double minDelay;
  final double maxDelay;
  final double avgDelay;
  final double packetLoss;
  final List<PingResponseItem> results;

  PingSession({
    required this.id,
    required this.host,
    required this.timestamp,
    required this.packetsSent,
    required this.packetsReceived,
    required this.minDelay,
    required this.maxDelay,
    required this.avgDelay,
    required this.packetLoss,
    required this.results,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'host': host,
        'timestamp': timestamp.toIso8601String(),
        'packetsSent': packetsSent,
        'packetsReceived': packetsReceived,
        'minDelay': minDelay,
        'maxDelay': maxDelay,
        'avgDelay': avgDelay,
        'packetLoss': packetLoss,
        'results': results.map((r) => r.toJson()).toList(),
      };

  factory PingSession.fromJson(Map<String, dynamic> json) => PingSession(
        id: json['id'] as String,
        host: json['host'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        packetsSent: json['packetsSent'] as int,
        packetsReceived: json['packetsReceived'] as int,
        minDelay: (json['minDelay'] as num).toDouble(),
        maxDelay: (json['maxDelay'] as num).toDouble(),
        avgDelay: (json['avgDelay'] as num).toDouble(),
        packetLoss: (json['packetLoss'] as num).toDouble(),
        results: (json['results'] as List<dynamic>)
            .map((r) => PingResponseItem.fromJson(r as Map<String, dynamic>))
            .toList(),
      );
}
