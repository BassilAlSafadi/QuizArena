const _fillers = {
  'option', 'answer', 'letter', 'choice', 'is', 'the', 'its', 'it',
  'i', 'say', 'pick', 'choose', 'select', 'my', 'number',
};

// Speech recognition often hears letters as words.
const _letterWords = <String, int>{
  'a': 0, 'ay': 0, 'eh': 0, 'alpha': 0,
  'b': 1, 'be': 1, 'bee': 1, 'bravo': 1,
  'c': 2, 'see': 2, 'sea': 2, 'charlie': 2,
  'd': 3, 'dee': 3, 'delta': 3,
};

String _normalize(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

/// Returns 0-3 for the chosen option, or null if nothing matched.
int? parseVoiceAnswer(String transcript, List<String> options) {
  final spoken = _normalize(transcript);
  if (spoken.isEmpty || options.length != 4) return null;
  final opts = options.map(_normalize).toList();

  // 1. The exact answer text.
  final exact = opts.indexOf(spoken);
  if (exact != -1) return exact;

  // 2. A letter: "A", "option B", "the answer is D".
  final rest = spoken.split(' ').where((w) => !_fillers.contains(w)).toList();
  if (rest.length == 1 && _letterWords.containsKey(rest.first)) {
    return _letterWords[rest.first];
  }

  // 3. A sentence containing one option's text: "I think it is Madrid".
  final padded = ' $spoken ';
  final contained = [
    for (var i = 0; i < 4; i++)
      if (opts[i].isNotEmpty && padded.contains(' ${opts[i]} ')) i,
  ];
  if (contained.isNotEmpty) {
    contained.sort((a, b) => opts[b].length.compareTo(opts[a].length));
    return contained.first;
  }

  // 4. Part of one option, only if it points to a single option.
  if (spoken.length >= 4) {
    final partial = [
      for (var i = 0; i < 4; i++)
        if (opts[i].contains(spoken)) i,
    ];
    if (partial.length == 1) return partial.first;
  }
  return null;
}