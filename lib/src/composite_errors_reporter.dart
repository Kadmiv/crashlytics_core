import 'package:core/utils/errors_reporter.dart';
import 'package:core_utils/export.dart';

/// Reports errors to multiple underlying [ErrorsReporter] implementations in parallel.
class CompositeErrorsReporter extends ErrorsReporter {
  CompositeErrorsReporter(this._reporters);

  final List<ErrorsReporter> _reporters;

  @override
  Future<void> reportError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool fatal = false,
  }) async {
    await Future.wait(
      _reporters.map(
        (reporter) => reporter.reportError(
          exception,
          stack,
          reason: reason,
          information: information,
          fatal: fatal,
        ),
      ),
    );
  }

  @override
  Future<void> setCustomKey(String key, Object value) async {
    await Future.wait(
      _reporters.map((reporter) => reporter.setCustomKey(key, value)),
    );
  }

  @override
  Future<void> setUserId(String userId) async {
    await Future.wait(
      _reporters.map((reporter) => reporter.setUserId(userId)),
    );
  }

  @override
  Future<void> log(String message) async {
    await Future.wait(
      _reporters.map((reporter) => reporter.log(message)),
    );
  }
}

/// Simple console and logger error reporter for debug / offline usage.
class ConsoleErrorsReporter extends ErrorsReporter {
  ConsoleErrorsReporter({AppLogger? appLogger}) : _logger = appLogger ?? logger;

  final AppLogger _logger;

  @override
  Future<void> reportError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool fatal = false,
  }) async {
    _logger.e(
      reason ?? exception,
      error: exception,
      stackTrace: stack,
    );
  }

  @override
  Future<void> setCustomKey(String key, Object value) async {
    _logger.d('ConsoleErrorsReporter: Key "$key" = "$value"');
  }

  @override
  Future<void> setUserId(String userId) async {
    _logger.d('ConsoleErrorsReporter: User ID set to "$userId"');
  }

  @override
  Future<void> log(String message) async {
    _logger.i('ConsoleErrorsReporter: $message');
  }
}

/// No-op errors reporter for testing or disabled analytics environments.
class NoopErrorsReporter extends ErrorsReporter {
  const NoopErrorsReporter();

  @override
  Future<void> reportError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool fatal = false,
  }) async {}

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  Future<void> setUserId(String userId) async {}

  @override
  Future<void> log(String message) async {}
}
