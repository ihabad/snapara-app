abstract interface class CounterRepository {
  int get value;

  void increment();
}

/// Keeps the developer counter's original page-scoped lifetime.
final class InMemoryCounterRepository implements CounterRepository {
  int _value = 0;

  @override
  int get value => _value;

  @override
  void increment() => _value++;
}
