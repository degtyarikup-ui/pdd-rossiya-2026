import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pdd_app/data/services/question_video_api.dart';
import 'package:pdd_app/data/services/question_video_cache.dart';
import 'package:pdd_app/data/sources/question_video_hints.dart';

/// One lookup and download queue per open training session.
abstract interface class QuestionVideoLibrary {
  QuestionVideoCache? get cache;
  Future<List<QuestionVideoHint>> lookup(List<String> ids);
  void dispose();
}

typedef OpenVideoLibrary =
    QuestionVideoLibrary? Function({
      required String category,
      required bool premium,
      required String? owner,
      required bool Function() authorized,
      required void Function() denied,
    });

QuestionVideoLibrary? openVideoLibrary({
  required String category,
  required bool premium,
  required String? owner,
  required bool Function() authorized,
  required void Function() denied,
}) {
  if (category != 'ab' || premium && (owner == null || !authorized())) {
    return null;
  }
  final api = QuestionVideoApi(category, authorized, denied);
  return _RemoteLibrary(
    api,
    premium
        ? QuestionVideoCache(
            owner: owner!,
            fetch: api.fetch,
            authorized: authorized,
          )
        : null,
  );
}

class _RemoteLibrary implements QuestionVideoLibrary {
  _RemoteLibrary(this.api, this.cache);
  final QuestionVideoApi api;
  @override
  final QuestionVideoCache? cache;
  static Future<Map<String, dynamic>>? _index;
  static Future<Map<String, dynamic>> _versions() async =>
      jsonDecode(
            await rootBundle.loadString(
              '${QuestionVideoHint.directory}/ab.index.json',
            ),
          )
          as Map<String, dynamic>;

  @override
  Future<List<QuestionVideoHint>> lookup(List<String> ids) async {
    final versions = await (_index ??= _versions());
    final known = ids.where(versions.containsKey).toList();
    if (known.isEmpty) return const [];
    return api.lookup(known, versions, premium: cache != null);
  }

  @override
  void dispose() {
    api.dispose();
    cache?.dispose();
  }
}
