import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/lan_scanner_service.dart';
import '../services/language_provider.dart';
import '../widgets/custom_card.dart';

class LanScannerScreen extends StatefulWidget {
  const LanScannerScreen({Key? key}) : super(key: key);

  @override
  State<LanScannerScreen> createState() => _LanScannerScreenState();
}

class _LanScannerScreenState extends State<LanScannerScreen> {
  final LanScannerService _scannerService = LanScannerService();
  
  String _localIp = 'Loading...';
  List<String> _allLocalIps = [];
  bool _isScanning = false;
  double _progress = 0.0;
  List<LanDevice> _devices = [];
  StreamSubscription<Map<String, dynamic>>? _scanSubscription;

  @override
  void initState() {
    super.initState();
    _loadLocalIp();
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadLocalIp() async {
    final ips = await _scannerService.getLocalIPs();
    if (mounted) {
      setState(() {
        _allLocalIps = ips;
        _localIp = ips.first;
      });
    }
  }

  void _startScan() {
    if (_localIp == 'Loading...' || _localIp.isEmpty) return;

    setState(() {
      _isScanning = true;
      _progress = 0.0;
      _devices.clear();
    });

    _scanSubscription = _scannerService.scanSubnet(_localIp).listen(
      (data) {
        setState(() {
          _progress = data['progress'] as double;
          _devices = data['devices'] as List<LanDevice>;
        });
      },
      onError: (err) {
        setState(() {
          _isScanning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scan Error: $err'), backgroundColor: Colors.red),
        );
      },
      onDone: () {
        setState(() {
          _isScanning = false;
        });
      },
    );
  }

  void _stopScan() {
    _scanSubscription?.cancel();
    _scanSubscription = null;
    setState(() {
      _isScanning = false;
    });
  }

  void _copyToClipboard(String text, String labelKey, LanguageProvider langProvider) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(langProvider.t(labelKey, args: {'text': text})),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(langProvider.t('tab_lan'), style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.translate),
            onPressed: () => langProvider.toggleLanguage(),
            tooltip: langProvider.isChinese ? 'Switch to English' : '切换至中文',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isScanning ? null : _loadLocalIp,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0),
        child: Column(
          children: [
            const SizedBox(height: 10),
            // Network Details Header Card
            CustomCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            langProvider.t('lan_active_ip'),
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _localIp,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isScanning ? Colors.red : Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        onPressed: _isScanning ? _stopScan : _startScan,
                        icon: Icon(_isScanning ? Icons.stop : Icons.search),
                        label: Text(_isScanning ? langProvider.t('lan_stop') : langProvider.t('lan_scan')),
                      ),
                    ],
                  ),
                  if (_allLocalIps.length > 1) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _localIp,
                      decoration: InputDecoration(
                        labelText: langProvider.t('lan_select_interface'),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        border: const OutlineInputBorder(),
                      ),
                      items: _allLocalIps.map((ip) {
                        return DropdownMenuItem(value: ip, child: Text(ip));
                      }).toList(),
                      onChanged: _isScanning
                          ? null
                          : (val) {
                              if (val != null) setState(() => _localIp = val);
                            },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Progress Bar Card
            if (_isScanning || _progress > 0) ...[
              CustomCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _progress >= 1.0 ? langProvider.t('lan_complete') : langProvider.t('lan_scanning'),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: _progress >= 1.0 ? Colors.green : Colors.grey,
                          ),
                        ),
                        Text(
                          '${(_progress * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: _progress,
                      backgroundColor: isDark ? Colors.grey[800] : Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _progress >= 1.0 ? Colors.green : Theme.of(context).primaryColor,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      langProvider.t('lan_discovered_count', args: {'count': _devices.length.toString()}),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            // Devices List Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  langProvider.t('lan_section_title', args: {'count': _devices.length.toString()}),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                if (_devices.isNotEmpty)
                  Text(
                    '${langProvider.t('lan_subnet')}${_localIp.substring(0, _localIp.lastIndexOf('.'))}.*',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            // Discovered Devices List
            Expanded(
              child: _devices.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.devices_other, size: 48, color: Colors.grey[500]),
                          const SizedBox(height: 8),
                          Text(
                            _isScanning ? langProvider.t('lan_scanning') : langProvider.t('lan_idle'),
                            style: TextStyle(color: Colors.grey[500], fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _devices.length,
                      itemBuilder: (context, index) {
                        final dev = _devices[index];
                        final isSelf = dev.ip == _localIp;

                        return CustomCard(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          margin: const EdgeInsets.symmetric(vertical: 4.0),
                          child: InkWell(
                            onTap: () {
                              _showDeviceActions(dev, langProvider);
                            },
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: isSelf 
                                      ? Colors.blue.withOpacity(0.15)
                                      : Colors.grey.withOpacity(0.1),
                                  foregroundColor: isSelf ? Colors.blue : Colors.grey,
                                  radius: 20,
                                  child: Icon(
                                    isSelf
                                        ? Icons.phone_android
                                        : dev.vendor.contains('Apple')
                                            ? Icons.laptop_mac
                                            : dev.vendor.contains('Xiaomi') || dev.vendor.contains('Huawei')
                                                ? Icons.phone_iphone
                                                : Icons.router,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            dev.ip,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          if (isSelf) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.blue.withOpacity(0.15),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                langProvider.t('lan_my_device'),
                                                style: const TextStyle(color: Colors.blue, fontSize: 8, fontWeight: FontWeight.bold),
                                              ),
                                            )
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        dev.hostname == 'Network Node' ? langProvider.t('lan_my_device') : dev.hostname,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'MAC: ${dev.macAddress} • ${dev.vendor}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isDark ? Colors.grey[500] : Colors.grey[600],
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${dev.rtt.toStringAsFixed(1)} ms',
                                      style: TextStyle(
                                        color: dev.rtt < 10.0
                                            ? Colors.green
                                            : dev.rtt < 50.0
                                                ? Colors.amber
                                                : Colors.red,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                                  ],
                                )
                              ],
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

  void _showDeviceActions(LanDevice dev, LanguageProvider langProvider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(color: Colors.grey[600], borderRadius: BorderRadius.circular(10)),
              ),
              const SizedBox(height: 16),
              ListTile(
                title: Text(dev.ip, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                subtitle: Text('${dev.hostname} (${dev.vendor})'),
                trailing: IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: () {
                    _copyToClipboard(dev.ip, 'lan_copied', langProvider);
                    Navigator.pop(context);
                  },
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.network_check, color: Colors.blue),
                title: Text(langProvider.t('lan_action_ping')),
                onTap: () {
                  Navigator.pop(context);
                  _navigateToPing(dev.ip);
                },
              ),
              ListTile(
                leading: const Icon(Icons.content_copy),
                title: Text(langProvider.t('lan_action_copy_mac')),
                onTap: () {
                  _copyToClipboard(dev.macAddress, 'lan_copied', langProvider);
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  void _navigateToPing(String ip) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Target set for Ping: $ip. Switched tab.'),
        action: SnackBarAction(
          label: 'OK',
          onPressed: () {},
        ),
      ),
    );
  }
}
