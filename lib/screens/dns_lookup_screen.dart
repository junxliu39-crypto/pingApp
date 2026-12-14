import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/dns_service.dart';
import '../services/language_provider.dart';
import '../widgets/custom_card.dart';

class DnsLookupScreen extends StatefulWidget {
  const DnsLookupScreen({Key? key}) : super(key: key);

  @override
  State<DnsLookupScreen> createState() => _DnsLookupScreenState();
}

class _DnsLookupScreenState extends State<DnsLookupScreen> {
  final TextEditingController _domainController = TextEditingController(text: 'google.com');
  final DnsService _dnsService = DnsService();

  String _selectedType = 'A';
  bool _isLoading = false;
  List<DnsRecord> _records = [];
  double? _executionTimeMs;

  final List<String> _dnsTypes = ['A', 'AAAA', 'CNAME', 'MX', 'TXT', 'NS'];

  Future<void> _performLookup(LanguageProvider langProvider) async {
    final domain = _domainController.text.trim();
    if (domain.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(langProvider.t('dns_empty_domain'))),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _records.clear();
      _executionTimeMs = null;
    });

    final stopwatch = Stopwatch()..start();
    try {
      final results = await _dnsService.query(domain, _selectedType);
      stopwatch.stop();
      if (mounted) {
        setState(() {
          _records = results;
          _executionTimeMs = stopwatch.elapsedMicroseconds / 1000.0;
          _isLoading = false;
        });
      }
    } catch (e) {
      stopwatch.stop();
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('DNS Query Failed: $e'), backgroundColor: Colors.red),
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
    _domainController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(langProvider.t('tab_dns'), style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.translate),
            onPressed: () => langProvider.toggleLanguage(),
            tooltip: langProvider.isChinese ? 'Switch to English' : '切换至中文',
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
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _domainController,
                          enabled: !_isLoading,
                          decoration: InputDecoration(
                            hintText: langProvider.t('dns_hint'),
                            prefixIcon: const Icon(Icons.search),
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
                        onPressed: _isLoading ? null : () => _performLookup(langProvider),
                        child: _isLoading
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text(langProvider.t('dns_query'), style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Record Type chips selector
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _dnsTypes.map((type) {
                        final isSelected = _selectedType == type;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text(type, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.white : (isDark ? Colors.grey[300] : Colors.grey[800]))),
                            selected: isSelected,
                            onSelected: _isLoading
                                ? null
                                : (selected) {
                                    if (selected) {
                                      setState(() {
                                        _selectedType = type;
                                      });
                                    }
                                  },
                            selectedColor: Theme.of(context).primaryColor,
                            backgroundColor: isDark ? Colors.grey[850] : Colors.grey[200],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Results Meta Info
            if (_executionTimeMs != null || _records.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${langProvider.t('tab_dns')} Results (${_records.length})',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  if (_executionTimeMs != null)
                    Text(
                      langProvider.t('dns_resolved_in', args: {'time': _executionTimeMs!.toStringAsFixed(1)}),
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            // DNS Records List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _records.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.dns_outlined, size: 48, color: Colors.grey[500]),
                              const SizedBox(height: 8),
                              Text(
                                _executionTimeMs != null
                                    ? langProvider.t('dns_no_records')
                                    : langProvider.t('dns_idle'),
                                style: TextStyle(color: Colors.grey[500], fontSize: 13),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _records.length,
                          itemBuilder: (context, index) {
                            final record = _records[index];

                            return CustomCard(
                              padding: const EdgeInsets.all(14),
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          record.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).primaryColor.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          record.typeName,
                                          style: TextStyle(
                                            color: Theme.of(context).primaryColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  SelectableText(
                                    record.data,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontFamily: 'Courier',
                                      color: isDark ? Colors.grey[200] : Colors.grey[900],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        langProvider.t('dns_ttl', args: {'ttl': record.ttl.toString()}),
                                        style: const TextStyle(color: Colors.grey, fontSize: 11),
                                      ),
                                      Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.copy, size: 16),
                                            onPressed: () => _copyToClipboard(record.data, langProvider),
                                            tooltip: 'Copy record data',
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                          ),
                                          const SizedBox(width: 14),
                                          if (record.typeName == 'A' || record.typeName == 'AAAA' || record.typeName == 'CNAME')
                                            IconButton(
                                              icon: const Icon(Icons.network_check, size: 16),
                                              onPressed: () {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text('Target set: ${record.data}')),
                                                );
                                              },
                                              tooltip: 'Ping target',
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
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
}
