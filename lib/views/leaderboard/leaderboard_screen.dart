import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/viewmodels/leaderboard_view_model.dart';
import 'package:quiz_arena/views/leaderboard/leaderboard_ranking_screen.dart';
import 'package:quiz_arena/views/widgets/responsive.dart';
import 'package:quiz_arena/views/widgets/theme_toggle_button.dart';
import 'package:quiz_arena/views/widgets/voice_command_button.dart';

/// Global and weekly rankings.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late final LeaderboardViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = LeaderboardViewModel(context.read<LeaderboardRepository>())..load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Leaderboard'),
          actions: const [VoiceCommandButton(), ThemeToggleButton()],
          bottom: const TabBar(tabs: [Tab(text: 'Global'), Tab(text: 'This week')]),
        ),
        body: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) => TabBarView(
            children: [_ranking(context, _vm.global), _ranking(context, _vm.weekly)],
          ),
        ),
      ),
    );
  }

  Widget _ranking(BuildContext context, Ranking? ranking) {
    if (ranking == null) return const Center(child: CircularProgressIndicator());
    if (ranking.entries.isEmpty) {
      return const EmptyState(
        icon: Icons.emoji_events,
        title: 'No scores yet',
        message: 'Top players and their scores will appear here.',
      );
    }
    return RefreshIndicator(
      onRefresh: _vm.load,
      child: Column(
        children: [
          if (!ranking.online)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text('Offline: games played on this device',
                  style: context.text.bodySmall),
            ),
          Expanded(child: LeaderboardRankingView(ranking: ranking.entries)),
        ],
      ),
    );
  }
}
