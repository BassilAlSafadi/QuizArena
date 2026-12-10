String? passwordRequirementError(String password) {
  if (password.length < 8) {
    return 'Password must be at least 8 characters';
  }
  if (!RegExp(r'[A-Z]').hasMatch(password)) {
    return 'Password must contain a capital letter';
  }
  if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\/;`~]').hasMatch(password)) {
    return 'Password must contain a special character';
  }
  return null;
}

String? nicknameError(String input) {
  final n = input.trim();
  if (n.length < 3) return 'Nickname must be at least 3 characters';
  if (n.length > 15) return 'Nickname must be at most 15 characters';
  return null;
}

/// [isTaken] asks the backend (e.g. Firestore) if the nickname already exists.
/// Store and check nicknames in lowercase so "Ali" and "ali" count as the same.
Future<String?> uniqueNicknameError(
    String input,
    Future<bool> Function(String nickname) isTaken,
    ) async {
  final basic = nicknameError(input);
  if (basic != null) return basic;
  final taken = await isTaken(input.trim().toLowerCase());
  return taken ? 'This nickname is already taken' : null;
}

String? questionCountError(int? count) {
  if (count == null || count < 5 || count > 50) {
    return 'Choose between 5 and 50 questions';
  }
  return null;
}

String? passAndPlayNamesError(List<String> names) {
  final trimmed = names.map((n) => n.trim()).toList();
  if (trimmed.length < 2 || trimmed.length > 4) {
    return 'Pass & Play needs 2 to 4 players';
  }
  if (trimmed.any((n) => n.isEmpty)) return 'Please enter all player names';
  final unique = trimmed.map((n) => n.toLowerCase()).toSet();
  if (unique.length != trimmed.length) return 'Player names must be unique';
  return null;
}

String? customQuestionError({
  required String question,
  required List<String> options,
  required int? correctIndex,
}) {
  if (question.trim().isEmpty) return 'Question text is required';
  if (options.length != 4) return 'A question needs exactly 4 options';
  final cleaned = options.map((o) => o.trim()).toList();
  if (cleaned.any((o) => o.isEmpty)) return 'All 4 options must be filled in';
  if (cleaned.map((o) => o.toLowerCase()).toSet().length != 4) {
    return 'The 4 options must be different';
  }
  if (correctIndex == null || correctIndex < 0 || correctIndex > 3) {
    return 'Mark exactly one correct answer';
  }
  return null;
}