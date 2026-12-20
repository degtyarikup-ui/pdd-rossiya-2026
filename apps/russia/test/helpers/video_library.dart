import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/data/services/question_video_cache.dart';
import 'package:pdd_app/data/services/question_video_library.dart';
import 'package:pdd_app/data/sources/question_video_hints.dart';

const questionId = '340eda677b699654d088c6951e2b884c';
const movieUri = 'http://127.0.0.1:9999/fixture/intersection.mp4';
QuestionVideoHint lesson(bool premium) => QuestionVideoHint.parse(
  {
    'questionId': questionId,
    'contentRevision': 'v',
    'format': 'packed-v1',
    'bytes': 2707904,
    'startupBytes': 524288,
    'sha256': 'a' * 64,
    'captions': [],
  },
  {questionId: 'v'},
  premium: premium,
)!;

class VideoCacheFixture extends Fake implements QuestionVideoCache {
  final selected = <String>[];
  @override
  void focus(QuestionVideoHint? clip) {}
  @override
  void select(Iterable<QuestionVideoHint> clips) {
    selected
      ..clear()
      ..addAll(clips.map((c) => c.id));
  }

  @override
  Future<Uri> source(QuestionVideoHint clip) async => Uri.parse(movieUri);
}

class VideoLibraryFixture implements QuestionVideoLibrary {
  VideoLibraryFixture(this.premium, {this.published = true});
  final bool premium;
  bool published;
  final calls = <List<String>>[];
  @override
  late final VideoCacheFixture? cache = premium ? VideoCacheFixture() : null;
  @override
  Future<List<QuestionVideoHint>> lookup(List<String> ids) async {
    calls.add(ids);
    return [if (published && ids.contains(questionId)) lesson(premium)];
  }

  @override
  void dispose() {}
}

QuestionVideoLibrary? openVideoFixture({
  required String category,
  required bool premium,
  required String? owner,
  required bool Function() authorized,
  required void Function() denied,
}) => VideoLibraryFixture(premium);
