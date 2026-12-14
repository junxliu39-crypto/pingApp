import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../models/ping_session.dart';

class PingService {
  // Regex patterns to parse ping outputs
  // Windows: Reply from 8.8.8.8: bytes=32 time=28ms TTL=117
  static final RegExp _winRegex = RegExp(
    r'(?:Reply from|来自)\s+([\d\.\:a-fA-F]+)(?:\s+的回复)?:(?:\s+bytes|\s*字节)=(\d+)\s+(?:time|时间)[<=](\d+)ms\s+TTL=(\d+)',
    caseSensitive: false,
  );

  // Linux/Android/macOS: 64 bytes from 8.8.8.8: icmp_seq=1 ttl=117 time=28.1 ms
  static final RegExp _nixRegex = RegExp(
    r'(\d+) bytes from ([\d\.\:a-fA-F]+): (?:icmp_)?seq=(\d+) ttl=(\d+) time=([\d\.]+)\s*ms',
    caseSensitive: false,
  );

  // Stream controller to broadcast ping items
  Stream<PingResponseItem> startPing(
    String host, {
    int count = 10,
    int size = 32,
    int intervalMs = 1000,
    int timeoutMs = 2000,
    int? port, // if provided, run TCP ping
  }) {
    if (port != null) {
      return _runTcpPing(host, port, count, intervalMs, timeoutMs);
    } else {
      return _runIcmpPing(host, count, size, intervalMs, timeoutMs);
    }
  }

  // Run TCP ping using raw sockets
  Stream<PingResponseItem> _runTcpPing(
    String host,
    int port,
    int count,
    int intervalMs,
    int timeoutMs,
  ) {
    late StreamController<PingResponseItem> controller;
    Timer? timer;
    int seq = 1;

    controller = StreamController<PingResponseItem>(
      onListen: () {
        void sendPing() async {
          if (seq > count && count > 0) {
            timer?.cancel();
            await controller.close();
            return;
          }

          final currentSeq = seq++;
          final stopwatch = Stopwatch()..start();
          try {
            final socket = await Socket.connect(
              host,
              port,
              timeout: Duration(milliseconds: timeoutMs),
            );
            stopwatch.stop();
            final timeMs = stopwatch.elapsedMicroseconds / 1000.0;
            final ip = socket.address.address;
            socket.destroy();

            controller.add(PingResponseItem(
              seq: currentSeq,
              timeMs: timeMs,
              ttl: 64, // Placeholder TTL for TCP
              status: 'Success',
              ip: ip,
            ));
          } catch (e) {
            stopwatch.stop();
            String errorMsg = 'Timeout';
            if (e is SocketException) {
              if (e.osError?.errorCode == 10061 || e.osError?.errorCode == 111) {
                // Connection refused still tells us the host is active and we got a reply!
                final timeMs = stopwatch.elapsedMicroseconds / 1000.0;
                controller.add(PingResponseItem(
                  seq: currentSeq,
                  timeMs: timeMs,
                  ttl: 64,
                  status: 'Refused (Active)',
                  ip: e.address?.address ?? host,
                ));
                return;
              } else {
                errorMsg = e.message;
              }
            }
            controller.add(PingResponseItem(
              seq: currentSeq,
              timeMs: null,
              ttl: null,
              status: errorMsg,
              ip: '',
            ));
          }
        }

        sendPing(); // Run first immediately
        if (count == 0 || count > 1) {
          timer = Timer.periodic(Duration(milliseconds: intervalMs), (t) {
            sendPing();
          });
        }
      },
      onCancel: () {
        timer?.cancel();
      },
    );

    return controller.stream;
  }

  // Run ICMP ping by invoking system command line ping
  Stream<PingResponseItem> _runIcmpPing(
    String host,
    int count,
    int size,
    int intervalMs,
    int timeoutMs,
  ) {
    late StreamController<PingResponseItem> controller;
    Process? process;
    int seqCount = 1;

    controller = StreamController<PingResponseItem>(
      onListen: () async {
        try {
          final isWindows = Platform.isWindows;
          String cmd = 'ping';
          List<String> args = [];

          if (isWindows) {
            if (count > 0) {
              args = ['-n', count.toString(), '-l', size.toString(), '-w', timeoutMs.toString(), host];
            } else {
              args = ['-t', '-l', size.toString(), '-w', timeoutMs.toString(), host];
            }
          } else if (Platform.isMacOS) {
            final intervalSec = (intervalMs / 1000.0).toStringAsFixed(1);
            if (count > 0) {
              args = ['-c', count.toString(), '-s', size.toString(), '-W', timeoutMs.toString(), '-i', intervalSec, host];
            } else {
              args = ['-s', size.toString(), '-W', timeoutMs.toString(), '-i', intervalSec, host];
            }
          } else {
            final intervalSec = (intervalMs / 1000.0).toStringAsFixed(1);
            final timeoutSec = (timeoutMs / 1000.0).round().toString();
            if (count > 0) {
              args = ['-c', count.toString(), '-s', size.toString(), '-W', timeoutSec, '-i', intervalSec, host];
            } else {
              args = ['-s', size.toString(), '-W', timeoutSec, '-i', intervalSec, host];
            }
          }

          process = await Process.start(cmd, args);

          bool receivedAnyLine = false;

          // Listen to stdout line by line
          process!.stdout
              .transform(systemEncoding.decoder)
              .transform(const LineSplitter())
              .listen((line) {
            receivedAnyLine = true;
            // Parse stdout line
            _parsePingLine(line, controller, seqCount++, host);
          }, onError: (e) {
            controller.add(PingResponseItem(
              seq: seqCount++,
              ip: '',
              timeMs: null,
              ttl: null,
              status: 'Stream error: $e',
            ));
          }, onDone: () async {
            final exitCode = await process!.exitCode;
            if (exitCode != 0 && !receivedAnyLine) {
              String msg = 'Process exit code $exitCode';
              if (Platform.isAndroid) {
                msg = 'SELinux Restriction (Exit: $exitCode). Try TCP Ping.';
              }
              controller.add(PingResponseItem(
                seq: 1,
                ip: '',
                timeMs: null,
                ttl: null,
                status: 'Error: $msg',
              ));
            }
            controller.close();
          });

          // Listen to stderr
          process!.stderr.transform(systemEncoding.decoder).listen((data) {
            if (data.trim().isNotEmpty) {
              controller.add(PingResponseItem(
                seq: seqCount++,
                ip: '',
                timeMs: null,
                ttl: null,
                status: 'Stderr: ${data.trim()}',
              ));
            }
          });

        } catch (e) {
          String msg = e.toString();
          if (Platform.isAndroid && msg.contains('Permission denied')) {
            msg = 'SELinux blocks ICMP. Use TCP Ping (set port).';
          }
          controller.add(PingResponseItem(
            seq: 1,
            ip: '',
            timeMs: null,
            ttl: null,
            status: 'Failed: $msg',
          ));
          controller.close();
        }
      },
      onCancel: () {
        process?.kill();
      },
    );

    return controller.stream;
  }

  void _parsePingLine(
    String line,
    StreamController<PingResponseItem> controller,
    int defaultSeq,
    String host,
  ) {
    final cleaned = line.trim();
    if (cleaned.isEmpty) return;

    // Check Windows format
    if (Platform.isWindows) {
      if (_winRegex.hasMatch(cleaned)) {
        final match = _winRegex.firstMatch(cleaned)!;
        final ip = match.group(1)!;
        final timeMs = double.tryParse(match.group(3)!) ?? 0.0;
        final ttl = int.tryParse(match.group(4)!) ?? 64;

        controller.add(PingResponseItem(
          seq: defaultSeq,
          ip: ip,
          timeMs: timeMs,
          ttl: ttl,
          status: 'Success',
        ));
        return;
      } else if (cleaned.contains('Request timed out') || cleaned.contains('请求超时')) {
        controller.add(PingResponseItem(
          seq: defaultSeq,
          ip: '',
          timeMs: null,
          ttl: null,
          status: 'Timeout',
        ));
        return;
      } else if (cleaned.contains('Destination host unreachable') || cleaned.contains('无法访问目标主机')) {
        controller.add(PingResponseItem(
          seq: defaultSeq,
          ip: '',
          timeMs: null,
          ttl: null,
          status: 'Unreachable',
        ));
        return;
      }
    } else {
      // Unix formats (macOS/Linux/Android)
      if (_nixRegex.hasMatch(cleaned)) {
        final match = _nixRegex.firstMatch(cleaned)!;
        final ip = match.group(2)!;
        final seq = int.tryParse(match.group(3)!) ?? defaultSeq;
        final ttl = int.tryParse(match.group(4)!) ?? 64;
        final timeMs = double.tryParse(match.group(5)!) ?? 0.0;

        controller.add(PingResponseItem(
          seq: seq,
          ip: ip,
          timeMs: timeMs,
          ttl: ttl,
          status: 'Success',
        ));
        return;
      } else if (cleaned.contains('Request timeout') || cleaned.contains('timeout')) {
        controller.add(PingResponseItem(
          seq: defaultSeq,
          ip: '',
          timeMs: null,
          ttl: null,
          status: 'Timeout',
        ));
        return;
      } else if (cleaned.contains('Unreachable') || cleaned.contains('unreachable')) {
        controller.add(PingResponseItem(
          seq: defaultSeq,
          ip: '',
          timeMs: null,
          ttl: null,
          status: 'Unreachable',
        ));
        return;
      }
    }

    // Skip statistics headers/footers or unparsed lines
  }
}
