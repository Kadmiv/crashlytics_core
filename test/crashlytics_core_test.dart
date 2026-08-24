import 'package:core/export.dart';
import 'package:crashlytics_core/crashlytics_core.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class MockErrorsReporter extends ErrorsReporter {
  dynamic lastException;
  StackTrace? lastStack;
  dynamic lastReason;
  bool lastFatal = false;
  final Map<String, Object> customKeys = {};
  String? userId;
  final List<String> logs = [];

  @override
  Future<void> reportError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool fatal = false,
  }) async {
    lastException = exception;
    lastStack = stack;
    lastReason = reason;
    lastFatal = fatal;
  }

  @override
  Future<void> setCustomKey(String key, Object value) async {
    customKeys[key] = value;
  }

  @override
  Future<void> setUserId(String id) async {
    userId = id;
  }

  @override
  Future<void> log(String message) async {
    logs.add(message);
  }
}

void main() {
  group('StackTraceSanitizer', () {
    test('sanitizes DioException stack traces', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/api/v1/cards'),
      );
      final rawStack = StackTrace.fromString('line0\nline1\nline2\nRequestOptions\nline4');
      final sanitized = StackTraceSanitizer.sanitize(dioException, rawStack);

      expect(sanitized.toString(), equals('RequestOptions\nline4'));
    });

    test('leaves regular stack traces unchanged', () {
      final exception = Exception('General failure');
      final rawStack = StackTrace.fromString('line0\nline1\nline2');
      final sanitized = StackTraceSanitizer.sanitize(exception, rawStack);

      expect(sanitized.toString(), equals(rawStack.toString()));
    });
  });

  group('CompositeErrorsReporter', () {
    late MockErrorsReporter r1;
    late MockErrorsReporter r2;
    late CompositeErrorsReporter composite;

    setUp(() {
      r1 = MockErrorsReporter();
      r2 = MockErrorsReporter();
      composite = CompositeErrorsReporter([r1, r2]);
    });

    test('dispatches reportError to all child reporters', () async {
      final exception = Exception('DB Error');
      final stack = StackTrace.current;
      await composite.reportError(exception, stack, reason: 'Database sync', fatal: true);

      expect(r1.lastException, equals(exception));
      expect(r1.lastReason, equals('Database sync'));
      expect(r1.lastFatal, isTrue);

      expect(r2.lastException, equals(exception));
      expect(r2.lastReason, equals('Database sync'));
      expect(r2.lastFatal, isTrue);
    });

    test('dispatches setCustomKey, setUserId, and log to all child reporters', () async {
      await composite.setCustomKey('env', 'production');
      await composite.setUserId('user_999');
      await composite.log('Checkpoint reached');

      expect(r1.customKeys['env'], equals('production'));
      expect(r1.userId, equals('user_999'));
      expect(r1.logs, contains('Checkpoint reached'));

      expect(r2.customKeys['env'], equals('production'));
      expect(r2.userId, equals('user_999'));
      expect(r2.logs, contains('Checkpoint reached'));
    });
  });

  group('NoopErrorsReporter & ConsoleErrorsReporter', () {
    test('NoopErrorsReporter executes without exceptions', () async {
      const noop = NoopErrorsReporter();
      await noop.reportError(Exception('test'), StackTrace.current);
      await noop.setCustomKey('k', 'v');
      await noop.setUserId('u');
      await noop.log('log');
    });

    test('ConsoleErrorsReporter logs without exceptions', () async {
      logger = TalkerAppLogger(Talker());
      final console = ConsoleErrorsReporter();
      await console.reportError(Exception('test'), StackTrace.current);
      await console.setCustomKey('k', 'v');
      await console.setUserId('u');
      await console.log('log');
    });
  });
}
