import 'package:uuid/uuid.dart';

/// Abstraction for generating unique entity IDs (testable & offline-safe).
abstract interface class IdGenerator {
  String nextId();
}

final class UuidV4Generator implements IdGenerator {
  UuidV4Generator([Uuid? uuid]) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  @override
  String nextId() => _uuid.v4();
}
