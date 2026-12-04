import 'dart:math';

import 'package:dio/dio.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';

/// Executes network calls with exponential backoff, jitter, and HTTP 429
/// `Retry-After` cooldown protection so rate-limited providers fail quietly
/// without hammering upstream endpoints.
class RateLimitBackoffExecutor {
  RateLimitBackoffExecutor({
    this.maxAttempts = 3,
    this.baseDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 10),
    this.rateLimitCooldown = const Duration(minutes: 5),
    Future<void> Function(Duration delay)? sleep,
    DateTime Function()? nowProvider,
    Random? random,
  })  : _sleep = sleep ?? Future<void>.delayed,
        _now = nowProvider ?? (() => DateTime.now().toUtc()),
        _random = random ?? Random();

  final int maxAttempts;
  final Duration baseDelay;
  final Duration maxDelay;
  final Duration rateLimitCooldown;
  final Future<void> Function(Duration delay) _sleep;
  final DateTime Function() _now;
  final Random _random;

  DateTime? _cooldownUntil;

  bool get isCoolingDown {
    final until = _cooldownUntil;
    return until != null && _now().isBefore(until);
  }

  DateTime? get cooldownUntil => _cooldownUntil;

  Future<Result<T, NetworkFailure>> run<T>(
    Future<T> Function() request,
  ) async {
    if (isCoolingDown) {
      return Err(
        NetworkFailure(
          'Provider in rate-limit cooldown until $_cooldownUntil',
          statusCode: 429,
          isRateLimited: true,
        ),
      );
    }

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final data = await request();
        return Success(data);
      } on DioException catch (e) {
        final statusCode = e.response?.statusCode;
        final isRateLimit = statusCode == 429;
        final isRetryable = isRateLimit ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout ||
            e.type == DioExceptionType.connectionError ||
            (statusCode != null && statusCode >= 500);

        if (!isRetryable || attempt == maxAttempts) {
          if (isRateLimit) {
            final retryAfter = _parseRetryAfter(e.response?.headers);
            _cooldownUntil = _now().add(retryAfter ?? rateLimitCooldown);
          }
          return Err(
            NetworkFailure(
              e.message ?? 'Network request failed (HTTP $statusCode)',
              statusCode: statusCode,
              isRateLimited: isRateLimit,
              cause: e,
            ),
          );
        }

        final retryAfter =
            isRateLimit ? _parseRetryAfter(e.response?.headers) : null;
        final delay = retryAfter ?? _computeBackoffDelay(attempt);
        await _sleep(delay);
      } catch (e) {
        return Err(
          NetworkFailure('Unexpected HTTP error: $e', cause: e),
        );
      }
    }

    return const Err(NetworkFailure('Exhausted retry attempts'));
  }

  Duration _computeBackoffDelay(int attempt) {
    final expMs = baseDelay.inMilliseconds * pow(2, attempt - 1).toInt();
    final jitterMs = _random.nextInt(250);
    final totalMs = min(expMs + jitterMs, maxDelay.inMilliseconds);
    return Duration(milliseconds: totalMs);
  }

  Duration? _parseRetryAfter(Headers? headers) {
    final raw = headers?.value('retry-after');
    if (raw == null) return null;
    final seconds = int.tryParse(raw.trim());
    if (seconds == null || seconds <= 0) return null;
    return Duration(seconds: min(seconds, 60));
  }
}
