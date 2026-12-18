
import 'championship_data.dart';

const apiSportsMedia = 'https://media.api-sports.io/football/';

const apiLeagueIds = <String, int>{
  'Premier League': 39,
  'La Liga': 140,
  'Brasileirão Série A': 71,
  'Serie A': 135,
  'Bundesliga': 78,
  'Ligue 1': 61,
  'Primeira Liga': 94,
  'Liga Profesional': 128,
  'Eredivisie': 88,
  'Categoría Primera A': 239,
};

const leagueLogos = <String, String>{
  'Premier League':
      'https://assets.football-logos.cc/logos/england/512x512/english-premier-league.b597f797.png',
  'La Liga':
      'https://assets.football-logos.cc/logos/spain/512x512/la-liga.0ea0b0c5.png',
  'Bundesliga':
      'https://assets.football-logos.cc/logos/germany/512x512/bundesliga.24d9c6f9.png',
  'Ligue 1':
      'https://assets.football-logos.cc/logos/france/512x512/ligue-1--white.4072671a.png',
};

const teamLogos = <String, String>{
  'Real Madrid':
      'https://assets.football-logos.cc/logos/spain/512x512/real-madrid.c97a476c.png',
  'FC Barcelone':
      'https://assets.football-logos.cc/logos/spain/512x512/barcelona.9ee7ed85.png',
};

const apiTeamIds = <String, int>{
  // Premier League
  'Arsenal': 42,
  'Aston Villa': 66,
  'Bournemouth': 35,
  'AFC Bournemouth': 35,
  'Brentford': 55,
  'Brighton': 51,
  'Brighton & Hove Albion': 51,
  'Chelsea': 49,
  'Crystal Palace': 52,
  'Everton': 45,
  'Fulham': 36,
  'Leeds': 63,
  'Leeds United': 63,
  'Liverpool': 40,
  'Manchester City': 50,
  'Manchester United': 33,
  'Newcastle': 34,
  'Newcastle United': 34,
  'Nottingham Forest': 65,
  'Sunderland': 746,
  'Tottenham': 47,
  'Tottenham Hotspur': 47,
  'West Ham': 48,
  'Wolves': 39,

  // La Liga
  'Real Madrid': 541,
  'FC Barcelone': 529,
  'FC Barcelona': 529,
  'Atlético Madrid': 530,
  'Atlético de Madrid': 530,
  'Séville': 536,
  'Sevilla FC': 536,
  'Real Sociedad': 548,
  'Villarreal': 533,
  'Betis': 543,
  'Real Betis': 543,
  'Athletic Bilbao': 531,
  'Athletic Club': 531,
  'Valence': 532,
  'Valencia CF': 532,
  'Gérone': 547,
  'Celta Vigo': 538,
  'Celta': 538,
  'Osasuna': 727,
  'CA Osasuna': 727,
  'Getafe': 546,
  'Getafe CF': 546,
  'Majorque': 798,
  'Rayo Vallecano': 728,
  'Alavés': 542,
  'Deportivo Alavés': 542,
  'Espanyol': 540,
  'RCD Espanyol': 540,
  'Levante': 539,
  'Levante UD': 539,
  'Elche': 797,
  'Elche CF': 797,
  'Oviedo': 718,

  // Bundesliga
  'Bayern Munich': 157,
  'Dortmund': 165,
  'Borussia Dortmund': 165,
  'Leverkusen': 168,
  'Bayer 04 Leverkusen': 168,
  'RB Leipzig': 173,
  'Stuttgart': 172,
  'VfB Stuttgart': 172,
  'Eintracht Francfort': 169,
  'Eintracht Frankfurt': 169,
  'Fribourg': 160,
  'SC Freiburg': 160,
  'Wolfsburg': 161,
  'Mönchengladbach': 163,
  'Borussia Mönchengladbach': 163,
  'Hoffenheim': 167,
  'TSG Hoffenheim': 167,
  'Mayence': 164,
  '1. FSV Mainz 05': 164,
  'Werder Brême': 162,
  'SV Werder Bremen': 162,
  'Augsbourg': 170,
  'FC Augsburg': 170,
  'Union Berlin': 182,
  '1. FC Union Berlin': 182,
  'Heidenheim': 180,
  'St. Pauli': 186,
  'Cologne': 192,
  '1. FC Köln': 192,
  'Hambourg': 175,
  'Hamburger SV': 175,

  // Serie A
  'Juventus': 496,
  'Inter Milan': 505,
  'Inter': 505,
  'AC Milan': 489,
  'Naples': 492,
  'Napoli': 492,
  'Roma': 497,
  'Lazio': 487,
  'Atalanta': 499,
  'Fiorentina': 502,
  'Bologne': 500,
  'Bologna': 500,
  'Torino': 503,
  'Gênes': 495,
  'Genoa': 495,
  'Udinese': 494,
  'Cagliari': 490,
  'Lecce': 867,
  'Vérone': 504,
  'Hellas Verona': 504,
  'Parme': 523,
  'Parma': 523,
  'Côme': 895,
  'Como': 895,
  'Sassuolo': 488,
  'Cremonese': 520,
  'Pise': 801,
  'Pisa': 801,

  // Ligue 1
  'PSG': 85,
  'Paris Saint-Germain': 85,
  'Marseille': 81,
  'Olympique de Marseille': 81,
  'Lyon': 80,
  'Olympique Lyonnais': 80,
  'Monaco': 91,
  'AS Monaco': 91,
  'Lille': 79,
  'LOSC Lille': 79,
  'Nice': 84,
  'OGC Nice': 84,
  'Lens': 116,
  'RC Lens': 116,
  'Rennes': 94,
  'Stade Rennais FC': 94,
  'Strasbourg': 95,
  'RC Strasbourg Alsace': 95,
  'Nantes': 83,
  'Toulouse': 96,
  'Toulouse FC': 96,
  'Brest': 106,
  'Stade Brestois 29': 106,
  'Reims': 93,
  'Montpellier': 82,
  'Auxerre': 108,
  'AJ Auxerre': 108,
  'Angers': 77,
  'Angers SCO': 77,
  'Le Havre': 111,
  'Le Havre AC': 111,
  'Lorient': 97,
  'FC Lorient': 97,
  'Metz': 112,
  'Paris FC': 1063,
};

String? getLeagueLogo(String name) {
  final customLogo = leagueLogos[name];
  if (customLogo != null) return customLogo;

  final id = apiLeagueIds[name];
  if (id == null) return null;

  return '${apiSportsMedia}leagues/$id.png';
}

String? getTeamLogo(String name) {
  final customLogo = teamLogos[name];
  if (customLogo != null) return customLogo;

  final normalized = normalizeName(name);

  for (final entry in apiTeamIds.entries) {
    if (normalizeName(entry.key) == normalized) {
      return '${apiSportsMedia}teams/${entry.value}.png';
    }
  }

  return null;
}
