import 'package:zhaoxi_worklog/data/work_log_store.dart';

class MemoryWorkLogStore implements WorkLogStore {
  MemoryWorkLogStore([this.value]);

  String? value;
  bool failReads = false;
  bool failWrites = false;
  int writes = 0;

  @override
  Future<String?> read() async {
    if (failReads) throw StateError('simulated read failure');
    return value;
  }

  @override
  Future<void> write(String value) async {
    if (failWrites) throw StateError('simulated write failure');
    this.value = value;
    writes++;
  }
}

class MutableClock {
  MutableClock(this.value);

  DateTime value;

  DateTime call() => value;

  void advance(Duration duration) {
    value = value.add(duration);
  }
}
