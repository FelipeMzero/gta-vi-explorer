import 'package:flutter_test/flutter_test.dart';
import 'package:gta_vi_explorer/data/discovery.dart';

void main() {
  test('Discovery converte campos do catálogo para o SQLite e de volta', () {
    const item = Discovery(
      title: 'Vice City',
      description: 'Região principal.',
      category: 'Regiões',
      status: 'confirmado',
      region: 'Vice-Dale County',
      latitude: 1.25,
      longitude: -2.5,
      source: 'Rockstar Games',
      favorite: true,
      visited: false,
      progressState: 'encontrado',
    );

    final restored = Discovery.fromMap(item.toMap());
    expect(restored.title, 'Vice City');
    expect(restored.category, 'Regiões');
    expect(restored.status, 'confirmado');
    expect(restored.latitude, 1.25);
    expect(restored.longitude, -2.5);
    expect(restored.favorite, isTrue);
    expect(restored.visited, isFalse);
    expect(restored.progressState, 'encontrado');
    expect(restored.toMap()['progress_state'], 'encontrado');
  });

  test('Discovery copyWith preserva e atualiza campos corretamente', () {
    const item = Discovery(
      id: 7,
      title: 'Leonida Keys',
      description: 'Arquipélago ao sul.',
      category: 'Regiões',
      status: 'confirmado',
    );

    final updated = item.copyWith(progressState: 'concluido', favorite: true);
    expect(updated.id, 7);
    expect(updated.title, 'Leonida Keys');
    expect(updated.progressState, 'concluido');
    expect(updated.favorite, isTrue);
  });

  test('Discovery.fromMap migra visited legado para concluido quando progress_state está ausente', () {
    final restored = Discovery.fromMap({
      'title': 'Grassrivers',
      'description': 'Pântanos de Leonida.',
      'category': 'Regiões',
      'status': 'confirmado',
      'visited': 1,
    });

    expect(restored.visited, isTrue);
    expect(restored.progressState, 'concluido');
  });

  test('discoveryCategories contém todas as categorias esperadas', () {
    expect(discoveryCategories, containsAll(['Regiões', 'Veículos', 'Mistérios', 'Colecionáveis']));
  });
}
