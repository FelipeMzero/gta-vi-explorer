import 'discovery.dart';

class LeonidaRegion {
  final String id;
  final String name;
  final String county;
  final String summary;
  final double relX; // approximate visual center on official Leonida poster (0..1)
  final double relY; // approximate visual center on official Leonida poster (0..1)
  final double zoomScale;
  final List<String> matchTokens;

  const LeonidaRegion({
    required this.id,
    required this.name,
    required this.county,
    required this.summary,
    required this.relX,
    required this.relY,
    required this.zoomScale,
    required this.matchTokens,
  });
}

const List<LeonidaRegion> leonidaRegions = [
  LeonidaRegion(
    id: 'mount-kalaga',
    name: 'Mount Kalaga',
    county: 'Lummox County',
    summary: 'Parque nacional ao norte com florestas, trilhas, relevo montanhoso e reservatório.',
    relX: 0.56,
    relY: 0.16,
    zoomScale: 2.6,
    matchTokens: ['mount kalaga', 'kalaga', 'lummox', 'dawson dam', 'macalister'],
  ),
  LeonidaRegion(
    id: 'port-gellhorn',
    name: 'Port Gellhorn',
    county: 'Kelly County',
    summary: 'Cidade costeira na costa oeste com porto industrial, motéis e áreas comerciais.',
    relX: 0.24,
    relY: 0.34,
    zoomScale: 2.7,
    matchTokens: ['port gellhorn', 'gellhorn', 'kelly', 'prison'],
  ),
  LeonidaRegion(
    id: 'ambrosia',
    name: 'Ambrosia',
    county: 'Leonard / Kelly County',
    summary: 'Coração industrial e rural no interior próximo ao Lake Leonida e à refinaria Allied Crystal.',
    relX: 0.50,
    relY: 0.42,
    zoomScale: 2.7,
    matchTokens: ['ambrosia', 'leonard', 'lake leonida', 'allied crystal', 'waning sands'],
  ),
  LeonidaRegion(
    id: 'vice-city',
    name: 'Vice City',
    county: 'Vice-Dale County',
    summary: 'Metrópole vibrante na costa leste com praias, vida noturna, porto e aeroporto.',
    relX: 0.74,
    relY: 0.52,
    zoomScale: 2.8,
    matchTokens: [
      'vice city',
      'vice-dale',
      'vice beach',
      'ocean beach',
      'little cuba',
      'washington beach',
      'stockyard',
      'downtown',
      'la perle',
      'rockridge',
      'tequesta',
      'port vice',
      'starfish',
      'crosstown',
      'tisha-wocka',
      'ocean view',
    ],
  ),
  LeonidaRegion(
    id: 'grassrivers',
    name: 'Grassrivers',
    county: 'Mariana County',
    summary: 'Vasta região de pântanos, manguezais, rios e fauna selvagem ao sudoeste.',
    relX: 0.42,
    relY: 0.62,
    zoomScale: 2.5,
    matchTokens: ['grassrivers', 'mariana', 'pelican valley', 'watson bay', 'gambit bay'],
  ),
  LeonidaRegion(
    id: 'leonida-keys',
    name: 'Leonida Keys',
    county: 'Arquipélago Sul',
    summary: 'Cadeia de ilhas tropicais e pontes no extremo sul de Leonida.',
    relX: 0.52,
    relY: 0.84,
    zoomScale: 2.6,
    matchTokens: ['leonida keys', 'keys', 'key lento', 'catalan', 'coral city', 'boat works'],
  ),
];

LeonidaRegion matchRegionForDiscovery(Discovery item) {
  final haystack = '${item.title} ${item.region} ${item.description}'.toLowerCase();
  for (final region in leonidaRegions) {
    for (final token in region.matchTokens) {
      if (haystack.contains(token)) return region;
    }
  }
  return leonidaRegions[3]; // Vice City como fallback central de Leonida
}
