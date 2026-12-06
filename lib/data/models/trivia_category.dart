/// A quiz category (id is the Open Trivia DB id; null for built-in names).
class TriviaCategory {
  final int? id;
  final String name;
  const TriviaCategory({this.id, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
  factory TriviaCategory.fromJson(Map<String, dynamic> j) =>
      TriviaCategory(id: j['id'] as int?, name: j['name'] as String);
}
