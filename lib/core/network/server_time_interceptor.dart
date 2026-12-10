import 'dart:io';

import 'package:dio/dio.dart';

/// Opportunistically extracts server UTC timestamps from HTTP `Date` response
/// headers on existing `market_sync` calls without making extra requests.
class ServerTimeInterceptor extends Interceptor {
  ServerTimeInterceptor(this._onServerTime);

  final void Function(DateTime serverUtc) _onServerTime;

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final dateHeader = response.headers.value('date');
    if (dateHeader != null && dateHeader.isNotEmpty) {
      try {
        final parsed = HttpDate.parse(dateHeader).toUtc();
        _onServerTime(parsed);
      } catch (_) {
        // Ignore unparseable server Date headers cleanly.
      }
    }
    handler.next(response);
  }
}
