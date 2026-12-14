import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/ping_session.dart';
import '../services/ping_service.dart';
import '../services/history_service.dart';
import '../services/language_provider.dart';
import '../widgets/custom_card.dart';
import '../widgets/ping_chart.dart';
import '../widgets/stats_grid.dart';

class PingScreen extends StatefulWidget {
  const PingScreen({Key? key}) : super(key: key);

  @override
  State<PingScreen> createState() => _PingScreenState();
}

class _PingScreenState extends State<PingScreen> {
  final TextEditingController _hostController = TextEditingController(text: '1.1.1.1');
  final ScrollController _logScrollController = ScrollController();
  final PingService _pingService = PingService();
  final HistoryService _historyService = HistoryService();

  // Settings
  int _packetCount = 10;
  int _packetSize = 32;
  int _intervalMs = 1000;
  int _timeoutMs = 2000;
  int? _tcpPort; // null means ICMP

  bool _isPinging = false;
  StreamSubscription<PingResponseItem>? _pingSubscription;
  final List<PingResponseItem> _results = [];
  final List<double?> _latencies = [];

  // Statistics
  int _sent = 0;
  int _received = 0;
  double _minDelay = double.infinity;
  double _maxDelay = 0.0;
  double _avgDelay = 0.0;
  double _packetLoss = 0.0;

  @override
  void dispose() {
    _pingSubscription?.cancel();
    _hostController.dispose();
    _logScrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_logScrollController.hasClients) {
        _logScrollController.animateTo(
          _logScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _startPing() {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final host = _hostController.text.trim();
    if (host.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(langProvider.t('ping_empty_host'))),
      );
      return;
    }

    // Android Compatibility Auto-Fallback: SELinux blocks standard ICMP ping
    if (Platform.isAndroid && _tcpPort == null) {
      setState(() {
        _tcpPort = 80; // Fallback to HTTP port 80
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(langProvider.isChinese
              ? '安卓系统限制原生 ICMP，已自动切换为兼容的 TCP 探测 (端口 80)。'
              : 'Android restricts native ICMP. Switched to TCP Ping (Port 80).'),
          backgroundColor: Colors.indigo[600],
          duration: const Duration(seconds: 4),
        ),
      );
    }

    setState(() {
      _isPinging = true;
      _results.clear();
      _latencies.clear();
      _sent = 0;
      _received = 0;
      _minDelay = double.infinity;
      _maxDelay = 0.0;
      _avgDelay = 0.0;
      _packetLoss = 0.0;
    });

    final stream = _pingService.startPing(
      host,
      count: _packetCount,
      size: _packetSize,
      intervalMs: _intervalMs,
      timeoutMs: _timeoutMs,
      port: _tcpPort,
    );

    _pingSubscription = stream.listen(
      (item) {
        setState(() {
          _results.add(item);
          _latencies.add(item.timeMs);
          _sent++;

          if (item.timeMs != null) {
            _received++;
            final double rtt = item.timeMs!;
            if (rtt < _minDelay) _minDelay = rtt;
            if (rtt > _maxDelay) _maxDelay = rtt;
            
            _avgDelay = ((_avgDelay * (_received - 1)) + rtt) / _received;
          }

          _packetLoss = ((_sent - _received) / _sent) * 100.0;
        });
        _scrollToBottom();
      },
      onError: (err) {
        setState(() {
          _isPinging = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $err'), backgroundColor: Colors.red),
        );
      },
      onDone: () {
        _stopPing(save: true);
      },
    );
  }

  void _stopPing({bool save = false}) {
    _pingSubscription?.cancel();
    _pingSubscription = null;

    setState(() {
      _isPinging = false;
    });

    if (save && _results.isNotEmpty) {
      final session = PingSession(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        host: _hostController.text.trim(),
        timestamp: DateTime.now(),
        packetsSent: _sent,
        packetsReceived: _received,
        minDelay: _minDelay == double.infinity ? 0.0 : _minDelay,
        maxDelay: _maxDelay,
        avgDelay: _avgDelay,
        packetLoss: _packetLoss,
        results: List<PingResponseItem>.from(_results),
      );
      _historyService.saveSession(session);
    }
  }

  void _showSettingsDialog() {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final TextEditingController countCtrl = TextEditingController(text: _packetCount.toString());
    final TextEditingController sizeCtrl = TextEditingController(text: _packetSize.toString());
    final TextEditingController textIntervalCtrl = TextEditingController(text: _intervalMs.toString());
    final TextEditingController timeoutCtrl = TextEditingController(text: _timeoutMs.toString());
    final TextEditingController portCtrl = TextEditingController(text: _tcpPort?.toString() ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey[600],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  langProvider.t('ping_settings'),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: countCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: langProvider.t('ping_count'),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: sizeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: langProvider.t('ping_size'),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: textIntervalCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: langProvider.t('ping_interval'),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: timeoutCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: langProvider.t('ping_timeout'),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: portCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: langProvider.t('ping_tcp_port'),
                    helperText: langProvider.t('ping_helper_text'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      setState(() {
                        _packetCount = int.tryParse(countCtrl.text) ?? 10;
                        _packetSize = int.tryParse(sizeCtrl.text) ?? 32;
                        _intervalMs = int.tryParse(textIntervalCtrl.text) ?? 1000;
                        _timeoutMs = int.tryParse(timeoutCtrl.text) ?? 2000;
                        final portText = portCtrl.text.trim();
                        _tcpPort = portText.isEmpty ? null : int.tryParse(portText);
                      });
                      Navigator.pop(context);
                    },
                    child: Text(langProvider.t('ping_apply')),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langProvider = Provider.of<LanguageProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(langProvider.t('tab_ping'), style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.translate),
            onPressed: () => langProvider.toggleLanguage(),
            tooltip: langProvider.isChinese ? 'Switch to English' : '切换至中文',
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _isPinging ? null : _showSettingsDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          child: Column(
            children: [
              const SizedBox(height: 10),
              // Host input and Start button
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _hostController,
                      enabled: !_isPinging,
                      decoration: InputDecoration(
                        hintText: langProvider.t('ping_hint'),
                        prefixIcon: const Icon(Icons.language),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _isPinging ? _stopPing : _startPing,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      decoration: BoxDecoration(
                        color: _isPinging ? Colors.red : Theme.of(context).primaryColor,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: (_isPinging ? Colors.red : Theme.of(context).primaryColor).withOpacity(0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _isPinging ? Icons.stop : Icons.play_arrow,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _isPinging ? langProvider.t('ping_stop') : langProvider.t('ping_start'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Quick Host Badges
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    '1.1.1.1',
                    '8.8.8.8',
                    'google.com',
                    'baidu.com',
                    '192.168.1.1'
                  ].map((host) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ActionChip(
                        label: Text(host),
                        onPressed: _isPinging
                            ? null
                            : () {
                                _hostController.text = host;
                              },
                        backgroundColor: isDark ? Colors.grey[850] : Colors.grey[200],
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              // Live Chart Card
              CustomCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          langProvider.t('ping_waveform'),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        if (_tcpPort != null)
                          Text(
                            '${langProvider.t('ping_tcp_mode')}$_tcpPort',
                            style: TextStyle(color: Colors.blue[400], fontSize: 12, fontWeight: FontWeight.bold),
                          )
                        else
                          Text(
                            langProvider.t('ping_icmp_mode'),
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                      ],
                    ),
                    PingChart(latencies: _latencies, height: 130),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // Stats Grid
              StatsGrid(
                minDelay: _minDelay,
                maxDelay: _maxDelay,
                avgDelay: _avgDelay,
                packetLoss: _packetLoss,
                sent: _sent,
                received: _received,
              ),
              const SizedBox(height: 10),
              // Terminal Log Card
              CustomCard(
                height: 220,
                padding: const EdgeInsets.all(10),
                color: Colors.black.withOpacity(0.9),
                borderColor: Colors.grey[800],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.terminal, color: Colors.green, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              langProvider.t('ping_logs'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontFamily: 'Courier',
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Count: ${_results.length}',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontFamily: 'Courier',
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.grey, thickness: 0.2),
                    Expanded(
                      child: ListView.builder(
                        controller: _logScrollController,
                        physics: const ClampingScrollPhysics(),
                        itemCount: _results.isEmpty ? 1 : _results.length,
                        itemBuilder: (context, index) {
                          if (_results.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20.0),
                              child: Text(
                                langProvider.t('ping_idle'),
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontFamily: 'Courier',
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            );
                          }

                          final item = _results[index];
                          final isTimeout = item.timeMs == null;
                          final isSuccess = item.status == 'Success' || item.status.contains('Active');

                          Color color = Colors.green;
                          if (isTimeout) {
                            color = Colors.red;
                          } else if (!isSuccess) {
                            color = Colors.amber;
                          }

                          final logText = isTimeout
                              ? (item.status == 'Timeout'
                                  ? 'Request timeout (seq=${item.seq})'
                                  : '${item.status} (seq=${item.seq})')
                              : 'Reply from ${item.ip.isNotEmpty ? item.ip : _hostController.text}: seq=${item.seq} time=${item.timeMs!.toStringAsFixed(1)}ms ttl=${item.ttl ?? "--"} status=${item.status}';

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2.0),
                            child: Text(
                              logText,
                              style: TextStyle(
                                color: color,
                                fontFamily: 'Courier',
                                fontSize: 12,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}
