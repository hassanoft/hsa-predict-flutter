import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hsa_predict/championship_data.dart';

void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('normalise accents, espaces et casse',(){expect(normalizeName('  ÉTOILE   FILANTE '), 'etoile filante');});
 test('moyennes championnat isolées et calcul exact',() async {
  final p=await SharedPreferences.getInstance();final s=ChampionshipStore(p);
  for(var i=0;i<4;i++){
   await s.validate(matchId:'b$i',championshipId:'bundesliga',season:'2026-2027',home:'H$i',away:'A$i',predictionDate:'2026-08-0${i+1}',predictionTop:[],homeGoals:[3,2,1,3][i],awayGoals:[1,2,0,2][i]);
  }
  final b=s.competitionStats('bundesliga','2026-2027');
  expect(b.total,3.5);expect(b.home,2.25);expect(b.away,1.25);expect(b.matches,4);
  expect(s.competitionStats('eredivisie','2026-2027').matches,0);
 });
 test('refuse une seconde validation du même identifiant',() async {
  final p=await SharedPreferences.getInstance();final s=ChampionshipStore(p);
  Future<void> add()=>s.validate(matchId:'same',championshipId:'c1',season:'2026-2027',home:'A',away:'B',predictionDate:'2026-08-01',predictionTop:[],homeGoals:1,awayGoals:0);
  await add();await expectLater(add(),throwsFormatException);
 });
 test('mêmes noms équipes isolés par championnat',() async {
  final p=await SharedPreferences.getInstance();final s=ChampionshipStore(p);
  await s.validate(matchId:'m1',championshipId:'c1',season:'2026-2027',home:'United',away:'City',predictionDate:'2026-08-01',predictionTop:[],homeGoals:4,awayGoals:0);
  await s.validate(matchId:'m2',championshipId:'c2',season:'2026-2027',home:'United',away:'City',predictionDate:'2026-08-01',predictionTop:[],homeGoals:0,awayGoals:3);
  expect(s.teamStats('c1','2026-2027','United').scored,4);
  expect(s.teamStats('c2','2026-2027','United').scored,0);
 });
 test('saisons séparées',() async {
  final p=await SharedPreferences.getInstance();final s=ChampionshipStore(p);
  await s.validate(matchId:'s1',championshipId:'c',season:'2025-2026',home:'A',away:'B',predictionDate:'2026-05-01',predictionTop:[],homeGoals:2,awayGoals:1);
  expect(s.competitionStats('c','2026-2027').matches,0);
  expect(s.competitionStats('c','2025-2026').matches,1);
 });
}
