# GTA VI Explorer — versão 0.4.0

Guia Android em Flutter, em português brasileiro, com catálogo e progresso salvos localmente. Não depende de conta, servidor ou atualização automática.

## Recursos

- Quatro áreas: Mapa, Descobertas, Favoritos e Progresso.
- Mapa interativo de Leonida com atalhos animados para as 6 macro-regiões oficiais, duplo toque para zoom, indicador de zoom, **pins pessoais** salvos localmente e botão **Ver no mapa** direto dos detalhes de cada descoberta.
- Catálogo local SQLite com 162 registros iniciais (v4) e possibilidade de cadastrar, editar e excluir descobertas manualmente.
- Busca por nome, descrição, região e instruções; filtros por categoria, região, status editorial e estado de progresso.
- Backup e restauração local em JSON (favoritos, progresso e pins pessoais).
- Classificação editorial: confirmado, em investigação ou teoria.
- Progresso individual em três estados: Pendente, Encontrado e Concluído, com sincronização imediata entre abas.
- Favoritos, estatísticas gerais, progresso por categoria, histórico do catálogo e opção para zerar o progresso.
- Migração do banco v2 para v3 preservando favoritos e itens já marcados como visitados/concluídos.
- Funciona sem internet para catálogo, busca, favoritos, checklist e estatísticas.

## Melhorias aplicadas na versão 0.3.1

- **Visual e tipografia:** fonte **Outfit** embutida offline no APK (`assets/fonts/Outfit.ttf`), tema dinâmico **Material You / Monet** (`dynamic_color`) com fallback harmonizado e cantos arredondados em cards, filtros, botões, diálogos e bottom sheets.
- **Sincronização entre abas:** alteração de favoritos, progresso, edição ou exclusão reflete imediatamente nas abas Descobertas, Favoritos e Progresso.
- **Busca e filtros avançados:** além de categoria e texto, agora há filtros por **status editorial** (`Confirmado`, `Em investigação`, `Teoria`) e **estado de progresso** (`Pendente`, `Encontrado`, `Concluído`), com botão para limpar filtros.
- **Edição e exclusão:** descobertas podem ser editadas ou removidas com confirmação pelo sheet de detalhes.
- **Mapa oficial aprimorado:** botões de zoom (`+`, `-`, centralizar) e botão **Tentar novamente** em caso de falha de rede inicial.
- **Progresso e histórico:** exibição do **Histórico do catálogo** e opção para **Zerar progresso** mantendo favoritos.
- **Webpage e Release automatizado:** página pública em `docs/index.html` (GitHub Pages) com prévia pesquisável do catálogo e workflow `.github/workflows/release.yml` com Gradle 9.5.0 / AGP 9.1.1 e `styles.xml` Android para compilar e publicar o `app-release.apk`.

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
