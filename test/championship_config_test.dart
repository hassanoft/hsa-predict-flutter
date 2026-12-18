import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('les dix compétitions suivent exactement le classement IFFHS 2025', () async {
    final raw = await rootBundle.loadString('assets/leagues.json');
    final leagues = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    final expected = [
      'Premier League',
      'La Liga',
      'Brasileirão Série A',
      'Serie A',
      'Bundesliga',
      'Ligue 1',
      'Primeira Liga',
      'Liga Profesional',
      'Eredivisie',
      'Categoría Primera A',
    ];
    expect(leagues.map((e) => e['name']).toList(), expected);
    expect(leagues.map((e) => e['iffhsRank']).toList(), [1,2,3,4,5,6,7,8,9,10]);
  });

  test('listes de clubs complètes, sans doublons et associées à leur saison', () async {
    final raw = await rootBundle.loadString('assets/leagues.json');
    final leagues = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    for (final league in leagues) {
      final clubs = (league['teams'] as List)
          .cast<Map<String, dynamic>>()
          .map((club) => club['name'] as String)
          .toList();
      expect(clubs.length, greaterThanOrEqualTo(18), reason: league['name']);
      expect(clubs.toSet().length, clubs.length, reason: league['name']);
      expect(league['teamsVerified'], isTrue, reason: league['name']);
      expect(league['teamsSeason'], isNotEmpty, reason: league['name']);
    }
  });
}
