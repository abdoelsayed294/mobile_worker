import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

class HashSearchEngine {
  final List<Isolate> _isolates = [];
  final List<ReceivePort> _ports = [];
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  Completer<String?>? _completion;
  bool _cancelled = false;

  Future<String?> search({
    required int from,
    required int to,
    required int passwordLength,
    required String charset,
    required String targetHash,
    required int cores,
    required void Function(int checked) onProgress,
  }) async {
    await cancel();
    _cancelled = false;
    _completion = Completer<String?>();

    final count = (to - from).clamp(0, cores).toInt();
    if (count == 0) return null;
    var next = from;
    final range = to - from;
    final base = range ~/ count;
    final extra = range % count;
    var completed = 0;
    final isolateProgress = <int, int>{};

    for (var i = 0; i < count; i++) {
      if (_cancelled) return null;
      final size = base + (i < extra ? 1 : 0);
      final start = next;
      final end = start + size;
      next = end;

      final receivePort = ReceivePort();
      _ports.add(receivePort);
      final isolate = await Isolate.spawn<List<dynamic>>(
        _hashSearchIsolate,
        [
          receivePort.sendPort,
          start,
          end,
          passwordLength,
          charset,
          targetHash.toLowerCase(),
          i,
        ],
        errorsAreFatal: true,
      );
      if (_cancelled) {
        isolate.kill(priority: Isolate.immediate);
        receivePort.close();
        return null;
      }
      _isolates.add(isolate);

      final subscription = receivePort.listen((dynamic event) {
        if (event is! Map) return;
        switch (event['type']) {
          case 'progress':
            isolateProgress[event['isolateId'] as int] = event['checked'] as int;
            onProgress(isolateProgress.values.fold<int>(0, (sum, value) => sum + value));
            break;
          case 'found':
            if (!_completion!.isCompleted) {
              _completion!.complete(event['password'] as String);
              _stopIsolates();
            }
            break;
          case 'done':
            completed++;
            if (completed == count && !_completion!.isCompleted) {
              _completion!.complete(null);
              _stopIsolates();
            }
            break;
        }
      });
      _subscriptions.add(subscription);
    }

    return _completion!.future;
  }

  Future<void> cancel() async {
    _cancelled = true;
    if (_completion != null && !_completion!.isCompleted) {
      _completion!.complete(null);
    }
    _stopIsolates();
  }

  void _stopIsolates() {
    for (final isolate in _isolates) {
      isolate.kill(priority: Isolate.immediate);
    }
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    for (final port in _ports) {
      port.close();
    }
    _isolates.clear();
    _subscriptions.clear();
    _ports.clear();
  }
}

Future<void> _hashSearchIsolate(List<dynamic> args) async {
  final mainPort = args[0] as SendPort;
  final from = args[1] as int;
  final to = args[2] as int;
  final passwordLength = args[3] as int;
  final charset = args[4] as String;
  final targetHash = args[5] as String;
  final isolateId = args[6] as int;
  const batchSize = 4096;
  // Let the parent spawn every CPU isolate before the first candidate is checked.
  await Future<void>.delayed(const Duration(milliseconds: 100));

  var checked = 0;
  for (var batchStart = from; batchStart < to; batchStart += batchSize) {
    final batchEnd = (batchStart + batchSize < to) ? batchStart + batchSize : to;
    for (var index = batchStart; index < batchEnd; index++) {
      final candidate = _indexToString(index, passwordLength, charset);
      final digest = sha256.convert(utf8.encode(candidate)).toString();
      checked++;
      if (digest == targetHash) {
        mainPort.send({'type': 'found', 'password': candidate});
        return;
      }
    }
    mainPort.send({'type': 'progress', 'isolateId': isolateId, 'checked': checked});
    await Future<void>.delayed(Duration.zero);
  }
  mainPort.send({'type': 'done'});
}

String _indexToString(int index, int length, String charset) {
  final chars = List<String>.filled(length, charset[0]);
  for (var i = length - 1; i >= 0; i--) {
    chars[i] = charset[index % charset.length];
    index ~/= charset.length;
  }
  return chars.join();
}
