import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'engine.dart';

String normalizeName(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(RegExp(r'[àáâãäå]'), 'a')
    .replaceAll(RegExp(r'[èéêë]'), 'e')
    .replaceAll(RegExp(r'[ìíîï]'), 'i')
    .replaceAll(RegExp(r'[òóôõö]'), 'o')
    .replaceAll(RegExp(r'[ùúûü]'), 'u')
    .replaceAll('ç', 'c');

class Championship {
  final String id, name, country, category, season;
  final int? iffhsRank;
  final List<String> teams;
  Championship({
    required this.id,
    required this.name,
    required this.country,
    required this.category,
    required this.season,
    this.iffhsRank,
    this.teams = const [],
  });
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'country': country,
        'category': category,
        'season': season,
        'iffhsRank': iffhsRank,
        'teams': teams
      };
  factory Championship.fromJson(Map<String, dynamic> j) => Championship(
        id: j['id'],
        name: j['name'],
        country: j['country'] ?? '',
        category: j['category'] ?? 'other',
        season: j['season'] ?? '2026-2027',
        iffhsRank: j['iffhsRank'],
        teams: List<String>.from(j['teams'] ?? []),
      );
}

class ValidatedMatch {
  final String id, championshipId, season, home, away, predictionDate, validatedAt;
  final List<List<num>> predictionTop;
  final int homeGoals, awayGoals;
  ValidatedMatch({
    required this.id,
    required this.championshipId,
    required this.season,
    required this.home,
    required this.away,
    required this.predictionDate,
    required this.validatedAt,
    required this.predictionTop,
    required this.homeGoals,
    required this.awayGoals,
  });
  Map<String, dynamic> toJson() => {
        'id': id,
        'championshipId': championshipId,
        'season': season,
        'home': home,
        'away': away,
        'predictionDate': predictionDate,
        'validatedAt': validatedAt,
        'predictionTop': predictionTop,
        'homeGoals': homeGoals,
        'awayGoals': awayGoals,
      };
  factory ValidatedMatch.fromJson(Map<String, dynamic> j) => ValidatedMatch(
        id: j['id'],
        championshipId: j['championshipId'],
        season: j['season'],
        home: j['home'],
        away: j['away'],
        predictionDate: j['predictionDate'],
        validatedAt: j['validatedAt'],
        predictionTop: (j['predictionTop'] as List)
            .map((e) => (e as List).map((v) => v as num).toList())
            .toList(),
        homeGoals: j['homeGoals'],
        awayGoals: j['awayGoals'],
      );
}

class CompetitionStats {
  final int matches, goals;
  final double total, home, away, last5, last10;
  final double last5Home, last5Away, last10Home, last10Away;
  final bool reliable;
  const CompetitionStats({
    required this.matches,
    required this.goals,
    required this.total,
    required this.home,
    required this.away,
    required this.last5,
    required this.last10,
    required this.last5Home,
    required this.last5Away,
    required this.last10Home,
    required this.last10Away,
    required this.reliable,
  });
}

class TeamStats {
  final int played, wins, draws, losses, scored, conceded, homePlayed, awayPlayed;
  final int homeScored, homeConceded, awayScored, awayConceded;
  final double avgScored, avgConceded, avgHomeScored, avgHomeConceded;
  final double avgAwayScored, avgAwayConceded;
  final double last5Scored, last5Conceded, last10Scored, last10Conceded;
  final String form5, form10;
  const TeamStats({
    required this.played,
    required this.wins,
    required this.draws,
    required this.losses,
    required this.scored,
    required this.conceded,
    required this.homePlayed,
    required this.awayPlayed,
    required this.homeScored,
    required this.homeConceded,
    required this.awayScored,
    required this.awayConceded,
    required this.avgScored,
    required this.avgConceded,
    required this.avgHomeScored,
    required this.avgHomeConceded,
    required this.avgAwayScored,
    required this.avgAwayConceded,
    required this.last5Scored,
    required this.last5Conceded,
    required this.last10Scored,
    required this.last10Conceded,
    required this.form5,
    required this.form10,
  });
}

class ChampionshipStore {
  static const _champKey = 'hsa_championships_v2';
  static const _matchKey = 'hsa_validated_matches_v2';
  final SharedPreferences prefs;
  ChampionshipStore(this.prefs);

  List<Championship> get championships {
    final raw = prefs.getString(_champKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Championship.fromJson(e))
        .toList();
  }

  List<ValidatedMatch> get matches {
    final raw = prefs.getString(_matchKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => ValidatedMatch.fromJson(e))
        .toList();
  }

  Future<void> saveChampionships(List<Championship> value) => prefs.setString(
      _champKey, jsonEncode(value.map((e) => e.toJson()).toList()));
  Future<void> saveMatches(List<ValidatedMatch> value) => prefs.setString(
      _matchKey, jsonEncode(value.map((e) => e.toJson()).toList()));

  Future<Championship> addCustomChampionship({
    required String name,
    required String country,
    required String season,
  }) async {
    final n = normalizeName(name);
    if (n.isEmpty) throw const FormatException('Nom du championnat obligatoire.');
    final all = championships;
    final found = all.where((c) =>
        normalizeName(c.name) == n && normalizeName(c.country) == normalizeName(country));
    if (found.isNotEmpty) return found.first;
    final item = Championship(
      id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      country: country.trim(),
      category: 'other',
      season: season,
    );
    all.add(item);
    await saveChampionships(all);
    return item;
  }

  Future<void> validate({
    required String matchId,
    required String championshipId,
    required String season,
    required String home,
    required String away,
    required String predictionDate,
    required List<List<num>> predictionTop,
    required int homeGoals,
    required int awayGoals,
  }) async {
    if (matchId.trim().isEmpty || championshipId.trim().isEmpty || season.trim().isEmpty) {
      throw const FormatException('Identifiant du match, championnat et saison obligatoires.');
    }
    if (home.trim().isEmpty || away.trim().isEmpty ||
        homeGoals < 0 || awayGoals < 0 || homeGoals > 99 || awayGoals > 99) {
      throw const FormatException('Équipes ou score invalide.');
    }
    if (normalizeName(home) == normalizeName(away)) {
      throw const FormatException('Les équipes doivent être différentes.');
    }
    final all = matches;
    if (all.any((m) => m.id == matchId)) {
      throw const FormatException('Ce match possède déjà un résultat validé.');
    }
    all.add(ValidatedMatch(
      id: matchId,
      championshipId: championshipId,
      season: season,
      home: home.trim(),
      away: away.trim(),
      predictionDate: predictionDate,
      validatedAt: DateTime.now().toUtc().toIso8601String(),
      predictionTop: predictionTop.map((row) => List<num>.from(row)).toList(),
      homeGoals: homeGoals,
      awayGoals: awayGoals,
    ));
    await saveMatches(all);
  }

  DateTime _matchDate(ValidatedMatch m) =>
      DateTime.tryParse(m.predictionDate) ??
      DateTime.tryParse(m.validatedAt) ??
      DateTime.fromMillisecondsSinceEpoch(0);

  List<ValidatedMatch> history(String championshipId, String season) => matches
      .where((m) => m.championshipId == championshipId && m.season == season)
      .toList()
    ..sort((a, b) => _matchDate(a).compareTo(_matchDate(b)));

  CompetitionStats competitionStats(String id, String season) {
    final list = history(id, season);
    final n = list.length;
    int goals(ValidatedMatch m) => m.homeGoals + m.awayGoals;
    double avg(List<ValidatedMatch> a) =>
        a.isEmpty ? 0 : a.map(goals).reduce((x, y) => x + y) / a.length;
    final last5 = list.reversed.take(5).toList();
    final last10 = list.reversed.take(10).toList();
    double sideAvg(List<ValidatedMatch> a, bool homeSide) => a.isEmpty
        ? 0
        : a.map((m) => homeSide ? m.homeGoals : m.awayGoals).reduce((x, y) => x + y) / a.length;
    return CompetitionStats(
      matches: n,
      goals: list.fold(0, (s, m) => s + goals(m)),
      total: avg(list),
      home: n == 0 ? 0 : list.fold(0, (s, m) => s + m.homeGoals) / n,
      away: n == 0 ? 0 : list.fold(0, (s, m) => s + m.awayGoals) / n,
      last5: avg(last5),
      last10: avg(last10),
      last5Home: sideAvg(last5, true),
      last5Away: sideAvg(last5, false),
      last10Home: sideAvg(last10, true),
      last10Away: sideAvg(last10, false),
      reliable: n >= 30,
    );
  }

  TeamStats teamStats(String id, String season, String team) {
    final all = history(id, season);
    final normalized = normalizeName(team);
    final list = all
        .where((m) => normalizeName(m.home) == normalized ||
            normalizeName(m.away) == normalized)
        .toList();
    int w = 0, d = 0, l = 0, s = 0, c = 0, hp = 0, ap = 0;
    int hs = 0, hc = 0, awayScoredTotal = 0, awayConcededTotal = 0;
    final form = <String>[];
    for (final m in list) {
      final isHome = normalizeName(m.home) == normalized;
      final gf = isHome ? m.homeGoals : m.awayGoals;
      final ga = isHome ? m.awayGoals : m.homeGoals;
      s += gf;
      c += ga;
      if (isHome) {
        hp++;
        hs += gf;
        hc += ga;
      } else {
        ap++;
        awayScoredTotal += gf;
        awayConcededTotal += ga;
      }
      if (gf > ga) {
        w++;
        form.add('W');
      } else if (gf == ga) {
        d++;
        form.add('D');
      } else {
        l++;
        form.add('L');
      }
    }
    double recentAvg(List<ValidatedMatch> recent, bool scored) {
      if (recent.isEmpty) return 0;
      var total = 0;
      for (final m in recent) {
        final isHome = normalizeName(m.home) == normalized;
        total += scored
            ? (isHome ? m.homeGoals : m.awayGoals)
            : (isHome ? m.awayGoals : m.homeGoals);
      }
      return total / recent.length;
    }
    final last5 = list.reversed.take(5).toList();
    final last10 = list.reversed.take(10).toList();
    return TeamStats(
      played: list.length,
      wins: w,
      draws: d,
      losses: l,
      scored: s,
      conceded: c,
      homePlayed: hp,
      awayPlayed: ap,
      homeScored: hs,
      homeConceded: hc,
      awayScored: awayScoredTotal,
      awayConceded: awayConcededTotal,
      avgScored: list.isEmpty ? 0 : s / list.length,
      avgConceded: list.isEmpty ? 0 : c / list.length,
      avgHomeScored: hp == 0 ? 0 : hs / hp,
      avgHomeConceded: hp == 0 ? 0 : hc / hp,
      avgAwayScored: ap == 0 ? 0 : awayScoredTotal / ap,
      avgAwayConceded: ap == 0 ? 0 : awayConcededTotal / ap,
      last5Scored: recentAvg(last5, true),
      last5Conceded: recentAvg(last5, false),
      last10Scored: recentAvg(last10, true),
      last10Conceded: recentAvg(last10, false),
      form5: form.reversed.take(5).toList().join(' '),
      form10: form.reversed.take(10).toList().join(' '),
    );
  }

  /// Creates a conservative prior from this competition-season only.
  /// No cross-league, cross-season, or unverified external figures are used.
  PredictionPrior? predictionPrior(
      String id, String season, String home, String away) {
    final comp = competitionStats(id, season);
    if (comp.matches == 0) return null;
    final leagueHome = comp.home.clamp(0.2, 4.5).toDouble();
    final leagueAway = comp.away.clamp(0.2, 4.5).toDouble();
    final homeStats = teamStats(id, season, home);
    final awayStats = teamStats(id, season, away);

    var expectedHome = leagueHome;
    var expectedAway = leagueAway;
    if (homeStats.homePlayed > 0 && awayStats.awayPlayed > 0) {
      final estimate = homeStats.avgHomeScored *
          awayStats.avgAwayConceded / leagueHome;
      final confidence =
          (homeStats.homePlayed < awayStats.awayPlayed
                  ? homeStats.homePlayed
                  : awayStats.awayPlayed) /
              ((homeStats.homePlayed < awayStats.awayPlayed
                      ? homeStats.homePlayed
                      : awayStats.awayPlayed) +
                  8.0);
      expectedHome = leagueHome * (1 - confidence) +
          estimate.clamp(0.2, 4.5) * confidence;
    }
    if (awayStats.awayPlayed > 0 && homeStats.homePlayed > 0) {
      final estimate = awayStats.avgAwayScored *
          homeStats.avgHomeConceded / leagueAway;
      final confidence =
          (awayStats.awayPlayed < homeStats.homePlayed
                  ? awayStats.awayPlayed
                  : homeStats.homePlayed) /
              ((awayStats.awayPlayed < homeStats.homePlayed
                      ? awayStats.awayPlayed
                      : homeStats.homePlayed) +
                  8.0);
      expectedAway = leagueAway * (1 - confidence) +
          estimate.clamp(0.2, 4.5) * confidence;
    }
    final strength = (0.35 * comp.matches / (comp.matches + 30.0))
        .clamp(0.0, 0.35)
        .toDouble();
    return PredictionPrior(
      homeGoals: expectedHome,
      awayGoals: expectedAway,
      strength: strength,
      leagueMatches: comp.matches,
    );
  }
}
