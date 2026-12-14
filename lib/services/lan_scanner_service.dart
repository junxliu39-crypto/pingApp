import 'dart:async';
import 'dart:io';
import 'dart:convert';

class LanDevice {
  final String ip;
  String hostname;
  String macAddress;
  String vendor;
  final double rtt;
  final bool isWritable;

  LanDevice({
    required this.ip,
    this.hostname = 'Unknown Device',
    this.macAddress = '--:--:--:--:--:--',
    this.vendor = 'Unknown Vendor',
    required this.rtt,
    this.isWritable = false,
  });

  Map<String, dynamic> toJson() => {
        'ip': ip,
        'hostname': hostname,
        'macAddress': macAddress,
        'vendor': vendor,
        'rtt': rtt,
      };
}

class LanScannerService {
  // Fetch local IP list
  Future<List<String>> getLocalIPs() async {
    List<String> ips = [];
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (!addr.isLoopback) {
            ips.add(addr.address);
          }
        }
      }
    } catch (e) {
      // Fallback
    }
    if (ips.isEmpty) {
      ips.add('192.168.1.100'); // Mock default if empty
    }
    return ips;
  }

  // Parse ARP Table to match IP and MAC Addresses
  Future<Map<String, String>> _getArpTable() async {
    Map<String, String> ipToMac = {};
    try {
      final isWindows = Platform.isWindows;
      final cmd = isWindows ? 'arp' : 'arp';
      final args = isWindows ? ['-a'] : ['-an'];

      final result = await Process.run(cmd, args);
      if (result.exitCode == 0) {
        final lines = LineSplitter.split(result.stdout as String);
        // Regex to parse IP and MAC
        // Windows:  192.168.1.1           90-78-b2-b4-e4-e0     dynamic
        // Linux/Unix: ? (192.168.1.1) at 90:78:b2:b4:e4:e0 [ether] on eth0
        final ipRegex = RegExp(r'(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})');
        final macRegex = RegExp(
            r'([0-9a-fA-F]{2}[:-][0-9a-fA-F]{2}[:-][0-9a-fA-F]{2}[:-][0-9a-fA-F]{2}[:-][0-9a-fA-F]{2}[:-][0-9a-fA-F]{2})');

        for (var line in lines) {
          final ipMatch = ipRegex.firstMatch(line);
          final macMatch = macRegex.firstMatch(line);
          if (ipMatch != null && macMatch != null) {
            final ip = ipMatch.group(1)!;
            final mac = macMatch.group(1)!.replaceAll('-', ':').toUpperCase();
            ipToMac[ip] = mac;
          }
        }
      }
    } catch (e) {
      // Fallback if arp fails
    }
    return ipToMac;
  }

  // Get vendor name based on MAC address prefix
  String _getVendor(String mac) {
    if (mac == '--:--:--:--:--:--') return 'Unknown Vendor';
    final cleanMac = mac.replaceAll(':', '').substring(0, 6).toUpperCase();
    
    // Quick lookup table for major device vendors
    final vendors = {
      '00000C': 'Cisco',
      '0003FF': 'Microsoft',
      '0005CD': 'Denon',
      '000C29': 'VMware',
      '0010FA': 'Apple',
      '001422': 'Dell',
      '00163E': 'Xen',
      '001A11': 'Google',
      '001C42': 'Parallels',
      '001C7F': 'HTC',
      '002091': 'Adtran',
      '0021ccc': 'Intel',
      '00224D': 'Huawei',
      '00235A': 'Xiaomi',
      '002590': 'Supermicro',
      '0026BB': 'Apple',
      '005056': 'VMware',
      '0090A9': 'Western Digital',
      '00CDFE': 'Apple',
      '0418D6': 'Ubiquiti',
      '04D9F5': 'Apple',
      '080027': 'Oracle VirtualBox',
      '0C5415': 'Sony',
      '0C8063': 'Apple',
      '10DDB1': 'Apple',
      '147DD7': 'Xiaomi',
      '186590': 'Apple',
      '18B430': 'Nest Labs',
      '245EBE': 'Xiaomi',
      '2C26C5': 'Apple',
      '2C3033': 'Netgear',
      '2C337A': 'Apple',
      '30B5C2': 'Xiaomi',
      '30F9ED': 'Sony',
      '34298F': 'Apple',
      '342E70': 'Intel',
      '3C5A37': 'Apple',
      '3C7C3F': 'Huawei',
      '408D5C': 'Apple',
      '44650D': 'Amazon',
      '48D705': 'Huawei',
      '4C11BF': 'Xiaomi',
      '503237': 'Apple',
      '50EC50': 'Huawei',
      '546009': 'Apple',
      '58E876': 'Xiaomi',
      '600194': 'Espressif Inc (IoT)',
      '60F81D': 'Apple',
      '640980': 'Apple',
      '6C4008': 'Apple',
      '7081EB': 'Apple',
      '708976': 'Xiaomi',
      '74A722': 'Apple',
      '784F43': 'Apple',
      '7C1114': 'Apple',
      '7CD95C': 'Xiaomi',
      '803F5D': 'Apple',
      '80EA96': 'Apple',
      '8489AD': 'Apple',
      '84948C': 'Xiaomi',
      '8C8590': 'Apple',
      '902B34': 'Xiaomi',
      '9078B2': 'Apple',
      '94103F': 'Apple',
      '94E36D': 'Xiaomi',
      '9801A7': 'Apple',
      '9810E8': 'Apple',
      '9C648B': 'Apple',
      'A0999B': 'Apple',
      'A45E60': 'Apple',
      'A4CF12': 'Xiaomi',
      'AC220B': 'Apple',
      'ACBC32': 'Apple',
      'B03495': 'Apple',
      'B4E62A': 'Apple',
      'B8098A': 'Apple',
      'B8C75D': 'Apple',
      'B8E937': 'Apple',
      'C05627': 'Apple',
      'C42637': 'Xiaomi',
      'C869CD': 'Apple',
      'C8B5B7': 'Apple',
      'D0034B': 'Apple',
      'D022BE': 'Apple',
      'D461DA': 'Apple',
      'D4A33D': 'Apple',
      'D83062': 'Apple',
      'D8C497': 'Apple',
      'DC2B61': 'Apple',
      'E02C69': 'Apple',
      'E06678': 'Apple',
      'E0B52D': 'Xiaomi',
      'E0C936': 'Apple',
      'E4E0A6': 'Apple',
      'E4F89C': 'Apple',
      'EC2C14': 'Apple',
      'F01898': 'Apple',
      'F0D5BF': 'Apple',
      'F40F24': 'Apple',
      'F437B7': 'Apple',
      'FC3D93': 'Xiaomi',
      'FCFC48': 'Apple'
    };

    return vendors[cleanMac] ?? 'Generic Device';
  }

  // Scan a given subnet (e.g. 192.168.1.0/24)
  // Emits progress double (0.0 to 1.0) and lists of discovered devices.
  Stream<Map<String, dynamic>> scanSubnet(String localIp) {
    late StreamController<Map<String, dynamic>> controller;
    bool isCancelled = false;

    controller = StreamController<Map<String, dynamic>>(
      onListen: () async {
        try {
          final parts = localIp.split('.');
          if (parts.length != 4) {
            controller.addError('Invalid Local IP: $localIp');
            controller.close();
            return;
          }

          final subnetPrefix = '${parts[0]}.${parts[1]}.${parts[2]}';
          final arpTable = await _getArpTable();

          // Report local device first
          final localDev = LanDevice(
            ip: localIp,
            hostname: 'My Device',
            rtt: 0.1,
            macAddress: arpTable[localIp] ?? '--:--:--:--:--:--',
          );
          localDev.vendor = _getVendor(localDev.macAddress);

          List<LanDevice> discovered = [localDev];
          controller.add({
            'progress': 0.02,
            'devices': discovered,
          });

          // Ports to check to see if host is alive
          final portsToCheck = [80, 443, 22, 135, 445, 8080];
          int scannedCount = 0;
          const totalIps = 254;

          // Limit concurrency using a pool of parallel worker tasks
          final chunkPoolSize = 32;
          
          Future<void> probeIp(int hostIndex) async {
            if (isCancelled) return;
            final targetIp = '$subnetPrefix.$hostIndex';

            if (targetIp == localIp) {
              scannedCount++;
              return;
            }

            final stopwatch = Stopwatch()..start();
            bool isAlive = false;

            // Attempt socket connect
            for (var port in portsToCheck) {
              if (isCancelled) break;
              try {
                final socket = await Socket.connect(
                  targetIp,
                  port,
                  timeout: const Duration(milliseconds: 180),
                );
                isAlive = true;
                socket.destroy();
                break;
              } catch (e) {
                // If connection refused, the host exists!
                if (e is SocketException && 
                   (e.osError?.errorCode == 10061 || e.osError?.errorCode == 111)) {
                  isAlive = true;
                  break;
                }
              }
            }

            stopwatch.stop();

            if (isAlive && !isCancelled) {
              final rtt = stopwatch.elapsedMicroseconds / 1000.0;
              final mac = arpTable[targetIp] ?? '--:--:--:--:--:--';
              
              String hostname = 'Network Node';
              try {
                // Quick reverse DNS
                final resolved = await InternetAddress(targetIp)
                    .reverse()
                    .timeout(const Duration(milliseconds: 150));
                hostname = resolved.host;
              } catch (_) {}

              final dev = LanDevice(
                ip: targetIp,
                hostname: hostname,
                macAddress: mac,
                rtt: rtt,
              );
              dev.vendor = _getVendor(mac);
              
              discovered.add(dev);
            }

            scannedCount++;
            if (!isCancelled) {
              controller.add({
                'progress': scannedCount / totalIps,
                'devices': List<LanDevice>.from(discovered),
              });
            }
          }

          // Distribute jobs in batches
          for (int i = 1; i <= totalIps; i += chunkPoolSize) {
            if (isCancelled) break;
            List<Future<void>> batch = [];
            for (int j = 0; j < chunkPoolSize && (i + j) <= totalIps; j++) {
              batch.add(probeIp(i + j));
            }
            await Future.wait(batch);
          }

          if (!isCancelled) {
            // Sorting devices by their IP address (numeric last octet)
            discovered.sort((a, b) {
              final aOctet = int.tryParse(a.ip.split('.').last) ?? 0;
              final bOctet = int.tryParse(b.ip.split('.').last) ?? 0;
              return aOctet.compareTo(bOctet);
            });
            controller.add({
              'progress': 1.0,
              'devices': discovered,
            });
          }
          controller.close();

        } catch (e) {
          if (!isCancelled) {
            controller.addError(e);
            controller.close();
          }
        }
      },
      onCancel: () {
        isCancelled = true;
      },
    );

    return controller.stream;
  }
}
