import 'dart:async';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// Lightweight HTTP helper applying timeouts, User-Agent, and optional GitHub PAT.
class HttpClientFactory {
  HttpClientFactory({
    http.Client? client,
    this.timeout = ApiConfig.requestTimeout,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  Future<http.Response> get(
    Uri uri, {
    String? githubToken,
    Map<String, String>? extraHeaders,
  }) async {
    final headers = <String, String>{
      'User-Agent': ApiConfig.userAgent,
      'Accept': 'application/json, text/plain, */*',
      if (extraHeaders != null) ...extraHeaders,
    };

    if (githubToken != null &&
        githubToken.trim().isNotEmpty &&
        uri.host.contains('github.com')) {
      headers['Authorization'] = 'Bearer ${githubToken.trim()}';
    }

    return _client.get(uri, headers: headers).timeout(timeout);
  }

  void close() => _client.close();
}
