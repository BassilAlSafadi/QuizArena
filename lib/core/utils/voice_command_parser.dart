/// Spoken commands understood on the main screens.
enum VoiceCommand {
  home,
  game,
  leaderboard,
  results,
  profile,
  solo,
  passAndPlay,
  daily,
  challenges,
  packs,
  startGame,
  darkMode,
  lightMode,
  back,
}

// Checked in this order, so "daily challenge" wins over "challenge" and
// "start game" wins over "game".
const _phrases = <VoiceCommand, List<String>>{
  VoiceCommand.startGame: ['start game', 'start the game', 'start quiz', 'start'],
  VoiceCommand.daily: ['daily challenge', 'daily'],
  VoiceCommand.passAndPlay: ['pass and play', 'pass play', 'multiplayer'],
  VoiceCommand.challenges: ['challenge a friend', 'challenges', 'challenge'],
  VoiceCommand.packs: ['question packs', 'custom pack', 'packs', 'pack'],
  VoiceCommand.solo: ['solo', 'single player'],
  VoiceCommand.leaderboard: ['leaderboard', 'leader board', 'ranking', 'rankings'],
  VoiceCommand.results: ['results', 'history'],
  VoiceCommand.profile: ['profile', 'settings'],
  VoiceCommand.darkMode: ['dark mode', 'dark theme'],
  VoiceCommand.lightMode: ['light mode', 'light theme', 'bright mode'],
  VoiceCommand.home: ['home', 'main menu'],
  VoiceCommand.back: ['go back', 'back'],
  VoiceCommand.game: ['games', 'game', 'play'],
};

/// Returns the command contained in [transcript], or null.
VoiceCommand? parseVoiceCommand(String transcript) {
  final spoken =
      ' ${transcript.toLowerCase().replaceAll('&', 'and').replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim()} ';
  for (final entry in _phrases.entries) {
    for (final phrase in entry.value) {
      if (spoken.contains(' $phrase ')) return entry.key;
    }
  }
  return null;
}
