import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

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
  Championship({required this.id, required this.name, required this.country,
    required this.category, required this.season, this.iffhsRank, this.teams = const []});
  Map<String,dynamic> toJson()=>{'id':id,'name':name,'country':country,'category':category,
    'season':season,'iffhsRank':iffhsRank,'teams':teams};
  factory Championship.fromJson(Map<String,dynamic> j)=>Championship(
    id:j['id'],name:j['name'],country:j['country']??'',category:j['category']??'other',
    season:j['season']??'2026-2027',iffhsRank:j['iffhsRank'],
    teams:List<String>.from(j['teams']??[]));
}

class ValidatedMatch {
  final String id, championshipId, season, home, away, predictionDate, validatedAt;
  final List<List<num>> predictionTop;
  final int homeGoals, awayGoals;
  ValidatedMatch({required this.id,required this.championshipId,required this.season,
    required this.home,required this.away,required this.predictionDate,required this.validatedAt,
    required this.predictionTop,required this.homeGoals,required this.awayGoals});
  Map<String,dynamic> toJson()=>{'id':id,'championshipId':championshipId,'season':season,
    'home':home,'away':away,'predictionDate':predictionDate,'validatedAt':validatedAt,
    'predictionTop':predictionTop,'homeGoals':homeGoals,'awayGoals':awayGoals};
  factory ValidatedMatch.fromJson(Map<String,dynamic> j)=>ValidatedMatch(
    id:j['id'],championshipId:j['championshipId'],season:j['season'],home:j['home'],away:j['away'],
    predictionDate:j['predictionDate'],validatedAt:j['validatedAt'],
    predictionTop:(j['predictionTop'] as List).map((e)=>(e as List).map((v)=>v as num).toList()).toList(),
    homeGoals:j['homeGoals'],awayGoals:j['awayGoals']);
}

class CompetitionStats {
  final int matches, goals;
  final double total, home, away, last5, last10;
  final bool reliable;
  const CompetitionStats({required this.matches,required this.goals,required this.total,
    required this.home,required this.away,required this.last5,required this.last10,required this.reliable});
}

class TeamStats {
  final int played,wins,draws,losses,scored,conceded,homePlayed,awayPlayed;
  final double avgScored,avgConceded;
  final String form5,form10;
  const TeamStats({required this.played,required this.wins,required this.draws,required this.losses,
    required this.scored,required this.conceded,required this.homePlayed,required this.awayPlayed,
    required this.avgScored,required this.avgConceded,required this.form5,required this.form10});
}

class ChampionshipStore {
  static const _champKey='hsa_championships_v2', _matchKey='hsa_validated_matches_v2';
  final SharedPreferences prefs;
  ChampionshipStore(this.prefs);
  List<Championship> get championships {
    final raw=prefs.getString(_champKey); if(raw==null)return [];
    return (jsonDecode(raw) as List).map((e)=>Championship.fromJson(e)).toList();
  }
  List<ValidatedMatch> get matches {
    final raw=prefs.getString(_matchKey); if(raw==null)return [];
    return (jsonDecode(raw) as List).map((e)=>ValidatedMatch.fromJson(e)).toList();
  }
  Future<void> saveChampionships(List<Championship> value)=>prefs.setString(_champKey,jsonEncode(value.map((e)=>e.toJson()).toList()));
  Future<void> saveMatches(List<ValidatedMatch> value)=>prefs.setString(_matchKey,jsonEncode(value.map((e)=>e.toJson()).toList()));
  Future<Championship> addCustomChampionship({required String name,required String country,required String season}) async {
    final n=normalizeName(name); if(n.isEmpty)throw const FormatException('Nom du championnat obligatoire.');
    final all=championships;
    final found=all.where((c)=>normalizeName(c.name)==n);
    if(found.isNotEmpty)return found.first;
    final item=Championship(id:'custom_${DateTime.now().microsecondsSinceEpoch}',name:name.trim(),
      country:country.trim(),category:'other',season:season);
    all.add(item); await saveChampionships(all); return item;
  }
  Future<void> validate({required String matchId,required String championshipId,required String season,
    required String home,required String away,required String predictionDate,
    required List<List<num>> predictionTop,required int homeGoals,required int awayGoals}) async {
    if(homeGoals<0||awayGoals<0||homeGoals>99||awayGoals>99)throw const FormatException('Score invalide.');
    if(normalizeName(home)==normalizeName(away))throw const FormatException('Les équipes doivent être différentes.');
    final all=matches;
    if(all.any((m)=>m.id==matchId))throw const FormatException('Ce match possède déjà un résultat validé.');
    all.add(ValidatedMatch(id:matchId,championshipId:championshipId,season:season,home:home,away:away,
      predictionDate:predictionDate,validatedAt:DateTime.now().toUtc().toIso8601String(),
      predictionTop:predictionTop,homeGoals:homeGoals,awayGoals:awayGoals));
    await saveMatches(all);
  }
  List<ValidatedMatch> history(String championshipId,String season)=>matches
      .where((m)=>m.championshipId==championshipId&&m.season==season)
      .toList()..sort((a,b)=>a.validatedAt.compareTo(b.validatedAt));
  CompetitionStats competitionStats(String id,String season) {
    final list=history(id,season); final n=list.length;
    int goals(ValidatedMatch m)=>m.homeGoals+m.awayGoals;
    double avg(List<ValidatedMatch> a)=>a.isEmpty?0:a.map(goals).reduce((x,y)=>x+y)/a.length;
    final last5=list.reversed.take(5).toList(),last10=list.reversed.take(10).toList();
    return CompetitionStats(matches:n,goals:list.fold(0,(s,m)=>s+goals(m)),
      total:avg(list),home:n==0?0:list.fold(0,(s,m)=>s+m.homeGoals)/n,
      away:n==0?0:list.fold(0,(s,m)=>s+m.awayGoals)/n,last5:avg(last5),last10:avg(last10),reliable:n>=30);
  }
  TeamStats teamStats(String id,String season,String team) {
    final all=history(id,season); final list=all.where((m)=>normalizeName(m.home)==normalizeName(team)||normalizeName(m.away)==normalizeName(team)).toList();
    int w=0,d=0,l=0,s=0,c=0,hp=0,ap=0; final form=<String>[];
    for(final m in list){final home=normalizeName(m.home)==normalizeName(team); final gf=home?m.homeGoals:m.awayGoals; final ga=home?m.awayGoals:m.homeGoals;
      s+=gf;c+=ga;if(home)hp++;else ap++;if(gf>ga){w++;form.add('W');}else if(gf==ga){d++;form.add('D');}else{l++;form.add('L');}}
    return TeamStats(played:list.length,wins:w,draws:d,losses:l,scored:s,conceded:c,homePlayed:hp,awayPlayed:ap,
      avgScored:list.isEmpty?0:s/list.length,avgConceded:list.isEmpty?0:c/list.length,
      form5:form.reversed.take(5).toList().join(' '),form10:form.reversed.take(10).toList().join(' '));
  }
}
