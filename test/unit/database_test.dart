import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:quiz_arena/data/local/database/app_database.dart';
import 'package:quiz_arena/data/local/database/cached_questions_dao.dart';
import 'package:quiz_arena/data/local/database/categories_dao.dart';
import 'package:quiz_arena/data/local/database/matches_dao.dart';
import 'package:quiz_arena/data/local/database/pending_scores_dao.dart';
import 'package:quiz_arena/data/local/database/players_dao.dart';
import 'package:quiz_arena/data/local/database/question_packs_dao.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/models/quiz_question.dart';

QuizQuestion q(int n, {int level = 1}) => QuizQuestion(
      question: 'Q$n',
      options: ['a$n', 'b$n', 'c$n', 'd$n'],
      correctAnswerIndex: 0,
      difficultyLevel: level,
    );

MatchRecord match(String id,
        {String player = 'p1', int score = 50, String week = '2026-W49', String? challenge}) =>
    MatchRecord(
      id: id,
      playerId: player,
      playerName: 'Omar',
      mode: 'Solo',
      category: 'History',
      difficulty: 'Easy',
      score: score,
      correct: score ~/ 10,
      total: 10,
      weekId: week,
      challengeId: challenge,
      playedAt: DateTime(2026, 12, 6),
    );

const answer = MatchAnswer(
  question: 'Q1',
  chosenAnswer: 'a1',
  correctAnswer: 'a1',
  isCorrect: true,
  timeTakenMs: 1500,
);

void main() {
  sqfliteFfiInit();
  late AppDatabase db;
  late MatchesDao matches;

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi);
    matches = MatchesDao(db);
  });
  tearDown(() => db.close());

  Future<int> count(String table) async =>
      (await db.db.rawQuery('SELECT COUNT(*) AS n FROM $table')).first['n'] as int;

  group('schema', () {
    test('has every table of Requirement 3', () async {
      final rows = await db.db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'");
      final names = rows.map((r) => r['name']).toSet();
      expect(
        names,
        containsAll([
          'players', 'categories', 'cached_questions', 'question_packs',
          'pack_questions', 'matches', 'match_answers', 'pending_scores',
          'api_cache', 'pending_changes',
        ]),
      );
    });

    test('foreign keys are enforced', () async {
      expect(
        () => db.db.insert('match_answers', {
          'match_id': 'missing', 'position': 0, 'question': 'x',
          'correct_answer': 'y', 'is_correct': 0, 'time_taken_ms': 1,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('upgrading a version 1 file adds the new tables and keeps old data', () async {
      final dir = Directory.systemTemp.createTempSync('qa_db_');
      final path = '${dir.path}/old.db';
      final v1 = await databaseFactoryFfi.openDatabase(path,
          options: OpenDatabaseOptions(
              version: 1,
              onCreate: (d, _) async {
                await d.execute(
                    'CREATE TABLE api_cache (cache_key TEXT PRIMARY KEY, body TEXT NOT NULL, fetched_at INTEGER NOT NULL)');
                await d.insert('api_cache', {'cache_key': 'k', 'body': 'b', 'fetched_at': 1});
              }));
      await v1.close();

      final upgraded = await AppDatabase.open(path: path, factory: databaseFactoryFfi);
      final tables = (await upgraded.db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'"))
          .map((r) => r['name'])
          .toSet();
      expect(tables, containsAll(['matches', 'pending_scores', 'cached_questions']));
      expect((await upgraded.db.query('api_cache')).single['body'], 'b');
      await upgraded.close();
      dir.deleteSync(recursive: true);
    });
  });

  group('match saving and conflicts', () {
    test('match, answers and upload row are saved together', () async {
      final r = await matches.save(match('m1'), [answer], uploadAs: 'p1');
      expect(r, SaveOutcome.saved);
      expect(await count('matches'), 1);
      expect(await count('match_answers'), 1);
      expect(await count('pending_scores'), 1);
      expect(await count('players'), 1);
      expect((await matches.answersOf('m1')).single.timeTakenMs, 1500);
    });

    test('a retried save with the same id is counted once', () async {
      await matches.save(match('m1'), [answer], uploadAs: 'p1');
      final again = await matches.save(match('m1'), [answer], uploadAs: 'p1');
      expect(again, SaveOutcome.duplicate);
      expect(await count('matches'), 1);
      expect(await count('match_answers'), 1);
      expect(await count('pending_scores'), 1);
    });

    test('only the first attempt of a challenge counts', () async {
      final first = await matches.save(match('m1', score: 80, challenge: 'c1'), [answer]);
      final second = await matches.save(match('m2', score: 100, challenge: 'c1'), [answer]);
      expect(first, SaveOutcome.saved);
      expect(second, SaveOutcome.challengeAlreadyPlayed);
      expect((await matches.history()).single.score, 80);
      // the rejected attempt left nothing behind (transaction)
      expect(await count('match_answers'), 1);
    });

    test('another player can play the same challenge', () async {
      await matches.save(match('m1', challenge: 'c1'), [answer]);
      final other = await matches.save(match('m2', player: 'p2', challenge: 'c1'), [answer]);
      expect(other, SaveOutcome.saved);
    });

    test('best weekly score is the maximum of that week only', () async {
      await matches.save(match('a', score: 40), []);
      await matches.save(match('b', score: 90), []);
      await matches.save(match('c', score: 70), []);
      await matches.save(match('d', score: 100, week: '2026-W50'), []);
      expect(await matches.bestWeeklyScore('p1', '2026-W49'), 90);
      expect(await matches.bestWeeklyScore('p1', '2026-W50'), 100);
      expect(await matches.bestWeeklyScore('p1', '2026-W01'), isNull);
    });

    test('completing an upload removes the queue row and marks the match synced', () async {
      await matches.save(match('m1'), [answer], uploadAs: 'p1');
      final pending = PendingScoresDao(db);
      expect((await pending.all()).single.matchId, 'm1');
      await pending.complete('m1');
      expect(await pending.count(), 0);
      expect((await matches.history()).single.synced, isTrue);
    });

    test('a failing upload is retried a limited number of times', () async {
      await matches.save(match('m1'), [], uploadAs: 'p1');
      final pending = PendingScoresDao(db);
      for (var i = 0; i < PendingScoresDao.maxAttempts; i++) {
        await pending.markFailed('m1', 'offline');
      }
      expect(await pending.all(), isEmpty);
    });

    test('deleting a match removes its answers and queue row (cascade)', () async {
      await matches.save(match('m1'), [answer], uploadAs: 'p1');
      await db.db.delete('matches', where: 'id = ?', whereArgs: ['m1']);
      expect(await count('match_answers'), 0);
      expect(await count('pending_scores'), 0);
    });

    test('stats summarise the history of one player', () async {
      await matches.save(match('a', score: 50), []);
      await matches.save(match('b', score: 100), []);
      final s = await matches.stats('p1');
      expect(s['games'], 2);
      expect(s['score'], 150);
      expect(s['accuracy'], closeTo(15 / 20, 1e-9));
    });
  });

  group('offline question rotation', () {
    late CachedQuestionsDao cache;
    setUp(() => cache = CachedQuestionsDao(db, CategoriesDao(db)));

    test('no question repeats until the whole category was used', () async {
      await cache.addAll('History', [for (var i = 1; i <= 6; i++) q(i)]);
      final a = await cache.nextBatch('History', 3);
      final b = await cache.nextBatch('History', 3);
      final all = [...a, ...b].map((x) => x.question).toSet();
      expect(all, hasLength(6)); // 6 different questions in two rounds
    });

    test('after a full cycle a new cycle starts without a repeat inside a batch', () async {
      await cache.addAll('History', [for (var i = 1; i <= 5; i++) q(i)]);
      await cache.nextBatch('History', 3);
      final next = await cache.nextBatch('History', 4); // 2 unused + 2 from new cycle
      expect(next, hasLength(4));
      expect(next.map((x) => x.question).toSet(), hasLength(4));
    });

    test('returns what exists when the cache is smaller than the request', () async {
      await cache.addAll('Sports', [q(1), q(2)]);
      expect(await cache.nextBatch('Sports', 10), hasLength(2));
      expect(await cache.nextBatch('Unknown', 5), isEmpty);
    });

    test('the same question is stored once and batches rise in difficulty', () async {
      await cache.addAll('Art', [q(1, level: 3), q(1, level: 3), q(2, level: 1), q(3, level: 2)]);
      expect(await cache.count('Art'), 3);
      final levels = (await cache.nextBatch('Art', 3)).map((x) => x.difficultyLevel).toList();
      expect(levels, [1, 2, 3]);
    });

    test('categories are kept apart', () async {
      await cache.addAll('A', [q(1)]);
      await cache.addAll('B', [q(2)]);
      expect((await cache.nextBatch('A', 5)).single.question, 'Q1');
    });
  });

  group('players, categories and packs', () {
    test('nickname uniqueness check ignores case and the player itself', () async {
      final players = PlayersDao(db);
      await players.upsert('p1', 'Omar');
      expect(await players.isNicknameTaken('omar'), isTrue);
      expect(await players.isNicknameTaken('omar', exceptId: 'p1'), isFalse);
      expect(await players.isNicknameTaken('Sara'), isFalse);
    });

    test('a pack keeps its questions in order and cascades on delete', () async {
      final packs = QuestionPacksDao(db);
      await packs.save(id: 'k1', title: 'Mine', questions: [q(1), q(2), q(3)]);
      expect((await packs.all()).single.questionCount, 3);
      expect((await packs.questionsOf('k1')).map((x) => x.question), ['Q1', 'Q2', 'Q3']);
      await packs.save(id: 'k1', title: 'Renamed', questions: [q(9)]);
      expect((await packs.all()).single.title, 'Renamed');
      expect(await count('pack_questions'), 1);
      await packs.delete('k1');
      expect(await count('pack_questions'), 0);
    });
  });
}
