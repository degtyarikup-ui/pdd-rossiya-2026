import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/sources/question_video_hints.dart';

/// Only our configured API receives credentials. A catalog entry can name
/// a digest, never a URL or an alternate origin.
class QuestionVideoApi {
  QuestionVideoApi(this.category, this.authorized, this.denied);
  final String category;
  final bool Function() authorized;
  final void Function() denied;
  final _index = HttpClient()..connectionTimeout = const Duration(seconds: 4);
  bool _disposed = false;

  void dispose() {
    _disposed = true;
    _index.close(force: true);
  }

  // Resume a dropped transfer at the same VPS. The general-purpose
  // Worker has no media origin, so never forward video requests there.
  Iterable<String> get _attempts sync* {
    final host = BackendConfig.questionVideoUrl;
    if (host.startsWith('https://')) {
      yield host;
      yield host;
    }
  }

  Future<HttpClientResponse> _request(
    HttpClient client,
    String host,
    String path, {
    Map<String, Object>? body,
    int offset = 0,
    required bool premium,
  }) async {
    final request = await client.openUrl(
      body == null ? 'GET' : 'POST',
      Uri.parse('$host/api/question-videos/$path'),
    );
    if (_disposed || (premium && !authorized())) {
      request.abort();
      throw StateError('Session ended');
    }
    request.followRedirects = false;
    request.headers.set('Accept-Encoding', 'identity');
    if (premium) {
      final session = AuthService.instance.serverHeaders['authorization'];
      if (session != null) request.headers.set('authorization', session);
    }
    if (offset > 0) request.headers.set('Range', 'bytes=$offset-');
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.add(utf8.encode(jsonEncode(body)));
    }
    final response = await request.close().timeout(const Duration(seconds: 9));
    if (premium && (response.statusCode == 401 || response.statusCode == 403)) {
      if (!_disposed && authorized()) denied();
      throw StateError('Permission denied');
    }
    return response;
  }

  Future<List<QuestionVideoHint>> lookup(
    List<String> ids,
    Map<String, dynamic> versions, {
    required bool premium,
  }) async {
    for (final host in _attempts) {
      if (_disposed || (premium && !authorized())) break;
      try {
        final res = await _request(
          _index,
          host,
          'session',
          body: {'category': category, 'ids': ids, 'preview': !premium},
          premium: premium,
        );
        if (res.statusCode != 200) {
          await res.drain<void>().timeout(const Duration(seconds: 3));
          continue;
        }
        final bytes = BytesBuilder(copy: false);
        await for (final part in res.timeout(const Duration(seconds: 5))) {
          bytes.add(part);
          if (bytes.length > 1000000) {
            throw const FormatException('Oversized lesson index');
          }
        }
        final data = jsonDecode(utf8.decode(bytes.takeBytes())) as Map;
        final result = <QuestionVideoHint>[];
        for (final row in data['lessons'] as List) {
          if (row is! Map<String, dynamic> ||
              !ids.contains(row['questionId'])) {
            continue;
          }
          final clip = QuestionVideoHint.parse(row, versions, premium: premium);
          if (clip != null) result.add(clip);
        }
        return result;
      } on Object {
        /* Retry once if the connection was interrupted. */
      }
    }
    throw const HttpException('Lesson index unavailable');
  }

  Stream<List<int>> fetch(
    QuestionVideoHint clip,
    int offset,
    HttpClient client,
  ) async* {
    for (final host in _attempts) {
      if (_disposed || !authorized()) break;
      try {
        final response = await _request(
          client,
          host,
          '$category/${clip.digest}',
          offset: offset,
          premium: true,
        );
        if (response.statusCode != (offset == 0 ? 200 : 206) ||
            response.headers.contentType?.mimeType != 'video/mp4' ||
            (response.contentLength != -1 &&
                response.contentLength != clip.bytes - offset) ||
            (offset > 0 &&
                response.headers.value('Content-Range') !=
                    'bytes $offset-${clip.bytes - 1}/${clip.bytes}')) {
          await response.drain<void>().timeout(const Duration(seconds: 2));
          continue;
        }
        await for (final chunk in response.timeout(
          const Duration(seconds: 5),
        )) {
          if (_disposed || !authorized()) return;
          offset += chunk.length;
          yield chunk;
        }
        if (offset == clip.bytes) return;
      } on Object {
        /* A dropped connection resumes at the next byte. */
      }
    }
    throw const HttpException('Lesson unavailable');
  }
}
