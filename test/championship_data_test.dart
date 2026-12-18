import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hsa_predict/championship_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('normalise accents, espaces et casse', () {
    expect(normalizeName('  ÉTOILE   FILANTE '), 'etoile filante');
  });

  test('moyennes championnat isolées et calcul exact', () async {
    final p = await SharedPreferences.getInstance();
    final s = ChampionshipStore(p);
    final homeGoals = [3, 2, 1, 3];
    final awayGoals = [1, 2, 0, 2];
    for (var i = 0; i < 4; i++) {
      await s.validate(
        matchId: 'b$i',
        championshipId: 'bundesliga',
        season: '2026-2027',
        home: 'H$i',
        away: 'A$i',
        predictionDate: '2026-08-0${i + 1}',
        predictionTop: const [],
        homeGoals: homeGoals[i],
        awayGoals: awayGoals[i],
      );
    }
    final b = s.competitionStats('bundesliga', '2026-2027');
    expect(b.total, 3.5);
    expect(b.home, 2.25);
    expect(b.away, 1.25);
    expect(b.matches, 4);
    expect(b.reliable, false);
    expect(s.competitionStats('eredivisie', '2026-2027').matches, 0);
  });

  test('refuse une seconde validation du même identifiant', () async {
    final p = await SharedPreferences.getInstance();
    final s = ChampionshipStore(p);
    Future<void> add() => s.validate(
      matchId: 'same', championshipId: 'c1', season: '2026-2027',
      home: 'A', away: 'B', predictionDate: '2026-08-01',
      predictionTop: const [], homeGoals: 1, awayGoals: 0,
    );
    await add();
    await expectLater(add(), throwsFormatException);
  });

  test('mêmes noms équipes isolés par championnat', () async {
    final p = await SharedPreferences.getInstance();
    final s = ChampionshipStore(p);
    await s.validate(matchId: 'm1', championshipId: 'c1', season: '2026-2027',
      home: 'United', away: 'City', predictionDate: '2026-08-01',
      predictionTop: const [], homeGoals: 4, awayGoals: 0);
    await s.validate(matchId: 'm2', championshipId: 'c2', season: '2026-2027',
      home: 'United', away: 'City', predictionDate: '2026-08-01',
      predictionTop: const [], homeGoals: 0, awayGoals: 3);
    expect(s.teamStats('c1', '2026-2027', 'United').scored, 4);
    expect(s.teamStats('c2', '2026-2027', 'United').scored, 0);
  });

  test('saisons séparées', () async {
    final p = await SharedPreferences.getInstance();
    final s = ChampionshipStore(p);
    await s.validate(matchId: 's1', championshipId: 'c', season: '2025-2026',
      home: 'A', away: 'B', predictionDate: '2026-05-01',
      predictionTop: const [], homeGoals: 2, awayGoals: 1);
    expect(s.competitionStats('c', '2026-2027').matches, 0);
    expect(s.competitionStats('c', '2025-2026').matches, 1);
  });

  test('stats équipe domicile et extérieur', () async {
    final p = await SharedPreferences.getInstance();
    final s = ChampionshipStore(p);
    await s.validate(matchId: 't1', championshipId: 'c', season: '2026-2027',
      home: 'Alpha', away: 'Beta', predictionDate: '2026-08-01',
      predictionTop: const [], homeGoals: 3, awayGoals: 1);
    await s.validate(matchId: 't2', championshipId: 'c', season: '2026-2027',
      home: 'Gamma', away: 'Alpha', predictionDate: '2026-08-08',
      predictionTop: const [], homeGoals: 0, awayGoals: 2);
    final a = s.teamStats('c', '2026-2027', 'Alpha');
    expect(a.played, 2);
    expect(a.homePlayed, 1);
    expect(a.awayPlayed, 1);
    expect(a.avgHomeScored, 3);
    expect(a.avgAwayScored, 2);
    expect(a.last5Scored, 2.5);
    expect(a.last5Conceded, 0.5);
    expect(a.wins, 2);
  });

  test('prior de prédiction isolé par championnat et saison', () async {
    final p = await SharedPreferences.getInstance();
    final s = ChampionshipStore(p);
    await s.validate(matchId: 'p1', championshipId: 'c1', season: '2026-2027',
      home: 'Alpha', away: 'Beta', predictionDate: '2026-08-01',
      predictionTop: const [], homeGoals: 3, awayGoals: 1);
    final prior = s.predictionPrior('c1', '2026-2027', 'Alpha', 'Beta');
    expect(prior, isNotNull);
    expect(prior!.leagueMatches, 1);
    expect(prior.strength, greaterThan(0));
    expect(s.predictionPrior('c2', '2026-2027', 'Alpha', 'Beta'), isNull);
    expect(s.predictionPrior('c1', '2025-2026', 'Alpha', 'Beta'), isNull);
  });

  test('les derniers matchs suivent la date du match, pas la date de saisie', () async {
    final p = await SharedPreferences.getInstance();
    final s = ChampionshipStore(p);
    final enteredOutOfOrder = [6, 1, 2, 3, 4, 5];
    for (final day in enteredOutOfOrder) {
      await s.validate(
        matchId: 'entry-$day', championshipId: 'c', season: '2026-2027',
        home: 'Home$day', away: 'Away$day',
        predictionDate: '2026-08-${day.toString().padLeft(2, '0')}',
        predictionTop: const [], homeGoals: day, awayGoals: 0,
      );
    }
    final stats = s.competitionStats('c', '2026-2027');
    expect(stats.last5, 4);
    expect(stats.last5Home, 4);
  });


  test('moyennes 5 et 10 derniers matchs et dates chronologiques', () async {
    final p = await SharedPreferences.getInstance();
    final s = ChampionshipStore(p);
    for (var i = 1; i <= 12; i++) {
      await s.validate(
        matchId: 'recent-$i',
        championshipId: 'c',
        season: '2026-2027',
        home: 'Home$i',
        away: 'Away$i',
        predictionDate: '2026-08-${i.toString().padLeft(2, '0')}',
        predictionTop: const [],
        homeGoals: i,
        awayGoals: 0,
      );
    }
    final stats = s.competitionStats('c', '2026-2027');
    expect(stats.last5, 10);
    expect(stats.last10, 7.5);
    expect(stats.last5Home, 10);
    expect(stats.last5Away, 0);
  });

  test('stockage persistant après recréation du store', () async {
    final p = await SharedPreferences.getInstance();
    final first = ChampionshipStore(p);
    await first.validate(matchId: 'persist', championshipId: 'c', season: '2026-2027',
      home: 'A', away: 'B', predictionDate: '2026-08-01',
      predictionTop: const [[1, 0, 0.4]], homeGoals: 2, awayGoals: 0);
    final second = ChampionshipStore(p);
    expect(second.matches.single.id, 'persist');
    expect(second.matches.single.predictionTop.single[2], 0.4);
  });
}
