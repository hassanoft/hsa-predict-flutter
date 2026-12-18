
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'engine.dart';
import 'championship_data.dart';
import 'logo_catalog.dart';

const bg = Color(0xff0b0f0e);
const panel = Color(0xff10221d);
const mint = Color(0xff00efac);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HsaApp());
}

class HsaApp extends StatelessWidget {
  const HsaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'HSA PREDICT',
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: bg,
          colorScheme: ColorScheme.fromSeed(
            seedColor: mint,
            brightness: Brightness.dark,
            surface: panel,
          ),
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        home: const Dashboard(),
      );
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  List<dynamic> leagues = [];
  List<dynamic> history = [];
  ChampionshipStore? store;

  Map<String, String> logoUrls = {};

  String season = '2026-2027';
  String? selectedCustomId;

  final customLeague = TextEditingController();
  final customCountry = TextEditingController(text: '');

  int tab = 0, league = 0, home = 0, away = 1;

  double rho = -0.1;

  bool no00 = false;
  bool ready = false;
  bool custom = false;

  final customHome = TextEditingController();
  final customAway = TextEditingController();

  bool get manualTeams =>
      custom ||
      (leagues.isNotEmpty &&
          (leagues[league]['teams'] as List).length < 2);

  String get homeName =>
      manualTeams ? customHome.text.trim() : team(home);

  String get awayName =>
      manualTeams ? customAway.text.trim() : team(away);

  Prediction? result;
  PredictionPrior? activePrior;
  String? error;

  final fields = <String, TextEditingController>{};

  final titles = [
    'Accueil',
    'Historique',
    'Mes stats',
    'Paramètres',
    'À propos'
  ];

  final icons = [
    Icons.home_rounded,
    Icons.history,
    Icons.bar_chart_rounded,
    Icons.settings,
    Icons.info_outline
  ];

  List<String> get keys => [
        'V1',
        'X',
        'V2',
        '1X',
        '12',
        'X2',
        'BTTS OUI',
        'BTTS NON',
        for (var i = 0; i < 5; i++) ...[
          'Over $i,5',
          'Under $i,5'
        ]
      ];

  @override
  void initState() {
    super.initState();

    for (final k in keys) {
      fields[k] = TextEditingController();
    }

    load();
  }

  Future<void> load() async {
    final data =
        jsonDecode(await rootBundle.loadString('assets/leagues.json'))
            as List;

    final prefs = await SharedPreferences.getInstance();

    store = ChampionshipStore(prefs);

    final savedChampionships = store!.championships;

    if (!mounted) return;

    setState(() {
      leagues = data;
      history = jsonDecode(prefs.getString('history') ?? '[]') as List;

      for (final c in savedChampionships) {
        if (!(leagues.any((e) => e['id'] == c.id))) {
          leagues.add({
            'id': c.id,
            'name': c.name,
            'country': c.country,
            'teams': c.teams,
            'category': 'other',
            'season': c.season,
            'teamsSeason': c.season,
            'teamsVerified': false
          });
        }
      }

      logoUrls = Map<String, String>.from(
        jsonDecode(prefs.getString('logo_urls') ?? '{}'),
      );

      rho = (prefs.getDouble('rho') ?? -0.1)
          .clamp(-0.25, 0.0)
          .toDouble();

      no00 = prefs.getBool('no00') ?? false;
      ready = true;
    });
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();

    await p.setString('history', jsonEncode(history));
    await p.setDouble('rho', rho);
    await p.setBool('no00', no00);
    await p.setString('logo_urls', jsonEncode(logoUrls));
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }

    customHome.dispose();
    customAway.dispose();
    customLeague.dispose();
    customCountry.dispose();

    super.dispose();
  }

  List<dynamic> get teams =>
      leagues[league]['teams'] as List;

  String team(int i) =>
      teams[i]['name'] as String;

  String logoKey(String type, String name) =>
      '$type|$currentLeagueId|${name.trim().toLowerCase()}';

  // Logo automatique des clubs.
  String teamLogoUrl(String name) {
    final override = logoUrls[logoKey('team', name)];

    if (override != null && override.isNotEmpty) {
      return override;
    }

    if (custom) return '';

    return getTeamLogo(name) ?? '';
  }

  // Logo automatique des championnats.
  String leagueLogoUrl() {
    final name = custom
        ? customLeague.text.trim()
        : leagues[league]['name'] as String;

    final override = logoUrls[logoKey('league', name)];

    if (override != null && override.isNotEmpty) {
      return override;
    }

    if (custom) return '';

    return getLeagueLogo(name) ?? '';
  }

  Widget logo(String url, {double size = 30}) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: mint.withOpacity(.2)),
        ),
        child: url.isEmpty
            ? Icon(
                Icons.shield_outlined,
                size: size * .65,
                color: mint.withOpacity(.65),
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: Image.network(
                  url,
                  width: size,
                  height: size,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.shield_outlined,
                    size: size * .65,
                    color: mint.withOpacity(.65),
                  ),
                ),
              ),
      );

  Future<void> editLogoUrls() async {
    final leagueName = custom
        ? customLeague.text.trim()
        : leagues[league]['name'] as String;

    final leagueCtl =
        TextEditingController(text: leagueLogoUrl());

    final homeCtl =
        TextEditingController(text: teamLogoUrl(homeName));

    final awayCtl =
        TextEditingController(text: teamLogoUrl(awayName));

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Liens des logos'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Championnat : $leagueName'),
              TextField(
                controller: leagueCtl,
                decoration: const InputDecoration(
                  labelText: 'URL du logo du championnat',
                ),
              ),
              const SizedBox(height: 10),
              Text('Domicile : $homeName'),
              TextField(
                controller: homeCtl,
                decoration: const InputDecoration(
                  labelText: 'URL du logo domicile',
                ),
              ),
              const SizedBox(height: 10),
              Text('Extérieur : $awayName'),
              TextField(
                controller: awayCtl,
                decoration: const InputDecoration(
                  labelText: 'URL du logo extérieur',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              void put(String k, String v) {
                final value = v.trim();

                if (value.isEmpty) {
                  logoUrls.remove(k);
                } else {
                  final u = Uri.tryParse(value);

                  if (u == null ||
                      !u.hasScheme ||
                      !(u.scheme == 'https' || u.scheme == 'http')) {
                    throw const FormatException('URL invalide');
                  }

                  logoUrls[k] = value;
                }
              }

              try {
                put(logoKey('league', leagueName), leagueCtl.text);
                put(logoKey('team', homeName), homeCtl.text);
                put(logoKey('team', awayName), awayCtl.text);

                await save();

                if (mounted) setState(() {});

                if (ctx.mounted) Navigator.pop(ctx);
              } on FormatException catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.message)),
                );
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    leagueCtl.dispose();
    homeCtl.dispose();
    awayCtl.dispose();
  }

  String pct(double p) =>
      '${(p * 100).toStringAsFixed(1).replaceAll('.', ',')} %';

  String get currentLeagueId {
    if (custom) {
      return selectedCustomId ?? 'custom_pending';
    }

    final entry = leagues[league];

    if (entry['id'] is String) {
      return entry['id'] as String;
    }

    final rank = entry['iffhsRank'] ?? league + 1;

    return 'iffhs_${rank}_2025';
  }

  Future<void> createCustomChampionship() async {
    try {
      final c = await store!.addCustomChampionship(
        name: customLeague.text,
        country: customCountry.text,
        season: season,
      );

      setState(() {
        selectedCustomId = c.id;

        if (!leagues.any((e) => e['id'] == c.id)) {
          leagues.add({
            'id': c.id,
            'name': c.name,
            'country': c.country,
            'teams': c.teams,
            'category': 'other',
            'season': c.season,
            'teamsSeason': c.season,
            'teamsVerified': false
          });
        }

        error = null;
      });
    } on FormatException catch (e) {
      setState(() => error = e.message);
    }
  }

  void calculate() {
    FocusScope.of(context).unfocus();

    try {
      final odds = <String, double>{};

      for (final k in keys) {
        final s = fields[k]!.text.trim();

        if (s.isEmpty) continue;

        final v = double.tryParse(s.replaceAll(',', '.'));

        if (v == null || !v.isFinite || v <= 1) {
          throw FormatException(
            'Cote invalide : $k (doit être > 1).',
          );
        }

        odds[k] = v;
      }

      if (homeName.isEmpty ||
          awayName.isEmpty ||
          normalizeName(homeName) == normalizeName(awayName)) {
        throw const FormatException(
          'Indique deux équipes différentes.',
        );
      }

      if (custom && selectedCustomId == null) {
        throw const FormatException(
          'Enregistre ou sélectionne d’abord le championnat personnalisé.',
        );
      }

      final prior = store!.predictionPrior(
        currentLeagueId,
        season,
        homeName,
        awayName,
      );

      final r = predict(odds, rho, no00, prior: prior);

      setState(() {
        result = r;
        activePrior = prior;
        error = null;

        history.insert(0, {
          'id': 'match_${DateTime.now().microsecondsSinceEpoch}',
          'date': DateTime.now().toIso8601String(),
          'championshipId': currentLeagueId,
          'season': season,
          'league': custom
              ? (customLeague.text.trim().isEmpty
                  ? 'Autre championnat'
                  : customLeague.text.trim())
              : leagues[league]['name'],
          'home': homeName,
          'away': awayName,
          'top': r.top.map((s) => [s.home, s.away, s.p]).toList(),
          'actual': null,
          'validated': false
        });
      });

      save();
    } on FormatException catch (e) {
      setState(() {
        error = e.message;
        result = null;
      });
    }
  }

  Widget card(Widget child) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: mint.withOpacity(.23)),
        ),
        child: child,
      );

  Widget heading(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          s,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      );

  Widget odd(String k) => TextField(
        controller: fields[k],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: k,
          hintText: '1,00',
        ),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
        ],
      );

  Widget group(String title, List<String> ks) =>
      card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading(title),
            LayoutBuilder(
              builder: (context, c) {
                final n = c.maxWidth > 560 ? 3 : 2;

                return Wrap(
                  spacing: 10,
                  runSpacing: 12,
                  children: ks
                      .map(
                        (k) => SizedBox(
                          width: (c.maxWidth - (n - 1) * 10) / n,
                          child: odd(k),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
        ),
      );

  Widget pick(bool isHome) => DropdownButtonFormField<int>(
        value: isHome ? home : away,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: isHome ? 'Domicile' : 'Extérieur',
          prefixIcon: Padding(
            padding: const EdgeInsets.all(8),
            child: logo(
              teamLogoUrl(team(isHome ? home : away)),
              size: 26,
            ),
          ),
        ),
        items: [
          for (var i = 0; i < teams.length; i++)
            if (i != (isHome ? away : home))
              DropdownMenuItem(
                value: i,
                child: Row(
                  children: [
                    logo(teamLogoUrl(team(i)), size: 28),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        team(i),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              )
        ],
        onChanged: (v) {
          if (v != null) {
            setState(() {
              if (isHome) {
                home = v;
              } else {
                away = v;
              }

              result = null;
              activePrior = null;
            });
          }
        },
      );

  Widget hero() => Container(
        height: 180,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: mint.withOpacity(.5)),
          gradient: const LinearGradient(
            colors: [Color(0xff103b30), bg],
          ),
        ),
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Bienvenue sur'),
                  Text(
                    'HSA PREDICT',
                    style: TextStyle(
                      color: mint,
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text('Prédictions football • Scores exacts')
                ],
              ),
            ),
            Flexible(
              child: Image.asset(
                'assets/ballon.png',
                fit: BoxFit.contain,
              ),
            )
          ],
        ),
      );

  Widget dashboard() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          hero(),
          card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading('Choisissez un championnat'),
                Row(
                  children: [
                    logo(leagueLogoUrl(), size: 42),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        custom
                            ? customLeague.text
                            : leagues[league]['name'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: editLogoUrls,
                      icon: const Icon(Icons.image_outlined),
                      label: const Text('Logos'),
                    )
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < leagues.length; i++)
                      ChoiceChip(
                        label: Text(
                          leagues[i]['iffhsRank'] == null
                              ? leagues[i]['name']
                              : "${leagues[i]['iffhsRank']}. ${leagues[i]['name']}",
                        ),
                        selected: !custom && i == league,
                        onSelected: (_) {
                          setState(() {
                            custom = false;
                            league = i;
                            season =
                                (leagues[i]['season'] as String?) ??
                                    '2026-2027';
                            home = 0;
                            away = 1;
                            selectedCustomId = null;
                            customHome.clear();
                            customAway.clear();
                            result = null;
                            activePrior = null;
                          });
                        },
                      )
                  ],
                ),
                if (!custom)
                  Text(
                    "Clubs de référence : ${leagues[league]['teamsSeason'] ?? season} • "
                    "${leagues[league]['teamsVerified'] == true ? 'liste vérifiée' : 'liste à vérifier'}",
                    style: TextStyle(
                      color: leagues[league]['teamsVerified'] == true
                          ? mint
                          : Colors.orangeAccent,
                      fontSize: 12,
                    ),
                  ),
                SwitchListTile(
                  title: const Text('Autres équipes / championnats'),
                  subtitle: const Text('Saisie manuelle sans API'),
                  value: custom,
                  onChanged: (v) => setState(() {
                    custom = v;
                    result = null;
                  }),
                ),
                const SizedBox(height: 16),
                if (manualTeams) ...[
                  if (custom) ...[
                    TextField(
                      controller: customLeague,
                      decoration: const InputDecoration(
                        labelText: 'Nom du championnat',
                      ),
                      onChanged: (_) =>
                          setState(() => selectedCustomId = null),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: customCountry,
                      decoration: const InputDecoration(
                        labelText: 'Pays / région (facultatif)',
                      ),
                    ),
                    const SizedBox(height: 10),
                  ] else
                    const Text(
                      'Liste de clubs non intégrée pour cette compétition : saisie manuelle des équipes.',
                    ),
                  TextField(
                    controller: customHome,
                    decoration: const InputDecoration(
                      labelText: 'Équipe domicile',
                    ),
                    onChanged: (_) => setState(() {
                      result = null;
                      activePrior = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: customAway,
                    decoration: const InputDecoration(
                      labelText: 'Équipe extérieur',
                    ),
                    onChanged: (_) => setState(() {
                      result = null;
                      activePrior = null;
                    }),
                  ),
                  if (custom) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: createCustomChampionship,
                      icon: const Icon(Icons.save),
                      label: const Text(
                        'Enregistrer / retrouver le championnat',
                      ),
                    )
                  ]
                ] else ...[
                  pick(true),
                  const SizedBox(height: 12),
                  pick(false)
                ]
              ],
            ),
          ),
          championshipStatsCard(),
          group('Résultat du match · 1X2', ['V1', 'X', 'V2']),
          group('Double chance', ['1X', '12', 'X2']),
          group(
            'Les deux équipes marquent',
            ['BTTS OUI', 'BTTS NON'],
          ),
          group(
            'Over / Under · Total de buts',
            [
              for (var i = 0; i < 5; i++) ...[
                'Over $i,5',
                'Under $i,5'
              ]
            ],
          ),
          const Text(
            'Renseigne le 1X2 ou les trois doubles chances. Les autres marchés sont facultatifs.',
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: calculate,
            icon: const Icon(Icons.calculate),
            label: const Text('Calculer la prédiction'),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                error!,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          if (result != null) resultCard(result!)
        ],
      );

  Widget championshipStatsCard() {
    if (store == null) return const SizedBox.shrink();

    final id = currentLeagueId;
    final st = store!.competitionStats(id, season);

    final hs = homeName.isEmpty
        ? null
        : store!.teamStats(id, season, homeName);

    final awayTeamStats = awayName.isEmpty
        ? null
        : store!.teamStats(id, season, awayName);

    Widget teamLine(String label, TeamStats? t) =>
        t == null
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$label · ${t.played} match(s) • ${t.wins} V / ${t.draws} N / ${t.losses} D',
                    ),
                    Text(
                      'Buts marqués / encaissés : ${t.avgScored.toStringAsFixed(2)} / ${t.avgConceded.toStringAsFixed(2)}',
                    ),
                    Text(
                      'À domicile : ${t.homePlayed} m. • ${t.avgHomeScored.toStringAsFixed(2)} marqués / ${t.avgHomeConceded.toStringAsFixed(2)} encaissés',
                    ),
                    Text(
                      'À l’extérieur : ${t.awayPlayed} m. • ${t.avgAwayScored.toStringAsFixed(2)} marqués / ${t.avgAwayConceded.toStringAsFixed(2)} encaissés',
                    ),
                    Text(
                      '5 derniers : ${t.last5Scored.toStringAsFixed(2)} marqués / ${t.last5Conceded.toStringAsFixed(2)} encaissés',
                    ),
                    Text(
                      '10 derniers : ${t.last10Scored.toStringAsFixed(2)} marqués / ${t.last10Conceded.toStringAsFixed(2)} encaissés',
                    ),
                    Text(
                      "Forme récente : ${t.form5.isEmpty ? '—' : t.form5}",
                    ),
                  ],
                ),
              );

    return card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            "Profil statistique · ${custom ? customLeague.text : leagues[league]['name']}",
          ),
          DropdownButton<String>(
            value: season,
            items: const [
              DropdownMenuItem(
                value: '2025-2026',
                child: Text('2025-2026'),
              ),
              DropdownMenuItem(
                value: '2026',
                child: Text('2026 (année civile)'),
              ),
              DropdownMenuItem(
                value: '2026-2027',
                child: Text('2026-2027'),
              ),
              DropdownMenuItem(
                value: '2027-2028',
                child: Text('2027-2028'),
              )
            ],
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  season = v;
                  result = null;
                  activePrior = null;
                });
              }
            },
          ),
          Text('$season • ${st.matches} match(s) validé(s)'),
          Text(
            "Moyenne buts / match : ${st.matches == 0 ? 'Données insuffisantes' : st.total.toStringAsFixed(2)}",
          ),
          Text(
            "Buts domicile : ${st.matches == 0 ? '—' : st.home.toStringAsFixed(2)} • Buts extérieur : ${st.matches == 0 ? '—' : st.away.toStringAsFixed(2)}",
          ),
          Text(
            "5 derniers · total : ${st.matches < 5 ? '—' : st.last5.toStringAsFixed(2)} • domicile : ${st.matches < 5 ? '—' : st.last5Home.toStringAsFixed(2)} • extérieur : ${st.matches < 5 ? '—' : st.last5Away.toStringAsFixed(2)}",
          ),
          Text(
            "10 derniers · total : ${st.matches < 10 ? '—' : st.last10.toStringAsFixed(2)} • domicile : ${st.matches < 10 ? '—' : st.last10Home.toStringAsFixed(2)} • extérieur : ${st.matches < 10 ? '—' : st.last10Away.toStringAsFixed(2)}",
          ),
          Text(
            st.reliable
                ? 'Fiabilité indicative : échantillon ≥ 30 matchs'
                : 'Fiabilité faible : 30 matchs validés minimum recommandés',
            style: TextStyle(
              color: st.reliable ? mint : Colors.orangeAccent,
            ),
          ),
          if (hs != null || awayTeamStats != null) ...[
            const Divider(height: 22),
            heading('Statistiques des équipes'),
            teamLine(homeName, hs),
            teamLine(awayName, awayTeamStats),
          ],
          if (st.matches == 0)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Aucun résultat validé pour cette compétition et cette saison. Les données d’une autre compétition ou saison ne sont jamais réutilisées.',
              ),
            )
        ],
      ),
    );
  }

  Widget resultCard(Prediction r) {
    return card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading('Résultat · $homeName — $awayName'),
          Text(
            '${r.top.first.home} - ${r.top.first.away}   ${pct(r.top.first.p)}',
            style: const TextStyle(
              fontSize: 30,
              color: mint,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          heading('Top 3 scores exacts'),
          for (final s in r.top)
            Text('${s.home} - ${s.away}   •   ${pct(s.p)}'),
          const Divider(),
          Text(
            '1 : ${pct(r.home)}  |  X : ${pct(r.draw)}  |  2 : ${pct(r.away)}',
          ),
          Text(
            'BTTS : ${pct(r.btts)}  •  Over 2,5 : ${pct(r.over25)}',
          ),
          Text(
            'Buts attendus : ${r.lh.toStringAsFixed(2)} — ${r.la.toStringAsFixed(2)}',
          ),
          Text(
            'Écart d’ajustement : ${r.error.toStringAsFixed(3)}',
          ),
          if (activePrior != null)
            Text(
              'Prior statistique local : ${activePrior!.leagueMatches} résultat(s) validé(s) dans cette compétition/saison',
            ),
          const Text(
            'Les scores sont classés par probabilité. Un 0-0 ou 1-1 peut rester plausible ; aucune garantie.',
          )
        ],
      ),
    );
  }

  Future<void> actual(int index) async {
    final item = history[index];

    if (item['validated'] == true || item['actual'] != null) return;

    final h = TextEditingController();
    final a = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Valider définitivement le score réel'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("${item['home']} — ${item['away']}"),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: h,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Domicile',
                    ),
                  ),
                ),
                const Text(' - '),
                Expanded(
                  child: TextField(
                    controller: a,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Extérieur',
                    ),
                  ),
                )
              ],
            )
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              final x = int.tryParse(h.text);
              final y = int.tryParse(a.text);

              if (x == null ||
                  y == null ||
                  x < 0 ||
                  y < 0 ||
                  x > 99 ||
                  y > 99) {
                return;
              }

              try {
                await store!.validate(
                  matchId: item['id'] ??
                      "legacy_${index}_${item['date']}",
                  championshipId: item['championshipId'] ??
                      "legacy_${item['league']}",
                  season: item['season'] ?? season,
                  home: item['home'],
                  away: item['away'],
                  predictionDate: item['date'],
                  predictionTop: (item['top'] as List)
                      .map(
                        (e) => (e as List)
                            .map((v) => v as num)
                            .toList(),
                      )
                      .toList(),
                  homeGoals: x,
                  awayGoals: y,
                );

                setState(() {
                  item['actual'] = [x, y];
                  item['validated'] = true;
                  item['validatedAt'] =
                      DateTime.now().toUtc().toIso8601String();
                });

                await save();

                if (mounted) Navigator.pop(ctx);
              } on FormatException catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.message)),
                  );
                }
              }
            },
            child: const Text('Confirmer définitivement'),
          )
        ],
      ),
    );

    h.dispose();
    a.dispose();
  }

  Widget hist() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading('Historique'),
          if (history.isEmpty)
            const Text('Aucune analyse enregistrée.'),
          for (var i = 0; i < history.length; i++)
            card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${history[i]['home']} — ${history[i]['away']}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "${history[i]['league']} • ${history[i]['date'].toString().split('T').first}",
                  ),
                  Text(
                    "Score proposé : ${history[i]['top'][0][0]} - ${history[i]['top'][0][1]}",
                  ),
                  if (history[i]['actual'] != null)
                    Text(
                      "Score réel : ${history[i]['actual'][0]} - ${history[i]['actual'][1]}",
                    ),
                  Wrap(
                    children: [
                      if (history[i]['validated'] == true ||
                          history[i]['actual'] != null)
                        const Chip(
                          label: Text('Résultat validé'),
                        )
                      else
                        TextButton(
                          onPressed: () => actual(i),
                          child: const Text(
                            'Saisir et valider le score réel',
                          ),
                        )
                    ],
                  )
                ],
              ),
            )
        ],
      );

  Widget stats() {
    final done =
        history.where((x) => x['actual'] != null).toList();

    bool hit(dynamic s, dynamic a) =>
        s[0] == a[0] && s[1] == a[1];

    final exact =
        done.where((x) => hit(x['top'][0], x['actual'])).length;

    final top = done
        .where(
          (x) => (x['top'] as List)
              .any((s) => hit(s, x['actual'])),
        )
        .length;

    String rate(int n) =>
        done.isEmpty ? '—' : pct(n / done.length);

    return card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading('Mes statistiques'),
          Text('Analyses : ${history.length}'),
          Text('Résultats saisis : ${done.length}'),
          Text('Score exact : ${rate(exact)}'),
          Text('Top 3 : ${rate(top)}')
        ],
      ),
    );
  }

  Widget settings() => card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading('Paramètres du modèle'),
            Text('Dixon-Coles ρ : ${rho.toStringAsFixed(2)}'),
            Slider(
              value: rho,
              min: -0.25,
              max: 0,
              divisions: 25,
              onChanged: (v) {
                setState(() {
                  rho = v;
                  result = null;
                });
                save();
              },
            ),
            SwitchListTile(
              title: const Text(
                'Masquer 0-0 (filtre de présentation)',
              ),
              value: no00,
              onChanged: (v) {
                setState(() {
                  no00 = v;
                  result = null;
                });
                save();
              },
            ),
            const Text(
              'Les résultats validés sont conservés dans l’historique et ne peuvent pas être modifiés ni supprimés depuis l’application.',
            )
          ],
        ),
      );

  Widget about() => card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading('À propos'),
            const Text(
              'HSA PREDICT ajuste un modèle Poisson corrigé par Dixon-Coles aux probabilités déduites des cotes. Les probabilités restent incertaines et ne garantissent aucun résultat.',
            ),
            const SizedBox(height: 16),
            const Divider(),
            heading('Crédits des logos'),
            const Text('Logos : football-logos.cc'),
            const SizedBox(height: 8),
            const Text(
              'Les fichiers de logos provenant de football-logos.cc sont crédités à leur source. Les marques et emblèmes représentés restent la propriété de leurs détenteurs respectifs (clubs, ligues et fédérations). HSA PREDICT est un projet indépendant, non affilié, non approuvé et non sponsorisé par ces organismes.',
            ),
            const SizedBox(height: 8),
            const Text(
              'Les logos sont utilisés ici à des fins personnelles et informatives. Cette attribution ne confère aucun droit sur les marques et ne vaut pas autorisation d’utilisation commerciale. Avant toute diffusion commerciale ou promotionnelle, les autorisations nécessaires devront être obtenues auprès des détenteurs des droits, ou les logos devront être remplacés par des visuels dont HSA PREDICT détient les droits.',
            ),
            TextButton.icon(
              onPressed: () => launchUrl(
                Uri.parse('https://football-logos.cc/'),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Visiter football-logos.cc'),
            ),
            const SizedBox(height: 12),
            const Text('HSA PREDICT V1.0 • © 2026')
          ],
        ),
      );

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 850;

          final content = !ready
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 1000,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (tab == 0)
                            dashboard()
                          else if (tab == 1)
                            hist()
                          else if (tab == 2)
                            stats()
                          else if (tab == 3)
                            settings()
                          else
                            about()
                        ],
                      ),
                    ),
                  ),
                );

          return Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  Image.asset(
                    'assets/logo.png',
                    width: 42,
                    height: 42,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'HSA PREDICT',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: mint,
                    ),
                  )
                ],
              ),
            ),
            body: wide
                ? Row(
                    children: [
                      NavigationRail(
                        selectedIndex: tab,
                        extended: true,
                        onDestinationSelected: (i) =>
                            setState(() => tab = i),
                        destinations: [
                          for (var i = 0; i < 5; i++)
                            NavigationRailDestination(
                              icon: Icon(icons[i]),
                              label: Text(titles[i]),
                            )
                        ],
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(child: content)
                    ],
                  )
                : content,
            bottomNavigationBar: wide
                ? null
                : NavigationBar(
                    selectedIndex: tab,
                    labelBehavior:
                        NavigationDestinationLabelBehavior.alwaysShow,
                    onDestinationSelected: (i) =>
                        setState(() => tab = i),
                    destinations: [
                      for (var i = 0; i < 5; i++)
                        NavigationDestination(
                          icon: Icon(icons[i]),
                          label: titles[i],
                        )
                    ],
                  ),
          );
        },
      );
}
