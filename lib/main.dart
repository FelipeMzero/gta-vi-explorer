import 'package:cached_network_image/cached_network_image.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config.dart';
import 'data/app_database.dart';
import 'data/discovery.dart';
import 'data/leonida_regions.dart';
import 'data/map_pin.dart';

const _seedColor = Color(0xFFFF4FA3);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.instance.bootstrapCatalog();
  runApp(const GtaExplorerApp());
}

class MapFocusRequest {
  final String title;
  final String subtitle;
  final double relX;
  final double relY;
  final double zoomScale;
  final String? regionFilter;
  final bool isPersonalPin;

  const MapFocusRequest({
    required this.title,
    required this.subtitle,
    required this.relX,
    required this.relY,
    required this.zoomScale,
    this.regionFilter,
    this.isPersonalPin = false,
  });
}

class GtaExplorerApp extends StatelessWidget {
  const GtaExplorerApp({super.key});

  ThemeData _buildTheme(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Outfit',
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final lightScheme = (lightDynamic ?? ColorScheme.fromSeed(seedColor: _seedColor, brightness: Brightness.light)).harmonized();
        final darkScheme = (darkDynamic ?? ColorScheme.fromSeed(seedColor: _seedColor, brightness: Brightness.dark)).harmonized();
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'GTA VI Explorer',
          themeMode: ThemeMode.system,
          theme: _buildTheme(lightScheme),
          darkTheme: _buildTheme(darkScheme),
          home: const HomeShell(),
        );
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final ValueNotifier<int> _refreshTick = ValueNotifier(0);
  final ValueNotifier<MapFocusRequest?> _mapFocus = ValueNotifier(null);
  final ValueNotifier<String?> _regionFilterJump = ValueNotifier(null);

  void _notifyChanged() => _refreshTick.value++;

  Future<void> _openOnMap(Discovery item) async {
    MapPin? linkedPin;
    if (item.id != null) {
      linkedPin = await AppDatabase.instance.pinForDiscovery(item.id!);
    }
    if (linkedPin != null) {
      _mapFocus.value = MapFocusRequest(
        title: item.title,
        subtitle: 'Pin pessoal salvo no mapa',
        relX: linkedPin.relX,
        relY: linkedPin.relY,
        zoomScale: 3.2,
        isPersonalPin: true,
      );
    } else {
      final region = matchRegionForDiscovery(item);
      _mapFocus.value = MapFocusRequest(
        title: item.title,
        subtitle: 'Região estimada: ${region.name} (${region.county})',
        relX: region.relX,
        relY: region.relY,
        zoomScale: region.zoomScale,
        regionFilter: region.name,
      );
    }
    if (mounted) setState(() => _index = 0);
  }

  void _openDiscoveriesForRegion(String regionName) {
    _regionFilterJump.value = regionName;
    setState(() => _index = 1);
  }

  @override
  void dispose() {
    _refreshTick.dispose();
    _mapFocus.dispose();
    _regionFilterJump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      MapScreen(
        mapFocus: _mapFocus,
        refreshTick: _refreshTick,
        onPinsChanged: _notifyChanged,
        onOpenRegionDiscoveries: _openDiscoveriesForRegion,
      ),
      DiscoveriesScreen(
        refreshTick: _refreshTick,
        regionJump: _regionFilterJump,
        onDataChanged: _notifyChanged,
        onShowOnMap: _openOnMap,
      ),
      FavoritesScreen(
        refreshTick: _refreshTick,
        onDataChanged: _notifyChanged,
        onShowOnMap: _openOnMap,
      ),
      ProgressScreen(
        refreshTick: _refreshTick,
        onDataChanged: _notifyChanged,
      ),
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
  final ValueNotifier<MapFocusRequest?> mapFocus;
  final ValueNotifier<int> refreshTick;
  final VoidCallback onPinsChanged;
  final ValueChanged<String> onOpenRegionDiscoveries;

  const MapScreen({
    super.key,
    required this.mapFocus,
    required this.refreshTick,
    required this.onPinsChanged,
    required this.onOpenRegionDiscoveries,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _Header(title: 'LEONIDA', subtitle: 'MAPA OFICIAL INTERATIVO'),
      Expanded(
        child: OfficialLeonidaMapScreen(
          mapFocus: mapFocus,
          refreshTick: refreshTick,
          onPinsChanged: onPinsChanged,
          onOpenRegionDiscoveries: onOpenRegionDiscoveries,
        ),
      ),
    ],
  );
}

class OfficialLeonidaMapScreen extends StatefulWidget {
  final ValueNotifier<MapFocusRequest?> mapFocus;
  final ValueNotifier<int> refreshTick;
  final VoidCallback onPinsChanged;
  final ValueChanged<String> onOpenRegionDiscoveries;

  const OfficialLeonidaMapScreen({
    super.key,
    required this.mapFocus,
    required this.refreshTick,
    required this.onPinsChanged,
    required this.onOpenRegionDiscoveries,
  });

  @override
  State<OfficialLeonidaMapScreen> createState() => _OfficialLeonidaMapScreenState();
}

class _OfficialLeonidaMapScreenState extends State<OfficialLeonidaMapScreen> with SingleTickerProviderStateMixin {
  final TransformationController _controller = TransformationController();
  final GlobalKey _imageKey = GlobalKey();
  late final AnimationController _animController;
  Animation<Matrix4>? _matrixAnimation;

  int _retrySeed = 0;
  double _currentScale = 1.0;
  bool _pinMode = false;
  List<MapPin> _pins = [];
  LeonidaRegion? _selectedRegion;
  MapFocusRequest? _activeFocus;
  Offset? _doubleTapLocalPos;
  Size _viewportSize = Size.zero;

  static const double _posterWidth = 1500.0;
  static const double _posterFallbackHeight = 1000.0;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 380))
      ..addListener(() {
        if (_matrixAnimation != null) {
          _controller.value = _matrixAnimation!.value;
        }
      });
    _controller.addListener(_onTransformChanged);
    widget.mapFocus.addListener(_onExternalFocus);
    widget.refreshTick.addListener(_loadPins);
    _loadPins();
  }

  Future<void> _loadPins() async {
    final loaded = await AppDatabase.instance.pins();
    if (mounted) setState(() => _pins = loaded);
  }

  void _onTransformChanged() {
    final scale = _controller.value.getMaxScaleOnAxis();
    if ((scale - _currentScale).abs() > 0.05 && mounted) {
      setState(() => _currentScale = scale);
    }
  }

  void _onExternalFocus() {
    final req = widget.mapFocus.value;
    if (req == null) return;
    setState(() {
      _activeFocus = req;
      _selectedRegion = req.regionFilter != null
          ? leonidaRegions.cast<LeonidaRegion?>().firstWhere(
              (r) => r?.name == req.regionFilter,
              orElse: () => null,
            )
          : null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animateToRelativePoint(req.relX, req.relY, req.zoomScale);
    });
  }

  Size get _imageSize {
    final box = _imageKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && box.size.height > 100) {
      return box.size;
    }
    return const Size(_posterWidth, _posterFallbackHeight);
  }

  void _animateToMatrix(Matrix4 target) {
    _matrixAnimation = Matrix4Tween(begin: _controller.value.clone(), end: target).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward(from: 0);
  }

  void _animateToRelativePoint(double relX, double relY, double targetScale) {
    final size = _imageSize;
    final vp = _viewportSize.isEmpty ? const Size(380, 560) : _viewportSize;
    final clampedScale = targetScale.clamp(0.5, 7.0);
    final px = relX * size.width;
    final py = relY * size.height;
    final tx = (vp.width / 2) - (px * clampedScale);
    final ty = (vp.height / 2) - (py * clampedScale);
    final target = Matrix4.identity()
      ..translateByDouble(tx, ty, 0, 1)
      ..scaleByDouble(clampedScale, clampedScale, clampedScale, 1);
    _animateToMatrix(target);
  }

  void _zoomBy(double factor) {
    final currentScale = _controller.value.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(0.5, 7.0);
    final appliedFactor = nextScale / currentScale;
    final vp = _viewportSize.isEmpty ? const Size(380, 560) : _viewportSize;
    final focal = vp.center(Offset.zero);
    final matrix = _controller.value.clone()
      ..translateByDouble(focal.dx, focal.dy, 0, 1)
      ..scaleByDouble(appliedFactor, appliedFactor, appliedFactor, 1)
      ..translateByDouble(-focal.dx, -focal.dy, 0, 1);
    _animateToMatrix(matrix);
  }

  void _handleDoubleTap() {
    final pos = _doubleTapLocalPos;
    if (pos == null) return;
    if (_currentScale > 1.8) {
      _resetView();
      return;
    }
    final scenePoint = _controller.toScene(pos);
    const targetScale = 2.8;
    final tx = pos.dx - scenePoint.dx * targetScale;
    final ty = pos.dy - scenePoint.dy * targetScale;
    final target = Matrix4.identity()
      ..translateByDouble(tx, ty, 0, 1)
      ..scaleByDouble(targetScale, targetScale, targetScale, 1);
    _animateToMatrix(target);
  }

  void _resetView() {
    setState(() {
      _selectedRegion = null;
      _activeFocus = null;
    });
    _animateToMatrix(Matrix4.identity());
  }

  void _selectRegion(LeonidaRegion region) {
    setState(() {
      _selectedRegion = region;
      _activeFocus = MapFocusRequest(
        title: region.name,
        subtitle: region.county,
        relX: region.relX,
        relY: region.relY,
        zoomScale: region.zoomScale,
        regionFilter: region.name,
      );
    });
    _animateToRelativePoint(region.relX, region.relY, region.zoomScale);
  }

  Future<void> _handleMapTapForPin(TapUpDetails details) async {
    if (!_pinMode) return;
    final scenePoint = _controller.toScene(details.localPosition);
    final size = _imageSize;
    final relX = (scenePoint.dx / size.width).clamp(0.02, 0.98);
    final relY = (scenePoint.dy / size.height).clamp(0.02, 0.98);
    setState(() => _pinMode = false);

    final labelCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final allDiscoveries = await AppDatabase.instance.all();
    int? selectedDiscoveryId;

    if (!mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, refreshDialog) => AlertDialog(
          title: const Text('Novo pin pessoal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Título do marcador *')),
                const SizedBox(height: 10),
                TextField(controller: noteCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Observação (opcional)')),
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  initialValue: selectedDiscoveryId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Vincular a descoberta (opcional)'),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('Nenhuma')),
                    ...allDiscoveries.take(80).map(
                      (d) => DropdownMenuItem<int?>(
                        value: d.id,
                        child: Text(d.title, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    refreshDialog(() {
                      selectedDiscoveryId = v;
                      if (v != null && labelCtrl.text.trim().isEmpty) {
                        final match = allDiscoveries.firstWhere((d) => d.id == v);
                        labelCtrl.text = match.title;
                      }
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogCtx, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialogCtx, true), child: const Text('Salvar pin')),
          ],
        ),
      ),
    );

    if (saved == true && labelCtrl.text.trim().isNotEmpty) {
      await AppDatabase.instance.insertPin(
        MapPin(
          label: labelCtrl.text.trim(),
          note: noteCtrl.text.trim(),
          relX: relX,
          relY: relY,
          discoveryId: selectedDiscoveryId,
          createdAt: DateTime.now().toIso8601String().substring(0, 10),
        ),
      );
      await _loadPins();
      widget.onPinsChanged();
    }
    labelCtrl.dispose();
    noteCtrl.dispose();
  }

  void _showPinSheet(MapPin pin) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.push_pin, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(pin.label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
                  IconButton(
                    tooltip: 'Excluir pin',
                    onPressed: () async {
                      if (pin.id != null) {
                        await AppDatabase.instance.deletePin(pin.id!);
                        await _loadPins();
                        widget.onPinsChanged();
                      }
                      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    },
                    icon: Icon(Icons.delete_outline, color: cs.error),
                  ),
                ],
              ),
              if (pin.note.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(pin.note, style: TextStyle(color: cs.onSurfaceVariant)),
              ],
              const SizedBox(height: 8),
              Text(
                'Marcador pessoal (${(pin.relX * 100).round()}%, ${(pin.relY * 100).round()}%) • ${pin.createdAt}',
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    widget.mapFocus.removeListener(_onExternalFocus);
    widget.refreshTick.removeListener(_loadPins);
    _controller.removeListener(_onTransformChanged);
    _controller.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final imgSize = _imageSize;

    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: leonidaRegions.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final region = leonidaRegions[i];
              final selected = _selectedRegion?.id == region.id;
              return ActionChip(
                avatar: Icon(Icons.place_outlined, size: 16, color: selected ? cs.onPrimaryContainer : cs.primary),
                backgroundColor: selected ? cs.primaryContainer : cs.surfaceContainerHigh,
                label: Text(region.name, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
                onPressed: () => _selectRegion(region),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  _viewportSize = constraints.biggest;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: GestureDetector(
                          onDoubleTapDown: (d) => _doubleTapLocalPos = d.localPosition,
                          onDoubleTap: _handleDoubleTap,
                          onTapUp: _pinMode ? _handleMapTapForPin : null,
                          child: Container(
                            color: cs.surfaceContainer,
                            child: InteractiveViewer(
                              transformationController: _controller,
                              minScale: .5,
                              maxScale: 7,
                              panEnabled: !_pinMode,
                              scaleEnabled: true,
                              constrained: false,
                              child: Stack(
                                children: [
                                  CachedNetworkImage(
                                    key: _imageKey,
                                    imageUrl: '${AppConfig.officialMapImageUrl}&r=$_retrySeed',
                                    width: _posterWidth,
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
                                              Icon(Icons.map_outlined, size: 46, color: cs.tertiary),
                                              const SizedBox(height: 12),
                                              const Text(
                                                'O mapa precisa ser carregado uma primeira vez com internet. Depois de armazenado em cache, pode voltar a abrir offline.',
                                                textAlign: TextAlign.center,
                                              ),
                                              const SizedBox(height: 14),
                                              FilledButton.icon(
                                                onPressed: () async {
                                                  await CachedNetworkImage.evictFromCache('${AppConfig.officialMapImageUrl}&r=$_retrySeed');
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
                                  if (_activeFocus != null)
                                    Positioned(
                                      left: (_activeFocus!.relX * imgSize.width) - 28,
                                      top: (_activeFocus!.relY * imgSize.height) - 28,
                                      child: IgnorePointer(
                                        child: Container(
                                          width: 56,
                                          height: 56,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: cs.primary.withValues(alpha: .22),
                                            border: Border.all(color: cs.primary, width: 2.5),
                                          ),
                                          child: Icon(
                                            _activeFocus!.isPersonalPin ? Icons.push_pin : Icons.my_location,
                                            color: cs.primary,
                                            size: 24,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ..._pins.map((pin) => Positioned(
                                    left: (pin.relX * imgSize.width) - 18,
                                    top: (pin.relY * imgSize.height) - 34,
                                    child: GestureDetector(
                                      onTap: () => _showPinSheet(pin),
                                      child: Tooltip(
                                        message: pin.label,
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: cs.tertiaryContainer,
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(color: cs.tertiary, width: 1.5),
                                          ),
                                          child: Icon(Icons.push_pin, size: 18, color: cs.onTertiaryContainer),
                                        ),
                                      ),
                                    ),
                                  )),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        top: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHigh.withValues(alpha: .92),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _pinMode
                                ? 'TOQUE NO MAPA PARA FIXAR UM PIN PESSOAL'
                                : 'LEONIDA • ${_currentScale.toStringAsFixed(1)}x • DUPLO TOQUE ZOOM',
                            style: TextStyle(
                              color: _pinMode ? cs.tertiary : cs.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: .7,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 12,
                        bottom: _selectedRegion != null || _activeFocus != null ? 132 : 16,
                        child: Column(
                          children: [
                            _MapControlButton(
                              icon: _pinMode ? Icons.close : Icons.add_location_alt_outlined,
                              tooltip: _pinMode ? 'Cancelar pin' : 'Fixar pin pessoal',
                              highlight: _pinMode,
                              onPressed: () => setState(() => _pinMode = !_pinMode),
                            ),
                            const SizedBox(height: 8),
                            _MapControlButton(icon: Icons.add, tooltip: 'Aproximar', onPressed: () => _zoomBy(1.35)),
                            const SizedBox(height: 8),
                            _MapControlButton(icon: Icons.remove, tooltip: 'Afastar', onPressed: () => _zoomBy(0.75)),
                            const SizedBox(height: 8),
                            _MapControlButton(icon: Icons.center_focus_strong, tooltip: 'Centralizar', onPressed: _resetView),
                          ],
                        ),
                      ),
                      if (_selectedRegion != null || _activeFocus != null)
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 12,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHigh.withValues(alpha: .95),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: cs.outlineVariant.withValues(alpha: .4)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _activeFocus?.title ?? _selectedRegion!.name,
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _activeFocus?.subtitle ?? '${_selectedRegion!.county} • ${_selectedRegion!.summary}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (_selectedRegion != null)
                                  FilledButton(
                                    onPressed: () => widget.onOpenRegionDiscoveries(_selectedRegion!.name),
                                    child: const Text('Ver itens'),
                                  ),
                                IconButton(
                                  onPressed: () => setState(() {
                                    _selectedRegion = null;
                                    _activeFocus = null;
                                  }),
                                  icon: const Icon(Icons.close, size: 18),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool highlight;
  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.highlight = false,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: highlight ? cs.tertiaryContainer : cs.surfaceContainerHigh.withValues(alpha: .92),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: highlight ? cs.onTertiaryContainer : cs.onSurface),
      ),
    );
  }
}

class DiscoveriesScreen extends StatefulWidget {
  final ValueNotifier<int> refreshTick;
  final ValueNotifier<String?> regionJump;
  final VoidCallback onDataChanged;
  final Future<void> Function(Discovery item) onShowOnMap;

  const DiscoveriesScreen({
    super.key,
    required this.refreshTick,
    required this.regionJump,
    required this.onDataChanged,
    required this.onShowOnMap,
  });
  @override
  State<DiscoveriesScreen> createState() => _DiscoveriesScreenState();
}

class _DiscoveriesScreenState extends State<DiscoveriesScreen> {
  final _search = TextEditingController();
  String _category = 'Todas';
  String _status = 'Todos';
  String _progress = 'Todos';
  String _region = 'Todas';
  final _categories = const ['Todas', ...discoveryCategories];
  final _regionOptions = [
    'Todas',
    ...leonidaRegions.map((r) => r.name),
  ];

  @override
  void initState() {
    super.initState();
    widget.refreshTick.addListener(_onExternalRefresh);
    widget.regionJump.addListener(_onRegionJump);
  }

  void _onExternalRefresh() {
    if (mounted) setState(() {});
  }

  void _onRegionJump() {
    final r = widget.regionJump.value;
    if (r != null && mounted) {
      setState(() {
        _region = _regionOptions.contains(r) ? r : 'Todas';
        _category = 'Todas';
      });
    }
  }

  @override
  void dispose() {
    widget.refreshTick.removeListener(_onExternalRefresh);
    widget.regionJump.removeListener(_onRegionJump);
    _search.dispose();
    super.dispose();
  }

  Future<List<Discovery>> _load() => AppDatabase.instance.all(
    query: _search.text,
    category: _category,
    status: _status,
    progressState: _progress,
    region: _region,
  );

  bool get _hasActiveFilters =>
      _search.text.trim().isNotEmpty ||
      _category != 'Todas' ||
      _status != 'Todos' ||
      _progress != 'Todos' ||
      _region != 'Todas';

  void _clearFilters() {
    _search.clear();
    setState(() {
      _category = 'Todas';
      _status = 'Todos';
      _progress = 'Todos';
      _region = 'Todas';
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
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Categoria'),
                  items: discoveryCategories.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: (v) => refreshDialog(() => category = v ?? category),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: status,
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
                    value: _region,
                    items: {
                      for (final r in _regionOptions) r: r == 'Todas' ? 'Região: Todas' : r,
                    },
                    onChanged: (v) => setState(() => _region = v),
                  ),
                ),
                const SizedBox(width: 8),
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
                    onShowOnMap: () => widget.onShowOnMap(items[i]),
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
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          borderRadius: BorderRadius.circular(20),
          dropdownColor: cs.surfaceContainerHigh,
          style: TextStyle(fontSize: 11.5, color: cs.onSurface, fontFamily: 'Outfit'),
          items: items.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))).toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class FavoritesScreen extends StatefulWidget {
  final ValueNotifier<int> refreshTick;
  final VoidCallback onDataChanged;
  final Future<void> Function(Discovery item) onShowOnMap;

  const FavoritesScreen({
    super.key,
    required this.refreshTick,
    required this.onDataChanged,
    required this.onShowOnMap,
  });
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
              itemBuilder: (_, i) => DiscoveryTile(
                item: items[i],
                onChanged: widget.onDataChanged,
                onShowOnMap: () => widget.onShowOnMap(items[i]),
              ),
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
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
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
                Text('Nenhum registro de importação.', style: TextStyle(color: cs.onSurfaceVariant))
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => Divider(color: cs.outlineVariant),
                    itemBuilder: (_, i) {
                      final r = rows[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(r['note']?.toString() ?? ''),
                        subtitle: Text(
                          '${r['created_at']} • ${r['items_count']} itens',
                          style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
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

  Future<void> _openBackupDialog() async {
    final exported = await AppDatabase.instance.exportBackupJson();
    if (!mounted) return;
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Backup / Restaurar'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Copie seu backup local (favoritos, progresso e pins) ou cole um JSON para restaurar.'),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: exported));
                  if (dialogCtx.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup copiado para a área de transferência.')));
                  }
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copiar backup JSON'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: ctrl,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Colar JSON para restaurar'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Fechar')),
          FilledButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              try {
                final count = await AppDatabase.instance.importBackupJson(ctrl.text.trim());
                widget.onDataChanged();
                if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$count registros restaurados.')));
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('JSON de backup inválido.')));
                }
              }
            },
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _confirmResetProgress() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FutureBuilder<Map<String, int>>(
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
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [cs.primaryContainer, cs.secondaryContainer],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('LEONIDA EXPLORADA', style: TextStyle(color: cs.onPrimaryContainer.withValues(alpha: .8), letterSpacing: 1.3, fontSize: 11, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        Text('${(pct * 100).round()}%', style: TextStyle(fontSize: 46, fontWeight: FontWeight.w900, color: cs.onPrimaryContainer)),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: LinearProgressIndicator(
                            value: pct,
                            minHeight: 10,
                            backgroundColor: cs.onPrimaryContainer.withValues(alpha: .16),
                            color: cs.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text('$done de $total descobertas concluídas', style: TextStyle(color: cs.onPrimaryContainer.withValues(alpha: .85))),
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
                  Text('O progresso é salvo localmente no aparelho e funciona offline.', style: TextStyle(color: cs.onSurfaceVariant, height: 1.5)),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _showHistory,
                        icon: const Icon(Icons.history),
                        label: const Text('Histórico'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openBackupDialog,
                        icon: const Icon(Icons.save_alt),
                        label: const Text('Backup / Restaurar'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _confirmResetProgress,
                        icon: Icon(Icons.restart_alt, color: cs.tertiary),
                        label: const Text('Zerar progresso'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text('PROGRESSO POR CATEGORIA', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1, color: cs.primary)),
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
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainer,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold))),
                                    Text('$completed/$count', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 7,
                                    backgroundColor: cs.surfaceContainerHighest,
                                    color: cs.primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text('$found encontradas • ${entry.value['pendente'] ?? 0} pendentes', style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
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
}

class DiscoveryTile extends StatelessWidget {
  final Discovery item;
  final VoidCallback onChanged;
  final VoidCallback? onEdit;
  final VoidCallback? onShowOnMap;

  const DiscoveryTile({
    super.key,
    required this.item,
    required this.onChanged,
    this.onEdit,
    this.onShowOnMap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: .35)),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        onTap: () => _showDetails(context),
        title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${item.category} • ${_statusLabel(item.status)} • ${_progressLabel(item.progressState)}\n${item.description}',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: cs.onSurfaceVariant, height: 1.35),
          ),
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(item.favorite ? Icons.star : Icons.star_border, color: item.favorite ? cs.tertiary : cs.onSurfaceVariant),
              onPressed: () async {
                if (item.id != null) await AppDatabase.instance.setFavorite(item.id!, !item.favorite);
                onChanged();
              },
            ),
            IconButton(
              tooltip: 'Alterar progresso',
              visualDensity: VisualDensity.compact,
              icon: Icon(_progressIcon(item.progressState), color: _progressColor(cs, item.progressState)),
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
  }

  void _showDetails(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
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
                        icon: Icon(Icons.delete_outline, color: cs.error),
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
                      borderRadius: BorderRadius.circular(20),
                      child: CachedNetworkImage(
                        imageUrl: item.imageUrl!,
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                Text(item.description, style: TextStyle(color: cs.onSurfaceVariant, height: 1.5)),
                if (item.instructions != null && item.instructions!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('DETALHES / COMO ENCONTRAR', style: TextStyle(color: cs.tertiary, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1)),
                  const SizedBox(height: 6),
                  Text(item.instructions!, style: TextStyle(color: cs.onSurfaceVariant, height: 1.5)),
                ],
                if (item.latitude != null && item.longitude != null) ...[
                  const SizedBox(height: 12),
                  Text('Coordenadas: ${item.latitude}, ${item.longitude}', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                ] else
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text('Coordenadas exatas ainda não cadastradas.', style: TextStyle(color: cs.tertiary, fontSize: 12)),
                  ),
                if (onShowOnMap != null) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        onShowOnMap!();
                      },
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Ver no mapa'),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Text('MEU PROGRESSO', style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1)),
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
                  Text('FONTE', style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1)),
                  const SizedBox(height: 5),
                  SelectableText(item.source!, style: TextStyle(color: cs.secondary, fontSize: 12)),
                ],
                if (item.updatedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text('Atualizado em ${item.updatedAt}', style: TextStyle(color: cs.onSurfaceVariant.withValues(alpha: .6), fontSize: 10)),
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

Color _progressColor(ColorScheme cs, String state) => switch (state) {
  'pendente' => cs.onSurfaceVariant,
  'encontrado' => cs.tertiary,
  _ => cs.primary,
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
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset('assets/icon/leonida_logo.png', width: 42, height: 42, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 2)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 10, color: cs.primary, letterSpacing: 2, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _EmptyState({required this.icon, required this.title, required this.message, this.actionLabel, this.onAction});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 52, color: cs.primary),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, style: TextStyle(color: cs.onSurfaceVariant, height: 1.5), textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const _StatCard({required this.label, required this.value, required this.icon});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: cs.tertiary),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
          Text(label, style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant, letterSpacing: 1)),
        ],
      ),
    );
  }
}
