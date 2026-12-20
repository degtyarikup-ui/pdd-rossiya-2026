typedef LessonCue = ({int start, int end, String text});

/// IDs include the variant suffix from Question.fromJson. The theme is
/// deliberately absent from both the media key and the lookup key.
class QuestionVideoHint {
  const QuestionVideoHint._(
    this.id, {
    this.digest,
    this.bytes = 0,
    this.startupBytes = 0,
    this.cues = const [],
  });
  final String id;
  final String? digest;
  final int bytes, startupBytes;
  final List<LessonCue> cues;

  static const directory = 'assets/videos/question_hints';
  static QuestionVideoHint? parse(
    Map<String, dynamic> row,
    Map<String, dynamic> revisions, {
    required bool premium,
  }) {
    final id = row['questionId'];
    if (id is! String ||
        revisions[id] == null ||
        revisions[id] != row['contentRevision']) {
      return null;
    }
    if (!premium) return QuestionVideoHint._(id);
    final sha = row['sha256'],
        bytes = row['bytes'],
        start = row['startupBytes'];
    final lines = row['captions'];
    if (row['format'] != 'packed-v1' ||
        sha is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(sha) ||
        bytes is! int ||
        bytes < 1024 ||
        bytes > 12000000 ||
        start is! int ||
        start <= 0 ||
        start > bytes ||
        lines is! List ||
        lines.length > 120) {
      return null;
    }
    final cues = <LessonCue>[];
    for (final line in lines) {
      if (line is! Map) return null;
      final a = line['start'], b = line['end'], text = line['text'];
      if (a is! int ||
          b is! int ||
          text is! String ||
          text.length > 200 ||
          a < 0 ||
          a >= b ||
          (cues.isNotEmpty && cues.last.end > a)) {
        return null;
      }
      cues.add((start: a, end: b, text: text));
    }
    return QuestionVideoHint._(
      id,
      digest: sha,
      bytes: bytes,
      startupBytes: start,
      cues: cues,
    );
  }
}

/// Small tickets wrap around, including the questions before a resumed
/// position. Marathons only look forward and never request all 800 videos.
List<String> lessonWindow(int count, int index, String Function(int) idAt) {
  if (index < 0 || index >= count) return const [];
  return <String>{
    for (
      int i = 0;
      i < 20 && i < count && (count <= 20 || index + i < count);
      i++
    )
      idAt((index + i) % count),
  }.where((id) => id.isNotEmpty).toList(growable: false);
}
