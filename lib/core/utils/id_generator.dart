import 'package:uuid/uuid.dart';

/// Generates UUID v4 identifiers for all entity primary keys.
class IdGenerator {
  const IdGenerator._();

  static const Uuid _uuid = Uuid();

  static String newId() => _uuid.v4();
}

/// UTC epoch-millisecond timestamps used by every table.
class AppClock {
  const AppClock._();

  static int nowMs() => DateTime.now().toUtc().millisecondsSinceEpoch;
}
