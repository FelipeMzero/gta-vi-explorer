import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'config.dart';
import 'data/app_database.dart';
import 'data/discovery.dart';

const _bg = Color(0xFF0B0B12);
const _panel = Color(0xFF171722);
const _pink = Color(0xFFFF4FA3);
const _orange = Color(0xFFFF9B45);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.instance.bootstrapCatalog();
  runApp(const GtaExplorerApp());
}

class GtaExplorerApp extends StatelessWidget {
  const GtaExplorerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'GTA VI Explorer',
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: _bg,
      colorScheme: const ColorScheme.dark(primary: _pink, secondary: _orange, surface: _panel),
      appBarTheme: const AppBarTheme(backgroundColor: _bg, elevation: 0),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _panel,
        indicatorColor: _pink.withValues(alpha: .18),
        labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    ),
    home: const HomeShell(),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final ValueNotifier<int> _refreshTick = ValueNotifier(0);

  void _notifyChanged() => _refreshTick.value++;

  @override
  void dispose() {
    _refreshTick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const MapScreen(),
      DiscoveriesScreen(refreshTick: _refreshTick, onDataChanged: _notifyChanged),
      FavoritesScreen(refreshTick: _refreshTick, onDataChanged: _notifyChanged),
      ProgressScreen(refreshTick: _refreshTick, onDataChanged: _notifyChanged),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (v) => setState(() => _index = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Mapa'),
          NavigationDestination(icon: Icon(Icons.travel_explore), label: 'Descobertas'),
          NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'Favoritos'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'Progresso'),
        ],
      ),
    );
  }
}

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});
  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Header(title: 'LEONIDA', subtitle: 'MAPA OFICIAL INTERATIVO'),
      Expanded(child: OfficialLeonidaMapScreen()),
    ],
  );
}

class OfficialLeonidaMapScreen extends StatefulWidget {
  const OfficialLeonidaMapScreen({super.key});
  @override
  State<OfficialLeonidaMapScreen> createState() => _OfficialLeonidaMapScreenState();
}

class _OfficialLeonidaMapScreenState extends State<OfficialLeonidaMapScreen> {
  final TransformationController _controller = TransformationController();
  int _retrySeed = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _zoomBy(double factor) {
    final currentScale = _controller.value.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(0.5, 7.0);
    final appliedFactor = nextScale / currentScale;
    final matrix = _controller.value.clone()..scale(appliedFactor);
    _controller.value = matrix;
  }

  void _resetView() => _controller.value = Matrix4.identity();

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: Container(
          color: _panel,
          child: InteractiveViewer(
            transformationController: _controller,
            minScale: .5,
            maxScale: 7,
            panEnabled: true,
            scaleEnabled: true,
            constrained: false,
            child: CachedNetworkImage(
              key: ValueKey(_retrySeed),
              imageUrl: AppConfig.officialMapImageUrl,
              width: 1500,
              fit: BoxFit.contain,
              progressIndicatorBuilder: (_, __, progress) => SizedBox(
                width: 360,
                height: 240,
                child: Center(child: CircularProgressIndicator(value: progress.progress)),
              ),
              errorWidget: (_, __, ___) => SizedBox(
                width: 340,
                height: 280,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.map_outlined, size: 46, color: _orange),
                        const SizedBox(height: 12),
                        const Text(
                          'O mapa precisa ser carregado uma primeira vez com internet. Depois de armazenado em cache, pode voltar a abrir offline.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: () async {
                            await CachedNetworkImage.evictFromCache(AppConfig.officialMapImageUrl);
                            if (mounted) setState(() => _retrySeed++);
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 12,
        top: 12,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(color: _bg.withValues(alpha: .92), borderRadius: BorderRadius.circular(18)),
          child: const Text(
            'MAPA OFICIAL DE LEONIDA • PINÇA PARA ZOOM',
            style: TextStyle(color: _pink, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: .8),
          ),
        ),
      ),
      Positioned(
        right: 12,
        bottom: 16,
        child: Column(
          children: [
            _MapControlButton(icon: Icons.add, tooltip: 'Aproximar', onPressed: () => _zoomBy(1.35)),
            const SizedBox(height: 8),
            _MapControlButton(icon: Icons.remove, tooltip: 'Afastar', onPressed: () => _zoomBy(0.75)),
            const SizedBox(height: 8),
            _MapControlButton(icon: Icons.center_focus_strong, tooltip: 'Centralizar', onPressed: _resetView),
          ],
        ),
      ),
    ],
  );
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  const _MapControlButton({required this.icon, required this.tooltip, required this.onPressed});
  @override
  Widget build(BuildContext context) => Material(
    color: _bg.withValues(alpha: .92),
    shape: const CircleBorder(),
    child: IconButton(tooltip: tooltip, onPressed: onPressed, icon: Icon(icon, color: Colors.white)),
  );
}

class DiscoveriesScreen extends StatefulWidget {
  final ValueNotifier<int> refreshTick;
  final VoidCallback onDataChanged;
  const DiscoveriesScreen({super.key, required this.refreshTick, required this.onDataChanged});
  @override
  State<DiscoveriesScreen> createState() => _DiscoveriesScreenState();
}

class _DiscoveriesScreenState extends State<DiscoveriesScreen> {
  final _search = TextEditingController();
  String _category = 'Todas';
  String _status = 'Todos';
  String _progress = 'Todos';
  final _categories = const ['Todas', ...discoveryCategories];

  @override
  void initState() {
    super.initState();
    widget.refreshTick.addListener(_onExternalRefresh);
  }

  void _onExternalRefresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.refreshTick.removeListener(_onExternalRefresh);
    _search.dispose();
    super.dispose();
  }

  Future<List<Discovery>> _load() => AppDatabase.instance.all(
    query: _search.text,
    category: _category,
    status: _status,
    progressState: _progress,
  );

  bool get _hasActiveFilters =>
      _search.text.trim().isNotEmpty || _category != 'Todas' || _status != 'Todos' || _progress != 'Todos';

  void _clearFilters() {
    _search.clear();
    setState(() {
      _category = 'Todas';
      _status = 'Todos';
      _progress = 'Todos';
    });
  }

  Future<void> _openDiscoveryForm({Discovery? existing}) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final description = TextEditingController(text: existing?.description ?? '');
    final region = TextEditingController(text: existing?.region ?? '');
    final instructions = TextEditingController(text: existing?.instructions ?? '');
    final source = TextEditingController(text: existing?.source ?? '');
    String category = existing?.category ?? 'Locais';
    if (!discoveryCategories.contains(category)) category = 'Locais';
    String status = existing?.status ?? 'investigacao';

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          backgroundColor: _panel,
          title: Text(existing == null ? 'Nova descoberta' : 'Editar descoberta'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: title, decoration: const InputDecoration(labelText: 'Nome *')),
                const SizedBox(height: 10),
                TextField(controller: description, maxLines: 3, decoration: const InputDecoration(labelText: 'Descrição')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Categoria'),
                  items: discoveryCategories.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: (v) => refreshDialog(() => category = v ?? category),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'Classificação'),
                  items: const [
                    DropdownMenuItem(value: 'confirmado', child: Text('Confirmado')),
                    DropdownMenuItem(value: 'investigacao', child: Text('Em investigação')),
                    DropdownMenuItem(value: 'teoria', child: Text('Teoria')),
                  ],
                  onChanged: (v) => refreshDialog(() => status = v ?? status),
                ),
                const SizedBox(height: 10),
                TextField(controller: region, decoration: const InputDecoration(labelText: 'Região (opcional)')),
                const SizedBox(height: 10),
                TextField(controller: instructions, maxLines: 3, decoration: const InputDecoration(labelText: 'Como encontrar / observações')),
                const SizedBox(height: 10),
                TextField(controller: source, decoration: const InputDecoration(labelText: 'Fonte / referência (opcional)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Salvar')),
          ],
        ),
      ),
    );

    if (saved == true && title.text.trim().isNotEmpty) {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final trimmedSource = source.text.trim().isEmpty ? null : source.text.trim();
      if (existing == null) {
        await AppDatabase.instance.insert(
          Discovery(
            title: title.text.trim(),
            description: description.text.trim(),
            category: category,
            status: status,
            region: region.text.trim(),
            instructions: instructions.text.trim(),
            source: trimmedSource,
            updatedAt: today,
          ),
        );
      } else {
        await AppDatabase.instance.update(
          existing.copyWith(
            title: title.text.trim(),
            description: description.text.trim(),
            category: category,
            status: status,
            region: region.text.trim(),
            instructions: instructions.text.trim(),
            source: trimmedSource,
            updatedAt: today,
          ),
        );
      }
      widget.onDataChanged();
    }
    title.dispose();
    description.dispose();
    region.dispose();
    instructions.dispose();
    source.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Header(title: 'DESCOBERTAS', subtitle: 'BANCO DE DADOS DE LEONIDA'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Buscar veículo, mistério, local...',
                suffixIcon: _search.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text(_categories[i]),
                selected: _category == _categories[i],
                onSelected: (_) => setState(() => _category = _categories[i]),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _CompactFilterDropdown(
                    value: _status,
                    items: const {
                      'Todos': 'Status: Todos',
                      'confirmado': 'Confirmado',
                      'investigacao': 'Em investigação',
                      'teoria': 'Teoria',
                    },
                    onChanged: (v) => setState(() => _status = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CompactFilterDropdown(
                    value: _progress,
                    items: const {
                      'Todos': 'Progresso: Todos',
                      'pendente': 'Pendente',
                      'encontrado': 'Encontrado',
                      'concluido': 'Concluído',
                    },
                    onChanged: (v) => setState(() => _progress = v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: FutureBuilder<List<Discovery>>(
              future: _load(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snap.data ?? [];
                if (items.isEmpty) {
                  if (_hasActiveFilters) {
                    return _EmptyState(
                      icon: Icons.filter_alt_off,
                      title: 'Nenhum resultado encontrado',
                      message: 'Nenhuma descoberta corresponde aos filtros atuais.',
                      actionLabel: 'Limpar filtros',
                      onAction: _clearFilters,
                    );
                  }
                  return const _EmptyState(
                    icon: Icons.travel_explore,
                    title: 'Nenhuma descoberta cadastrada',
                    message: 'Use o botão + para cadastrar novas descobertas manualmente com fonte e nível de confirmação.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 84),
                  itemCount: items.length,
                  itemBuilder: (_, i) => DiscoveryTile(
                    item: items[i],
                    onChanged: widget.onDataChanged,
                    onEdit: () => _openDiscoveryForm(existing: items[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      Positioned(
        right: 18,
        bottom: 18,
        child: FloatingActionButton(
          backgroundColor: _pink,
          foregroundColor: Colors.white,
          onPressed: () => _openDiscoveryForm(),
          child: const Icon(Icons.add),
        ),
      ),
    ],
  );
}

class _CompactFilterDropdown extends StatelessWidget {
  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;
  const _CompactFilterDropdown({required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12)),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        isExpanded: true,
        value: value,
        dropdownColor: _panel,
        style: const TextStyle(fontSize: 12, color: Colors.white),
        items: items.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))).toList(),
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    ),
  );
}

class FavoritesScreen extends StatefulWidget {
  final ValueNotifier<int> refreshTick;
  final VoidCallback onDataChanged;
  const FavoritesScreen({super.key, required this.refreshTick, required this.onDataChanged});
  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    widget.refreshTick.addListener(_onExternalRefresh);
  }

  void _onExternalRefresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.refreshTick.removeListener(_onExternalRefresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _Header(title: 'FAVORITOS', subtitle: 'SUA LISTA PESSOAL'),
      Expanded(
        child: FutureBuilder<List<Discovery>>(
          future: AppDatabase.instance.all(favoritesOnly: true),
          builder: (context, snap) {
            final items = snap.data ?? [];
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (items.isEmpty) {
              return const _EmptyState(
                icon: Icons.bookmark_border,
                title: 'Sem favoritos por enquanto',
                message: 'Marque descobertas com a estrela para encontrá-las rapidamente aqui.',
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (_, i) => DiscoveryTile(item: items[i], onChanged: widget.onDataChanged),
            );
          },
        ),
      ),
    ],
  );
}

class ProgressScreen extends StatefulWidget {
  final ValueNotifier<int> refreshTick;
  final VoidCallback onDataChanged;
  const ProgressScreen({super.key, required this.refreshTick, required this.onDataChanged});
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  @override
  void initState() {
    super.initState();
    widget.refreshTick.addListener(_onExternalRefresh);
  }

  void _onExternalRefresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.refreshTick.removeListener(_onExternalRefresh);
    super.dispose();
  }

  Future<void> _showHistory() async {
    final rows = await AppDatabase.instance.history();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: _panel,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('HISTÓRICO DO CATÁLOGO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
              const SizedBox(height: 12),
              if (rows.isEmpty)
                const Text('Nenhum registro de importação.', style: TextStyle(color: Colors.white60))
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const Divider(color: Colors.white10),
                    itemBuilder: (_, i) {
                      final r = rows[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(r['note']?.toString() ?? ''),
                        subtitle: Text(
                          '${r['created_at']} • ${r['items_count']} itens',
                          style: const TextStyle(fontSize: 11, color: Colors.white54),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmResetProgress() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('Zerar progresso?'),
        content: const Text('Todas as descobertas voltarão para o estado Pendente. Seus favoritos serão mantidos.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Zerar')),
        ],
      ),
    );
    if (confirmed == true) {
      await AppDatabase.instance.resetProgress();
      widget.onDataChanged();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, int>>(
    future: AppDatabase.instance.stats(),
    builder: (context, snap) {
      final s = snap.data ?? {'total': 0, 'visited': 0, 'found': 0, 'pending': 0, 'favorites': 0};
      final total = s['total']!;
      final done = s['visited']!;
      final pct = total == 0 ? 0.0 : done / total;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Header(title: 'PROGRESSO', subtitle: 'SEU ARQUIVO DE EXPLORAÇÃO'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF31172E), Color(0xFF1C1A2A)]),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _pink.withValues(alpha: .3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('LEONIDA EXPLORADA', style: TextStyle(color: Colors.white70, letterSpacing: 1.3, fontSize: 11)),
                      const SizedBox(height: 12),
                      Text('${(pct * 100).round()}%', style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(value: pct, minHeight: 9, backgroundColor: Colors.white12, color: _pink),
                      ),
                      const SizedBox(height: 10),
                      Text('$done de $total descobertas concluídas', style: const TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _StatCard(label: 'CADASTRADAS', value: '$total', icon: Icons.explore)),
                    const SizedBox(width: 10),
                    Expanded(child: _StatCard(label: 'FAVORITAS', value: '${s['favorites']}', icon: Icons.star)),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _StatCard(label: 'ENCONTRADAS', value: '${s['found']}', icon: Icons.search)),
                    const SizedBox(width: 10),
                    Expanded(child: _StatCard(label: 'PENDENTES', value: '${s['pending']}', icon: Icons.flag_outlined)),
                  ],
                ),
                const SizedBox(height: 18),
                const Text('O progresso é salvo localmente no aparelho e funciona offline.', style: TextStyle(color: Colors.white54, height: 1.5)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _showHistory,
                        icon: const Icon(Icons.history),
                        label: const Text('Histórico do catálogo'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _confirmResetProgress,
                        icon: const Icon(Icons.restart_alt, color: _orange),
                        label: const Text('Zerar progresso'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text('PROGRESSO POR CATEGORIA', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1, color: _pink)),
                const SizedBox(height: 8),
                FutureBuilder<Map<String, Map<String, int>>>(
                  future: AppDatabase.instance.categoryStats(),
                  builder: (context, categorySnap) {
                    final groups = categorySnap.data ?? {};
                    return Column(
                      children: groups.entries.map((entry) {
                        final count = entry.value.values.fold<int>(0, (a, b) => a + b);
                        final completed = entry.value['concluido'] ?? 0;
                        final found = entry.value['encontrado'] ?? 0;
                        final ratio = count == 0 ? 0.0 : completed / count;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(13)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold))),
                                  Text('$completed/$count', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: LinearProgressIndicator(value: ratio, minHeight: 6, backgroundColor: Colors.white12, color: _pink),
                              ),
                              const SizedBox(height: 5),
                              Text('$found encontradas • ${entry.value['pendente'] ?? 0} pendentes', style: const TextStyle(fontSize: 10, color: Colors.white54)),
                            ],
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class DiscoveryTile extends StatelessWidget {
  final Discovery item;
  final VoidCallback onChanged;
  final VoidCallback? onEdit;
  const DiscoveryTile({super.key, required this.item, required this.onChanged, this.onEdit});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: _panel,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white10),
    ),
    child: ListTile(
      onTap: () => _showDetails(context),
      title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Text(
          '${item.category} • ${_statusLabel(item.status)} • ${_progressLabel(item.progressState)}\n${item.description}',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white60, height: 1.35),
        ),
      ),
      isThreeLine: true,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(item.favorite ? Icons.star : Icons.star_border, color: item.favorite ? _orange : Colors.white54),
            onPressed: () async {
              if (item.id != null) await AppDatabase.instance.setFavorite(item.id!, !item.favorite);
              onChanged();
            },
          ),
          IconButton(
            tooltip: 'Alterar progresso',
            visualDensity: VisualDensity.compact,
            icon: Icon(_progressIcon(item.progressState), color: _progressColor(item.progressState)),
            onPressed: () async {
              if (item.id != null) {
                final next = switch (item.progressState) {
                  'pendente' => 'encontrado',
                  'encontrado' => 'concluido',
                  _ => 'pendente',
                };
                await AppDatabase.instance.setProgressState(item.id!, next);
              }
              onChanged();
            },
          ),
        ],
      ),
    ),
  );

  void _showDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(item.title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900))),
                    if (onEdit != null)
                      IconButton(
                        tooltip: 'Editar',
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          onEdit!();
                        },
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    if (item.id != null)
                      IconButton(
                        tooltip: 'Excluir',
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: sheetContext,
                            builder: (dCtx) => AlertDialog(
                              backgroundColor: _panel,
                              title: const Text('Excluir descoberta?'),
                              content: Text('Remover "${item.title}" do banco local?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('Cancelar')),
                                FilledButton(onPressed: () => Navigator.pop(dCtx, true), child: const Text('Excluir')),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await AppDatabase.instance.delete(item.id!);
                            if (sheetContext.mounted) Navigator.pop(sheetContext);
                            onChanged();
                          }
                        },
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      ),
                    IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text(item.category)),
                    Chip(label: Text(_statusLabel(item.status))),
                    if (item.region.isNotEmpty) Chip(label: Text(item.region)),
                  ],
                ),
                if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: CachedNetworkImage(
                        imageUrl: item.imageUrl!,
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                Text(item.description, style: const TextStyle(color: Colors.white70, height: 1.5)),
                if (item.instructions != null && item.instructions!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('DETALHES / COMO ENCONTRAR', style: TextStyle(color: _orange, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1)),
                  const SizedBox(height: 6),
                  Text(item.instructions!, style: const TextStyle(color: Colors.white70, height: 1.5)),
                ],
                if (item.latitude != null && item.longitude != null) ...[
                  const SizedBox(height: 12),
                  Text('Coordenadas: ${item.latitude}, ${item.longitude}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ] else
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('Coordenadas exatas ainda não cadastradas.', style: TextStyle(color: _orange, fontSize: 12)),
                  ),
                const SizedBox(height: 18),
                const Text('MEU PROGRESSO', style: TextStyle(color: _pink, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _progressAction(sheetContext, 'Pendente', 'pendente', item),
                    _progressAction(sheetContext, 'Encontrado', 'encontrado', item),
                    _progressAction(sheetContext, 'Concluído', 'concluido', item),
                  ],
                ),
                if (item.source != null && item.source!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('FONTE', style: TextStyle(color: _pink, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1)),
                  const SizedBox(height: 5),
                  SelectableText(item.source!, style: const TextStyle(color: Colors.lightBlueAccent, fontSize: 12)),
                ],
                if (item.updatedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text('Atualizado em ${item.updatedAt}', style: const TextStyle(color: Colors.white38, fontSize: 10)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _progressAction(BuildContext context, String label, String state, Discovery item) => ChoiceChip(
    label: Text(label),
    selected: item.progressState == state,
    onSelected: (_) async {
      if (item.id != null) await AppDatabase.instance.setProgressState(item.id!, state);
      if (context.mounted) Navigator.pop(context);
      onChanged();
    },
  );

  String _statusLabel(String s) => switch (s) {
    'confirmado' => 'Confirmado',
    'investigacao' => 'Em investigação',
    _ => 'Teoria',
  };
}

IconData _progressIcon(String state) => switch (state) {
  'pendente' => Icons.radio_button_unchecked,
  'encontrado' => Icons.travel_explore,
  _ => Icons.check_circle,
};

Color _progressColor(String state) => switch (state) {
  'pendente' => Colors.white54,
  'encontrado' => _orange,
  _ => _pink,
};

String _progressLabel(String state) => switch (state) {
  'pendente' => 'Pendente',
  'encontrado' => 'Encontrado',
  _ => 'Concluído',
};

class _Header extends StatelessWidget {
  final String title, subtitle;
  const _Header({required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 2)),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(fontSize: 10, color: _pink, letterSpacing: 2, fontWeight: FontWeight.bold)),
      ],
    ),
  );
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _EmptyState({required this.icon, required this.title, required this.message, this.actionLabel, this.onAction});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 52, color: _pink),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(message, style: const TextStyle(color: Colors.white60, height: 1.5), textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    ),
  );
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const _StatCard({required this.label, required this.value, required this.icon});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _orange),
        const SizedBox(height: 10),
        Text(value, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
        Text(label, style: const TextStyle(fontSize: 9, color: Colors.white54, letterSpacing: 1)),
      ],
    ),
  );
}
