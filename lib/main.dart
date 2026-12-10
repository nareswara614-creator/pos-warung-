import 'package:flutter/material.dart';
import 'db/app_database.dart';
import 'db/sample_warung_seeder.dart';
import 'features/crm/crm_screen.dart';
import 'features/hardware/thermal_printer_service.dart';
import 'features/inventory/inventory_screen.dart';
import 'features/pos/pos_screen.dart';
import 'features/reports/reports_screen.dart';
import 'features/shift/shift_screen.dart';
import 'features/vision/ai_vision_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  await SampleWarungSeeder.seedIfEmpty(db, storeId: 'store_01');
  runApp(PosWarungApp(db: db));
}

class PosWarungApp extends StatelessWidget {
  final AppDatabase db;

  const PosWarungApp({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'POS Warung Offline',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: HomeShell(db: db),
    );
  }
}

class HomeShell extends StatefulWidget {
  final AppDatabase db;

  const HomeShell({super.key, required this.db});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final String _activeStoreId = 'store_01';
  final String _activeStoreName = 'Warung Berkah Mandiri';
  UserRole _viewerRole = UserRole.owner;
  int _selectedIndex = 0;

  late final ThermalPrinterService _printerService;
  late final AiVisionService _visionService;
  Shift? _activeShift;

  @override
  void initState() {
    super.initState();
    _printerService = ThermalPrinterService();
    _visionService = AiVisionService(db: widget.db);
    _loadActiveShift();
  }

  @override
  void dispose() {
    _printerService.dispose();
    super.dispose();
  }

  Future<void> _loadActiveShift() async {
    final openShifts = await (widget.db.select(widget.db.shifts)
          ..where((s) => s.storeId.equals(_activeStoreId) & s.closedAt.isNull())
          ..orderBy([(s) => OrderingTerm.desc(s.openedAt)])
          ..limit(1))
        .get();
    if (mounted) {
      setState(() {
        _activeShift = openShifts.isNotEmpty ? openShifts.first : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      PosScreen(
        db: widget.db,
        printerService: _printerService,
        viewerRole: _viewerRole,
        activeShift: _activeShift,
        storeId: _activeStoreId,
        storeName: _activeStoreName,
        visionService: _visionService,
      ),
      InventoryScreen(
        db: widget.db,
        viewerRole: _viewerRole,
        activeStoreId: _activeStoreId,
      ),
      CrmScreen(
        db: widget.db,
        viewerRole: _viewerRole,
        storeId: _activeStoreId,
        storeName: _activeStoreName,
      ),
      ReportsScreen(
        db: widget.db,
        viewerRole: _viewerRole,
        storeId: _activeStoreId,
        storeName: _activeStoreName,
      ),
      ShiftScreen(
        db: widget.db,
        storeId: _activeStoreId,
        viewerRole: _viewerRole,
        onShiftChanged: _loadActiveShift,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_activeStoreName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(
              _activeShift != null
                  ? 'Shift Aktif: ${_activeShift!.cashierName}'
                  : 'Shift Belum Dibuka',
              style: TextStyle(
                fontSize: 11,
                color: _activeShift != null ? Colors.green.shade700 : Colors.orange.shade800,
              ),
            ),
          ],
        ),
        actions: [
          DropdownButtonHideUnderline(
            child: DropdownButton<UserRole>(
              value: _viewerRole,
              items: const [
                DropdownMenuItem(value: UserRole.owner, child: Text('Owner')),
                DropdownMenuItem(value: UserRole.cashier, child: Text('Kasir')),
              ],
              onChanged: (role) {
                if (role != null) {
                  setState(() => _viewerRole = role);
                }
              },
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) {
          setState(() => _selectedIndex = idx);
          if (idx == 0) _loadActiveShift();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'Kasir'),
          NavigationDestination(icon: Icon(Icons.inventory_2), label: 'Barang'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Hutang/CRM'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Laporan'),
          NavigationDestination(icon: Icon(Icons.lock_clock), label: 'Shift'),
        ],
      ),
    );
  }
}
