import 'package:flutter/foundation.dart';

import '../data/counter_repository.dart';

final class CounterController extends ChangeNotifier {
  CounterController(this._repository);

  final CounterRepository _repository;

  int get value => _repository.value;

  void increment() {
    _repository.increment();
    notifyListeners();
  }
}
