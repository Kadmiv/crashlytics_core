import 'package:dio/dio.dart';

/// Sanitizes stack traces, removing noisy Dio internals and framework wrappers.
class StackTraceSanitizer {
  const StackTraceSanitizer._();

  static StackTrace sanitize(dynamic exception, StackTrace? stack) {
    if (stack == null) return StackTrace.current;

    final stackTraceString = stack.toString();
    if (exception is DioException && stackTraceString.contains('RequestOptions')) {
      final stackTraceLines = stackTraceString.split('\n');
      final cleaned = stackTraceLines.skip(3).join('\n');
      return StackTrace.fromString(cleaned);
    }

    return stack;
  }
}
