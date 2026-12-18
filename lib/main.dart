import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'engine.dart';

const bg=Color(0xff0b0f0e), panel=Color(0xff10221d), mint=Color(0xff00efac);
void main(){WidgetsFlutterBinding.ensureInitialized();runApp(const HsaApp());}
class HsaApp extends StatelessWidget {
 const HsaApp({super.key});
 @override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false,title:'HSA PREDICT',
 theme:ThemeData(useMaterial3:true,brightness:Brightness.dark,scaffoldBackgroundColor:bg,
 colorScheme:ColorScheme.fromSeed(seedColor:mint,brightness:Brightness.dark,surface:panel),
 inputDecorationTheme:const InputDecorationTheme(border:OutlineInputBorder(),isDense:true)),
 home:const Dashboard());
}
class Dashboard extends StatefulWidget {
 const Dashboard({super.key});
 @override State<Dashboard> createState()=>_DashboardState();
}
class _DashboardState extends State<Dashboard>{
 List<dynamic> leagues=[]; List<dynamic> history=[];
 int tab=0,league=0,home=0,away=1; double rho=-0.1; bool no00=false,ready=false,custom=false;
 final customHome=TextEditingController(),customAway=TextEditingController();
 String get homeName=>custom?customHome.text.trim():team(home);
 String get awayName=>custom?customAway.text.trim():team(away);
 Prediction? result; String? error;
 final fields=<String,TextEditingController>{};
 final titles=['Accueil','Historique','Mes stats','Paramètres','À propos'];
 final icons=[Icons.home_rounded,Icons.history,Icons.bar_chart_rounded,Icons.settings,Icons.info_outline];
 List<String> get keys=>['V1','X','V2','1X','12','X2','BTTS OUI','BTTS NON',for(var i=0;i<5;i++) ...['Over $i,5','Under $i,5']];
 @override void initState(){super.initState();for(final k in keys){fields[k]=TextEditingController();}load();}
 Future<void> load() async {
  final data=jsonDecode(await rootBundle.loadString('assets/leagues.json')) as List;
  final prefs=await SharedPreferences.getInstance();
  if(!mounted)return;
  setState((){leagues=data;history=jsonDecode(prefs.getString('history')??'[]') as List;
   rho=(prefs.getDouble('rho')??-0.1).clamp(-0.25,0.0).toDouble();no00=prefs.getBool('no00')??false;ready=true;});
 }
 Future<void> save() async {final p=await SharedPreferences.getInstance();
 await p.setString('history',jsonEncode(history));await p.setDouble('rho',rho);await p.setBool('no00',no00);}
 @override void dispose(){for(final c in fields.values){c.dispose();}customHome.dispose();customAway.dispose();super.dispose();}
 List<dynamic> get teams=>leagues[league]['teams'] as List;
 String team(int i)=>teams[i]['name'] as String;
 String pct(double p)=>'${(p*100).toStringAsFixed(1).replaceAll('.',',')} %';
 void calculate(){
  FocusScope.of(context).unfocus();
  try {
   final odds=<String,double>{};
   for(final k in keys){final s=fields[k]!.text.trim();if(s.isEmpty)continue;
    final v=double.tryParse(s.replaceAll(',','.'));
    if(v==null||!v.isFinite||v<=1)throw FormatException('Cote invalide : $k (doit être > 1).');
    odds[k]=v;
   }
   if(homeName.isEmpty||awayName.isEmpty||homeName.toLowerCase()==awayName.toLowerCase())throw const FormatException('Indique deux équipes différentes.');
   final r=predict(odds,rho,no00);
   setState((){result=r;error=null;history.insert(0,{'date':DateTime.now().toIso8601String(),
   'league':custom?'Autre championnat':leagues[league]['name'],'home':homeName,'away':awayName,
   'top':r.top.map((s)=>[s.home,s.away,s.p]).toList(),'actual':null});
   if(history.length>200)history=history.take(200).toList();});save();
  } on FormatException catch(e){setState((){error=e.message;result=null;});}
 }
 Widget card(Widget child)=>Container(margin:const EdgeInsets.only(bottom:14),padding:const EdgeInsets.all(16),
 decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(18),border:Border.all(color:mint.withOpacity(.23))),child:child);
 Widget heading(String s)=>Padding(padding:const EdgeInsets.only(bottom:12),child:Text(s,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)));
 Widget odd(String k)=>TextField(controller:fields[k],keyboardType:const TextInputType.numberWithOptions(decimal:true),
 decoration:InputDecoration(labelText:k,hintText:'1,00'),inputFormatters:[FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))]);
 Widget group(String title,List<String> ks)=>card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 heading(title),LayoutBuilder(builder:(context,c){final n=c.maxWidth>560?3:2;
 return Wrap(spacing:10,runSpacing:12,children:ks.map((k)=>SizedBox(width:(c.maxWidth-(n-1)*10)/n,child:odd(k))).toList());})]));
 Widget pick(bool isHome)=>DropdownButtonFormField<int>(value:isHome?home:away,isExpanded:true,
 decoration:InputDecoration(labelText:isHome?'Domicile':'Extérieur'),
 items:[for(var i=0;i<teams.length;i++) if(i!=(isHome?away:home))
 DropdownMenuItem(value:i,child:Text(team(i),overflow:TextOverflow.ellipsis))],
 onChanged:(v){if(v!=null)setState((){if(isHome){home=v;}else{away=v;}result=null;});});
 Widget hero()=>Container(height:180,margin:const EdgeInsets.only(bottom:16),padding:const EdgeInsets.all(18),
 decoration:BoxDecoration(borderRadius:BorderRadius.circular(20),border:Border.all(color:mint.withOpacity(.5)),
 gradient:const LinearGradient(colors:[Color(0xff103b30),bg])),
 child:Row(children:[const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,
 children:[Text('Bienvenue sur'),Text('HSA PREDICT',style:TextStyle(color:mint,fontSize:25,fontWeight:FontWeight.w900)),
 SizedBox(height:8),Text('Prédictions football • Scores exacts')])),
 Flexible(child:Image.asset('assets/ballon.png',fit:BoxFit.contain))]));
 Widget dashboard()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
 hero(),card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[heading('Choisissez un championnat'),
 Wrap(spacing:8,runSpacing:8,children:[for(var i=0;i<leagues.length;i++)
 ChoiceChip(label:Text(leagues[i]['name']),selected:!custom&&i==league,onSelected:(_){setState((){custom=false;league=i;home=0;away=1;result=null;});})]),
 SwitchListTile(title:const Text('Autres équipes / championnats'),subtitle:const Text('Saisie manuelle sans API'),value:custom,onChanged:(v)=>setState((){custom=v;result=null;})),
 const SizedBox(height:16),if(custom)...[TextField(controller:customHome,decoration:const InputDecoration(labelText:'Équipe domicile'),onChanged:(_)=>setState(()=>result=null)),const SizedBox(height:12),TextField(controller:customAway,decoration:const InputDecoration(labelText:'Équipe extérieur'),onChanged:(_)=>setState(()=>result=null))] else ...[pick(true),const SizedBox(height:12),pick(false)]])),
 group('Résultat du match · 1X2',['V1','X','V2']),group('Double chance',['1X','12','X2']),
 group('Les deux équipes marquent',['BTTS OUI','BTTS NON']),
 group('Over / Under · Total de buts',[for(var i=0;i<5;i++) ...['Over $i,5','Under $i,5']]),
 const Text('Renseigne le 1X2 ou les trois doubles chances. Les autres marchés sont facultatifs.'),
 const SizedBox(height:12),FilledButton.icon(onPressed:calculate,icon:const Icon(Icons.calculate),label:const Text('Calculer la prédiction')),
 if(error!=null) Padding(padding:const EdgeInsets.all(12),child:Text(error!,style:const TextStyle(color:Colors.redAccent))),
 if(result!=null) resultCard(result!)]);
 Widget resultCard(Prediction r){
 return card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 heading('Résultat · $homeName — $awayName'),
 Text('${r.top.first.home} - ${r.top.first.away}   ${pct(r.top.first.p)}',style:const TextStyle(fontSize:30,color:mint,fontWeight:FontWeight.bold)),
 const SizedBox(height:12),heading('Top 3 scores exacts'),
 for(final s in r.top) Text('${s.home} - ${s.away}   •   ${pct(s.p)}'),
 const Divider(),Text('1 : ${pct(r.home)}  |  X : ${pct(r.draw)}  |  2 : ${pct(r.away)}'),
 Text('BTTS : ${pct(r.btts)}  •  Over 2,5 : ${pct(r.over25)}'),
 Text('Buts attendus : ${r.lh.toStringAsFixed(2)} — ${r.la.toStringAsFixed(2)}'),
 Text('Écart d’ajustement : ${r.error.toStringAsFixed(3)}'),
 const Text('Les scores sont classés par probabilité. Un 0-0 ou 1-1 peut rester plausible ; aucune garantie.')]));
 }
 Future<void> actual(int index) async {
 final h=TextEditingController(),a=TextEditingController();
 await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Score réel'),
 content:Row(children:[Expanded(child:TextField(controller:h,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Domicile'))),
 const Text(' - '),Expanded(child:TextField(controller:a,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Extérieur')))]),
 actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Annuler')),
 TextButton(onPressed:(){final x=int.tryParse(h.text),y=int.tryParse(a.text);
 if(x==null||y==null||x<0||y<0||x>99||y>99)return;
 setState((){history[index]['actual']=[x,y];});save();Navigator.pop(ctx);},child:const Text('Enregistrer'))]));
 h.dispose();a.dispose();
 }
 Widget hist()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
 heading('Historique'),if(history.isEmpty) const Text('Aucune analyse enregistrée.'),
 for(var i=0;i<history.length;i++) card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Text('${history[i]['home']} — ${history[i]['away']}',style:const TextStyle(fontWeight:FontWeight.bold)),
 Text('${history[i]['league']} • ${history[i]['date'].toString().split('T').first}'),
 Text('Score proposé : ${history[i]['top'][0][0]} - ${history[i]['top'][0][1]}'),
 if(history[i]['actual']!=null) Text('Score réel : ${history[i]['actual'][0]} - ${history[i]['actual'][1]}'),
 Wrap(children:[TextButton(onPressed:()=>actual(i),child:const Text('Score réel')),
 TextButton(onPressed:(){setState((){history.removeAt(i);});save();},child:const Text('Supprimer'))])]))]);
 Widget stats(){
 final done=history.where((x)=>x['actual']!=null).toList();
 bool hit(dynamic s,dynamic a)=>s[0]==a[0]&&s[1]==a[1];
 final exact=done.where((x)=>hit(x['top'][0],x['actual'])).length;
 final top=done.where((x)=>(x['top'] as List).any((s)=>hit(s,x['actual']))).length;
 String rate(int n)=>done.isEmpty?'—':pct(n/done.length);
 return card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[heading('Mes statistiques'),
 Text('Analyses : ${history.length}'),Text('Résultats saisis : ${done.length}'),
 Text('Score exact : ${rate(exact)}'),Text('Top 3 : ${rate(top)}')]));
 }
 Widget settings()=>card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 heading('Paramètres du modèle'),Text('Dixon-Coles ρ : ${rho.toStringAsFixed(2)}'),
 Slider(value:rho,min:-0.25,max:0,divisions:25,onChanged:(v){setState((){rho=v;result=null;});save();}),
 SwitchListTile(title:const Text('Masquer 0-0 (filtre de présentation)'),value:no00,onChanged:(v){setState((){no00=v;result=null;});save();}),
 TextButton(onPressed:() async {final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Vider l’historique ?'),
 actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Annuler')),TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Vider'))]));
 if(ok==true&&mounted){setState((){history.clear();});save();}},child:const Text('Vider l’historique'))]));
 Widget about()=>card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 heading('À propos'),const Text('HSA PREDICT ajuste un modèle Poisson corrigé par Dixon-Coles aux probabilités déduites des cotes. Les probabilités restent incertaines et ne garantissent aucun résultat.'),
 const SizedBox(height:12),const Text('HSA PREDICT V1.0 • © 2026')]));
 @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,c){
 final wide=c.maxWidth>=850;
 final content= !ready?const Center(child:CircularProgressIndicator()):SingleChildScrollView(
 padding:const EdgeInsets.all(16),child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:1000),
 child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[if(tab==0) dashboard() else if(tab==1) hist() else if(tab==2) stats() else if(tab==3) settings() else about()]))));
 return Scaffold(appBar:AppBar(title:Row(children:[Image.asset('assets/logo.png',width:42,height:42),const SizedBox(width:10),
 const Text('HSA PREDICT',style:TextStyle(fontWeight:FontWeight.w900,color:mint))])),
 body:wide?Row(children:[NavigationRail(selectedIndex:tab,extended:true,onDestinationSelected:(i)=>setState(()=>tab=i),
 destinations:[for(var i=0;i<5;i++) NavigationRailDestination(icon:Icon(icons[i]),label:Text(titles[i]))]),
 const VerticalDivider(width:1),Expanded(child:content)]):content,
 bottomNavigationBar:wide?null:NavigationBar(selectedIndex:tab,labelBehavior:NavigationDestinationLabelBehavior.alwaysShow,
 onDestinationSelected:(i)=>setState(()=>tab=i),destinations:[for(var i=0;i<5;i++) NavigationDestination(icon:Icon(icons[i]),label:titles[i])]));
 });
}
