import 'dart:io';
import 'dart:convert';

void main() async {
  print('Starting ping test to 1.1.1.1...');
  try {
    final cmd = 'ping';
    final args = ['-n', '4', '-l', '32', '-w', '1000', '1.1.1.1'];
    
    print('Executing: $cmd ${args.join(' ')}');
    final process = await Process.start(cmd, args);
    
    print('Process started successfully. Listening to stdout...');
    
    process.stdout
        .transform(systemEncoding.decoder)
        .transform(const LineSplitter())
        .listen((line) {
      print('STDOUT LINE: $line');
    }, onError: (e) {
      print('STDOUT ERROR: $e');
    }, onDone: () {
      print('STDOUT DONE');
    });

    process.stderr
        .transform(systemEncoding.decoder)
        .listen((data) {
      print('STDERR DATA: $data');
    });

    final exitCode = await process.exitCode;
    print('Process exited with code: $exitCode');
  } catch (e, stack) {
    print('EXCEPTION CAUGHT: $e');
    print(stack);
  }
}
