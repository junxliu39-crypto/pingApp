import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const String _keyLang = 'app_language_code';
  String _currentLanguage = 'zh'; // Default to Chinese

  String get currentLanguage => _currentLanguage;
  bool get isChinese => _currentLanguage == 'zh';

  LanguageProvider() {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString(_keyLang);
      if (savedLang != null) {
        _currentLanguage = savedLang;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setLanguage(String langCode) async {
    if (_currentLanguage == langCode) return;
    _currentLanguage = langCode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyLang, langCode);
    } catch (_) {}
  }

  void toggleLanguage() {
    setLanguage(_currentLanguage == 'zh' ? 'en' : 'zh');
  }

  // Translation dictionary
  static const Map<String, Map<String, String>> _localizedValues = {
    'zh': {
      'app_title': '网络诊断工具箱',
      'tab_ping': 'Ping 探测',
      'tab_lan': '局域网扫描',
      'tab_dns': 'DNS 查询',
      'tab_ip': 'IP 定位',
      'tab_history': '诊断历史',
      
      // Ping Screen
      'ping_settings': 'Ping 参数配置',
      'ping_count': '发送次数 (0为无限)',
      'ping_size': '数据包大小 (字节)',
      'ping_interval': '发送间隔 (毫秒)',
      'ping_timeout': '超时时间 (毫秒)',
      'ping_tcp_port': 'TCP 端口 (留空使用普通 ICMP)',
      'ping_helper_text': '用于探测特定端口的连通性，例如：80, 443, 22',
      'ping_apply': '应用配置',
      'ping_hint': '输入主机名或 IP 地址 (如 1.1.1.1)',
      'ping_start': '开始',
      'ping_stop': '停止',
      'ping_waveform': '延迟折线图',
      'ping_icmp_mode': 'ICMP 探测模式',
      'ping_tcp_mode': 'TCP 端口模式: ',
      'ping_logs': '控制台日志',
      'ping_idle': '控制台空闲。点击 开始 发送数据包...',
      'ping_empty_host': '请输入主机名或 IP 地址',
      
      // Stats Grid
      'stat_min': '最小延迟',
      'stat_avg': '平均延迟',
      'stat_max': '最大延迟',
      'stat_loss': '丢包率',
      'stat_sent_recv': '发送: {sent} / 接收: {recv}',
      
      // LAN Scanner
      'lan_active_ip': '活跃网口 IP',
      'lan_scan': '扫描 LAN',
      'lan_stop': '停止扫描',
      'lan_refresh': '刷新接口',
      'lan_select_interface': '选择网卡接口',
      'lan_scanning': '正在扫描局域网网段...',
      'lan_complete': '扫描完成',
      'lan_discovered_count': '已发现设备: {count}',
      'lan_section_title': '发现的在线设备 ({count})',
      'lan_subnet': '网段: ',
      'lan_my_device': '本机',
      'lan_idle': '未开始扫描。点击 扫描 LAN 发现设备。',
      'lan_action_title': '设备诊断选项',
      'lan_action_ping': 'Ping 此主机',
      'lan_action_copy_mac': '复制 MAC 地址',
      'lan_copied': '已复制到剪贴板: {text}',
      
      // DNS Screen
      'dns_hint': '输入域名 (如 baidu.com)',
      'dns_query': '查询',
      'dns_resolved_in': '解析耗时: {time} ms',
      'dns_no_records': '此查询类型未返回任何解析记录',
      'dns_idle': '请输入域名并点击查询解析 DNS 记录',
      'dns_empty_domain': '请输入域名',
      'dns_ttl': '缓存时间 (TTL): {ttl} 秒',
      
      // IP Info
      'ip_get_my': '定位本机 IP',
      'ip_hint': '输入域名或 IP (如 8.8.8.8)',
      'ip_search': '查询',
      'ip_address': 'IP 地址',
      'ip_detail_country': '国家与代码',
      'ip_detail_region': '省份 / 地区',
      'ip_detail_city': '城市 / 坐标',
      'ip_detail_zip': '邮政编码',
      'ip_detail_timezone': '本地时区',
      'ip_detail_coords': '经纬度坐标',
      'ip_empty_target': '请输入 IP 或域名',
      
      // History
      'hist_title': '诊断历史记录',
      'hist_clear_confirm': '确认清空历史记录？',
      'hist_clear_desc': '这将会永久删除所有已保存的探测会话。',
      'hist_clear_btn': '清空',
      'hist_cancel_btn': '取消',
      'hist_empty': '暂无历史保存会话',
      'hist_deleted': '已删除对 {host} 的历史记录',
      'hist_undo': '撤销',
      'hist_chart_title': '折线延迟图',
      'hist_logs_title': '历史控制台回显',
    },
    'en': {
      'app_title': 'Network Utility Toolkit',
      'tab_ping': 'Ping Probe',
      'tab_lan': 'LAN Scanner',
      'tab_dns': 'DNS Lookup',
      'tab_ip': 'IP Info',
      'tab_history': 'History',
      
      // Ping Screen
      'ping_settings': 'Ping Settings',
      'ping_count': 'Count (0 = Inf)',
      'ping_size': 'Packet Size (Bytes)',
      'ping_interval': 'Interval (ms)',
      'ping_timeout': 'Timeout (ms)',
      'ping_tcp_port': 'TCP Port (Leave empty for standard ICMP)',
      'ping_helper_text': 'Used for port connectivity, e.g. 80, 443, 22',
      'ping_apply': 'Apply Configuration',
      'ping_hint': 'Enter Hostname or IP (e.g. 1.1.1.1)',
      'ping_start': 'Start',
      'ping_stop': 'Stop',
      'ping_waveform': 'Latency Waveform',
      'ping_icmp_mode': 'ICMP Mode',
      'ping_tcp_mode': 'TCP Port Mode: ',
      'ping_logs': 'Terminal Logs',
      'ping_idle': 'Terminal idle. Tap Start to transmit packets...',
      'ping_empty_host': 'Please enter a host or IP address',
      
      // Stats Grid
      'stat_min': 'Min Latency',
      'stat_avg': 'Avg Latency',
      'stat_max': 'Max Latency',
      'stat_loss': 'Packet Loss',
      'stat_sent_recv': 'Sent: {sent} / Recv: {recv}',
      
      // LAN Scanner
      'lan_active_ip': 'Active Network IP',
      'lan_scan': 'Scan LAN',
      'lan_stop': 'Stop Scan',
      'lan_refresh': 'Refresh Interfaces',
      'lan_select_interface': 'Select Network Interface',
      'lan_scanning': 'Scanning network subnet...',
      'lan_complete': 'Scan Complete',
      'lan_discovered_count': 'Discovered: {count}',
      'lan_section_title': 'Devices Discovered ({count})',
      'lan_subnet': 'Subnet: ',
      'lan_my_device': 'Me',
      'lan_idle': 'No active scan. Tap Scan LAN to discover hosts.',
      'lan_action_title': 'Device Diagnostics',
      'lan_action_ping': 'Ping this host',
      'lan_action_copy_mac': 'Copy MAC Address',
      'lan_copied': 'Copied to clipboard: {text}',
      
      // DNS Screen
      'dns_hint': 'Enter domain (e.g. google.com)',
      'dns_query': 'Query',
      'dns_resolved_in': 'Resolved in {time} ms',
      'dns_no_records': 'No records returned for this query type',
      'dns_idle': 'Perform a query to resolve DNS records',
      'dns_empty_domain': 'Please enter a domain name',
      'dns_ttl': 'TTL: {ttl} s',
      
      // IP Info
      'ip_get_my': 'Get My IP',
      'ip_hint': 'Enter domain/IP (e.g. 8.8.8.8)',
      'ip_search': 'Search',
      'ip_address': 'IP Address',
      'ip_detail_country': 'Country / Code',
      'ip_detail_region': 'Region / State',
      'ip_detail_city': 'City / Location',
      'ip_detail_zip': 'Zip Code',
      'ip_detail_timezone': 'Local Timezone',
      'ip_detail_coords': 'Coordinates',
      'ip_empty_target': 'Please enter IP or domain',
      
      // History
      'hist_title': 'Diagnostics History',
      'hist_clear_confirm': 'Clear All History?',
      'hist_clear_desc': 'This will permanently delete all saved ping sessions.',
      'hist_clear_btn': 'Clear',
      'hist_cancel_btn': 'Cancel',
      'hist_empty': 'No saved sessions found',
      'hist_deleted': 'Deleted run for {host}',
      'hist_undo': 'Undo',
      'hist_chart_title': 'Latency Chart',
      'hist_logs_title': 'Logs Console Output',
    }
  };

  // Translate helper method
  String t(String key, {Map<String, String>? args}) {
    String value = _localizedValues[_currentLanguage]?[key] ?? _localizedValues['en']?[key] ?? key;
    if (args != null) {
      args.forEach((k, v) {
        value = value.replaceAll('{$k}', v);
      });
    }
    return value;
  }
}
