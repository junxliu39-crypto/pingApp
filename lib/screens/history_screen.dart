import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/ping_session.dart';
import '../services/history_service.dart';
import '../services/language_provider.dart';
import '../widgets/custom_card.dart';
import '../widgets/ping_chart.dart';
import '../widgets/stats_grid.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({Key? key}) : super(key: key);

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final HistoryService _historyService = HistoryService();
  List<PingSession> _historyList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final list = await _historyService.loadHistory();
    if (mounted) {
      setState(() {
        _historyList = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteSession(String id) async {
    await _historyService.deleteSession(id);
    _loadHistory();
  }

  Future<void> _clearHistory(LanguageProvider langProvider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(langProvider.t('hist_clear_confirm')),
          content: Text(langProvider.t('hist_clear_desc')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(langProvider.t('hist_cancel_btn')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text(langProvider.t('hist_clear_btn')),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await _historyService.clearHistory();
      _loadHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(langProvider.t('hist_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.translate),
            onPressed: () => langProvider.toggleLanguage(),
            tooltip: langProvider.isChinese ? 'Switch to English' : '切换至中文',
          ),
          if (_historyList.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: () => _clearHistory(langProvider),
              tooltip: langProvider.t('hist_clear_btn'),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Text(
              '${langProvider.t('hist_title')} (${_historyList.length})',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _historyList.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.history, size: 48, color: Colors.grey[500]),
                              const SizedBox(height: 8),
                              Text(
                                langProvider.t('hist_empty'),
                                style: TextStyle(color: Colors.grey[500], fontSize: 13),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: _historyList.length,
                          itemBuilder: (context, index) {
                            final session = _historyList[index];
                            final formattedDate = DateFormat('yyyy-MM-dd HH:mm:ss').format(session.timestamp);

                            return Dismissible(
                              key: Key(session.id),
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color: Colors.red[600],
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(Icons.delete, color: Colors.white),
                              ),
                              direction: DismissDirection.endToStart,
                              onDismissed: (direction) {
                                _deleteSession(session.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(langProvider.t('hist_deleted', args: {'host': session.host})),
                                    action: SnackBarAction(
                                      label: langProvider.t('hist_undo'),
                                      onPressed: () async {
                                        await _historyService.saveSession(session);
                                        _loadHistory();
                                      },
                                    ),
                                  ),
                                );
                              },
                              child: CustomCard(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                child: InkWell(
                                  onTap: () => _viewSessionDetails(session, langProvider),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: session.packetLoss > 0
                                            ? Colors.red.withOpacity(0.15)
                                            : Colors.green.withOpacity(0.15),
                                        foregroundColor: session.packetLoss > 0 ? Colors.red : Colors.green,
                                        radius: 20,
                                        child: Icon(
                                          session.packetLoss > 0 ? Icons.error_outline : Icons.check_circle_outline,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              session.host,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              formattedDate,
                                              style: TextStyle(
                                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                                                fontSize: 11,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${langProvider.t('stat_sent_recv', args: {
                                                'sent': session.packetsSent.toString(),
                                                'recv': session.packetsReceived.toString(),
                                              })} • Loss: ${session.packetLoss.toStringAsFixed(1)}%',
                                              style: TextStyle(
                                                color: isDark ? Colors.grey[500] : Colors.grey[600],
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            'Avg RTT',
                                            style: TextStyle(color: Colors.grey[400], fontSize: 10),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${session.avgDelay.toStringAsFixed(1)} ms',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _viewSessionDetails(PingSession session, LanguageProvider langProvider) {
    final latencies = session.results.map((r) => r.timeMs).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(color: Colors.grey[600], borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.host,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('yyyy-MM-dd HH:mm:ss').format(session.timestamp),
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      _deleteSession(session.id);
                      Navigator.pop(context);
                    },
                  )
                ],
              ),
              const Divider(height: 20),
              // Latency Chart
              CustomCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(langProvider.t('hist_chart_title'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 4),
                    PingChart(latencies: latencies, height: 130),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // Stats
              StatsGrid(
                minDelay: session.minDelay,
                maxDelay: session.maxDelay,
                avgDelay: session.avgDelay,
                packetLoss: session.packetLoss,
                sent: session.packetsSent,
                received: session.packetsReceived,
              ),
              const SizedBox(height: 12),
              // Raw Logs list
              Text(
                langProvider.t('hist_logs_title'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: CustomCard(
                  padding: const EdgeInsets.all(10),
                  color: Colors.black.withOpacity(0.95),
                  borderColor: Colors.grey[800],
                  child: ListView.builder(
                    itemCount: session.results.length,
                    itemBuilder: (context, idx) {
                      final item = session.results[idx];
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
                          : 'Reply from ${item.ip.isNotEmpty ? item.ip : session.host}: seq=${item.seq} time=${item.timeMs!.toStringAsFixed(1)}ms ttl=${item.ttl ?? "--"} status=${item.status}';

                      return Text(
                        logText,
                        style: TextStyle(
                          color: color,
                          fontFamily: 'Courier',
                          fontSize: 11,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
