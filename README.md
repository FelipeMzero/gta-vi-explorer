# GTA VI Explorer — versão 0.3.1

Guia Android em Flutter, em português brasileiro, com catálogo e progresso salvos localmente. Não depende de conta, servidor ou atualização automática.

## Recursos

- Quatro áreas: Mapa, Descobertas, Favoritos e Progresso.
- Visualizador do pôster oficial completo do mapa de Leonida, publicado pela Rockstar, com zoom, controles de aproximação/centralização e opção de tentar novamente. A imagem é carregada do endereço oficial e fica disponível offline depois do primeiro carregamento bem-sucedido e armazenamento em cache.
- Catálogo local SQLite com 154 registros iniciais e possibilidade de cadastrar, editar e excluir descobertas manualmente.
- Busca por nome, descrição, região e instruções; filtros por categoria, status editorial e estado de progresso.
- Classificação editorial: confirmado, em investigação ou teoria.
- Progresso individual em três estados: Pendente, Encontrado e Concluído, com sincronização imediata entre abas.
- Favoritos, estatísticas gerais, progresso por categoria, histórico do catálogo e opção para zerar o progresso.
- Migração do banco v2 para v3 preservando favoritos e itens já marcados como visitados/concluídos.
- Funciona sem internet para catálogo, busca, favoritos, checklist e estatísticas.

## Mapa e precisão

O app usa o mapa oficial disponibilizado pela Rockstar como base visual. O mapa ainda não tem marcadores automáticos para cada descoberta: isso exige pontos conferidos no mapa do jogo e uma referência espacial consistente. O projeto não transforma coordenadas de Miami em coordenadas de Leonida nem inventa posições. O mapa exibido é uma imagem oficial navegável, não um mapa cartográfico com GPS. Marcadores de locais ainda dependem de posições confirmadas no mapa do jogo; por isso nenhum pin fictício é desenhado.

## Atualizações futuras feitas pelo usuário

Quando novas descobertas forem informadas, o catálogo `assets/data/discoveries.json` pode ser atualizado e o app recompilado. A importação inicial usa uma versão de catálogo para acrescentar itens sem apagar o progresso local. Para uma nova versão do catálogo, incremente `seed_catalog_version` em `AppDatabase.bootstrapCatalog` para que os registros novos sejam importados; a rotina de mesclagem preserva favoritos e progresso existentes.

Cada item deve ter nome, descrição, categoria, classificação, fonte e data de revisão. Use `confirmado` apenas quando houver evidência verificável; caso contrário, `investigacao` ou `teoria`. Não invente coordenadas.

## Fontes e atribuições

- Rockstar Games — Media & Artwork e mapa oficial de Leonida: https://www.rockstargames.com/VI/media/artwork-wallpapers
- O mapa e as imagens são propriedade de seus respectivos titulares e são carregados da publicação oficial.

## Compilar APK

Requer Flutter SDK, Android SDK e Java 17. Na pasta do projeto: 

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

APK esperado: `build/app/outputs/flutter-apk/app-release.apk`.

**Limitação desta entrega:** o ambiente de preparação não contém Flutter/Dart SDK. O código e os arquivos foram atualizados, mas não foi possível executar análise, testes ou gerar um APK validado nesta sessão.
