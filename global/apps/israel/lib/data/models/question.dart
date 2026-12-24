class Question {
  final String id;
  final String question;
  final List<Answer> answers;
  final String? comment;
  final List<String> pddPoints;
  final String? image;
  final List<String> topic;
  final String? topicId;
  final int ticketNumber;
  final int questionNumber;

  Question({
    required this.id,
    required this.question,
    required this.answers,
    this.comment,
    this.pddPoints = const [],
    this.image,
    this.topic = const [],
    this.topicId,
    this.ticketNumber = 0,
    this.questionNumber = 0,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: (json['variantId'] ?? json['id'])?.toString() ?? '',
      question: json['question']?.toString() ?? '',
      answers:
          (json['answers'] as List<dynamic>?)
              ?.map(
                (a) => Answer.fromJson(
                  a is Map ? Map<String, dynamic>.from(a) : <String, dynamic>{},
                ),
              )
              .toList() ??
          [],
      comment: json['comment'] as String?,
      pddPoints:
          (json['pddPoints'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      image: json['image'] as String?,
      topicId: json['topicId'] as String?,
      topic:
          (json['topic'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      ticketNumber: (json['ticketNumber'] as num?)?.toInt() ?? 0,
      questionNumber: (json['questionNumber'] as num?)?.toInt() ?? 0,
    );
  }

  /// Словарь в том виде, в каком вопросы принимает [TrainingScreen].
  ///
  /// Экраны билетов/тем/ошибок собирают такой же словарь у себя вручную —
  /// это исторический дубль. Новый код должен пользоваться этим методом,
  /// чтобы набор полей не разъезжался.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question': question,
      'answers': answers
          .map((a) => {'text': a.text, 'correct': a.isCorrect})
          .toList(),
      'comment': comment ?? '',
      'pddPoints': pddPoints,
      'image': image,
      'topic': topic,
      if (topicId != null) 'topicId': topicId,
      'ticketNumber': ticketNumber,
      'questionNumber': questionNumber,
    };
  }

  int get correctAnswerIndex {
    for (int i = 0; i < answers.length; i++) {
      if (answers[i].isCorrect) return i;
    }
    return 0;
  }

  bool hasImage() => image != null && image!.isNotEmpty && image != 'no_image';
}

class Answer {
  final String text;
  final bool isCorrect;

  const Answer({required this.text, required this.isCorrect});

  factory Answer.fromJson(Map<String, dynamic> json) {
    return Answer(
      text: json['text'] as String? ?? json['answer_text'] as String? ?? '',
      isCorrect:
          json['correct'] as bool? ?? json['is_correct'] as bool? ?? false,
    );
  }
}
