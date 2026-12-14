import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/ip_info.dart';
import '../services/ip_info_service.dart';
import '../services/language_provider.dart';
import '../widgets/custom_card.dart';

class IPInfoScreen extends StatefulWidget {
  const IPInfoScreen({Key? key}) : super(key: key);

  @override
  State<IPInfoScreen> createState() => _IPInfoScreenState();
}

class _IPInfoScreenState extends State<IPInfoScreen> {
  final TextEditingController _targetController = TextEditingController();
  final IPInfoService _ipInfoService = IPInfoService();

  bool _isLoading = false;
  IPInfo? _ipInfo;

  @override
  void initState() {
    super.initState();
    _loadMyIP();
  }

  Future<void> _loadMyIP() async {
    setState(() {
      _isLoading = true;
      _ipInfo = null;
    });

    try {
      final info = await _ipInfoService.fetchIPInfo();
      if (mounted) {
        setState(() {
          _ipInfo = info;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load IP Info: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _searchIP(LanguageProvider langProvider) async {
    final target = _targetController.text.trim();
    if (target.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(langProvider.t('ip_empty_target'))),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _ipInfo = null;
    });

    try {
      final info = await _ipInfoService.fetchIPInfo(target);
      if (mounted) {
        setState(() {
          _ipInfo = info;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Search Failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _copyToClipboard(String text, LanguageProvider langProvider) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(langProvider.t('lan_copied', args: {'text': text})),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  void dispose() {
    _targetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(langProvider.t('tab_ip'), style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.translate),
            onPressed: () => langProvider.toggleLanguage(),
            tooltip: langProvider.isChinese ? 'Switch to English' : '切换至中文',
          ),
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _isLoading ? null : _loadMyIP,
            tooltip: langProvider.t('ip_get_my'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0),
        child: Column(
          children: [
            const SizedBox(height: 10),
            // Input Fields Card
            CustomCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _targetController,
                      enabled: !_isLoading,
                      decoration: InputDecoration(
                        hintText: langProvider.t('ip_hint'),
                        prefixIcon: const Icon(Icons.public),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    ),
                    onPressed: _isLoading ? null : () => _searchIP(langProvider),
                    child: _isLoading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(langProvider.t('ip_search'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Geolocation Display Card
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _ipInfo == null
                      ? Center(
                          child: Text(
                            langProvider.t('ip_hint'),
                            style: TextStyle(color: Colors.grey[500]),
                          ),
                        )
                      : SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Main IP Display Card
                              CustomCard(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    const Icon(Icons.map, size: 40, color: Colors.blue),
                                    const SizedBox(height: 10),
                                    Text(langProvider.t('ip_address'), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        SelectableText(
                                          _ipInfo!.ip,
                                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.copy, size: 16),
                                          onPressed: () => _copyToClipboard(_ipInfo!.ip, langProvider),
                                          constraints: const BoxConstraints(),
                                          padding: const EdgeInsets.only(left: 8),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _ipInfo!.isp,
                                      style: TextStyle(color: Colors.grey[400], fontSize: 13, fontWeight: FontWeight.w500),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              // Location info details
                              CustomCard(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    _buildDetailRow(langProvider.t('ip_detail_country'), '${_ipInfo!.country} (${_ipInfo!.countryCode})', Icons.flag),
                                    const Divider(),
                                    _buildDetailRow(langProvider.t('ip_detail_region'), _ipInfo!.regionName, Icons.map_outlined),
                                    const Divider(),
                                    _buildDetailRow(langProvider.t('ip_detail_city'), _ipInfo!.city, Icons.location_city),
                                    const Divider(),
                                    _buildDetailRow(langProvider.t('ip_detail_zip'), _ipInfo!.zip.isEmpty ? 'N/A' : _ipInfo!.zip, Icons.pin_drop),
                                    const Divider(),
                                    _buildDetailRow(langProvider.t('ip_detail_timezone'), _ipInfo!.timezone, Icons.access_time),
                                    const Divider(),
                                    _buildDetailRow(langProvider.t('ip_detail_coords'), '${_ipInfo!.lat.toStringAsFixed(4)}, ${_ipInfo!.lon.toStringAsFixed(4)}', Icons.explore),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              // Visual Map Place Holder (Premium visual styling)
                              CustomCard(
                                padding: EdgeInsets.zero,
                                child: Container(
                                  height: 140,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: isDark
                                          ? [Colors.blue[900]!.withOpacity(0.4), Colors.purple[900]!.withOpacity(0.4)]
                                          : [Colors.blue[100]!, Colors.purple[100]!],
                                    ),
                                  ),
                                  child: Stack(
                                    children: [
                                      Center(
                                        child: Opacity(
                                          opacity: 0.15,
                                          child: Icon(Icons.grid_on, size: 200, color: isDark ? Colors.white : Colors.blue),
                                        ),
                                      ),
                                      Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.location_on, size: 36, color: Colors.red[600]),
                                            const SizedBox(height: 4),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withOpacity(0.6),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                'Lat: ${_ipInfo!.lat.toStringAsFixed(2)} Lon: ${_ipInfo!.lon.toStringAsFixed(2)}',
                                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue[400]),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
          const Spacer(),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
