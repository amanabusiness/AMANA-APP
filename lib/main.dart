import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'amana_db.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AmanaBusinessApp());
}

String fmtDateTime(DateTime dt) {
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  final h = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '${dt.year}-$m-$d $h:$min';
}

String fmtIso(String iso) => iso.length >= 16 ? iso.substring(0, 16).replaceAll('T', ' ') : iso;

Future<DateTime?> pickDateTime(BuildContext context, DateTime initial) async {
  final d = await showDatePicker(context: context, initialDate: initial, firstDate: DateTime(2020), lastDate: DateTime(2035));
  if (d == null || !context.mounted) return null;
  final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
  if (t == null) return DateTime(d.year, d.month, d.day, initial.hour, initial.minute);
  return DateTime(d.year, d.month, d.day, t.hour, t.minute);
}

class AppStrings {
  final bool en;
  const AppStrings(this.en);
  String t(String ha, String english) => en ? english : ha;

  String get appName => 'AMANA BUSINESS MANAGER';
  String get subtitle => t('Tsarin Kasuwanci Ba Tare da Intanet Ba', 'Offline-First Business Manager');
  String get enterPin => t('Shigar da PIN', 'Enter PIN');
  String get signIn => t('Shiga da PIN', 'Sign In with PIN');
  String get checking => t('Ana dubawa...', 'Checking...');
  String get tabHome => t('Falo', 'Home');
  String get tabSales => t('Sayarwa', 'Sales');
  String get tabItems => t('Kaya', 'Items');
  String get tabPurchase => t('Saye', 'Purchase');
  String get tabClients => t('Kwastomomi', 'Clients');
  String get cancel => t('Soke', 'Cancel');
  String get save => t('Ajiye', 'Save');
  String get close => t('Rufe', 'Close');
  String get edit => t('Gyara', 'Edit');
  String get noAccess => t('Ba ka da izinin wannan sashe.', 'Access restricted.');
}

class AmanaBusinessApp extends StatefulWidget {
  const AmanaBusinessApp({super.key});
  @override
  State<AmanaBusinessApp> createState() => _AmanaBusinessAppState();
}

class _AmanaBusinessAppState extends State<AmanaBusinessApp> {
  bool _isEnglish = false;

  @override
  void initState() {
    super.initState();
    _loadLang();
  }

  Future<void> _loadLang() async {
    try {
      final s = await AmanaDb.instance.getShopSettings();
      if (mounted) setState(() => _isEnglish = (s['lang'] ?? 'ha') == 'en');
    } catch (_) {}
  }

  Future<void> _toggleLang() async {
    final next = !_isEnglish;
    setState(() => _isEnglish = next);
    try {
      final db = await AmanaDb.instance.database;
      await db.rawInsert("INSERT OR REPLACE INTO app_settings (key, value) VALUES ('lang', ?)", [next ? 'en' : 'ha']);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppStrings(_isEnglish);
    return MaterialApp(
      title: 'AMANA Business Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0D6E4F),
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0D6E4F), foregroundColor: Colors.white),
      ),
      home: _RootGate(tr: tr, onToggleLang: _toggleLang),
    );
  }
}

class _RootGate extends StatefulWidget {
  final AppStrings tr;
  final VoidCallback onToggleLang;
  const _RootGate({required this.tr, required this.onToggleLang});
  @override
  State<_RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<_RootGate> {
  StaffUser? _user;
  @override
  Widget build(BuildContext context) {
    if (_user == null) return PinLockScreen(tr: widget.tr, onToggleLang: widget.onToggleLang, onAuthenticated: (u) => setState(() => _user = u));
    return MainShell(user: _user!, tr: widget.tr, onToggleLang: widget.onToggleLang, onLogout: () => setState(() => _user = null));
  }
}

class PinLockScreen extends StatefulWidget {
  final AppStrings tr;
  final VoidCallback onToggleLang;
  final ValueChanged<StaffUser> onAuthenticated;
  const PinLockScreen({super.key, required this.tr, required this.onToggleLang, required this.onAuthenticated});
  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  final _pinCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pin = _pinCtrl.text.trim();
    if (pin.length < 4) {
      setState(() => _error = widget.tr.t('Shigar da PIN aƙalla lambobi 4', 'Enter at least 4 digits'));
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final user = await AmanaDb.instance.authenticatePin(pin);
      if (!mounted) return;
      if (user == null) {
        setState(() { _error = widget.tr.t('PIN ba daidai ba ne.', 'Invalid PIN.'); _loading = false; });
      } else {
        widget.onAuthenticated(user);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = '$e'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFF0D6E4F),
        elevation: 0,
        actions: [Padding(padding: const EdgeInsets.only(right: 12), child: ActionChip(avatar: const Icon(Icons.translate, size: 18), label: Text(tr.en ? 'Hausa' : 'English'), onPressed: widget.onToggleLang))],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const CircleAvatar(radius: 34, backgroundColor: Color(0xFF0D6E4F), child: Icon(Icons.storefront, size: 36, color: Colors.white)),
                  const SizedBox(height: 16),
                  Text(tr.appName, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(tr.subtitle, style: const TextStyle(color: Colors.black54, fontSize: 13)),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _pinCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(labelText: tr.enterPin, border: const OutlineInputBorder(), counterText: ''),
                    onSubmitted: (_) => _submit(),
                  ),
                  if (_error != null) ...[const SizedBox(height: 10), Text(_error!, style: const TextStyle(color: Colors.red))],
                  const SizedBox(height: 16),
                  SizedBox(width: double.infinity, height: 48, child: FilledButton.icon(onPressed: _loading ? null : _submit, icon: const Icon(Icons.lock_open), label: Text(_loading ? tr.checking : tr.signIn))),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(8)),
                    child: Text(tr.t('PIN na farko na Admin: 1234', 'Default Admin PIN: 1234'), style: const TextStyle(fontSize: 12, color: Color(0xFF1B5E20))),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  final StaffUser user;
  final AppStrings tr;
  final VoidCallback onToggleLang;
  final VoidCallback onLogout;
  const MainShell({super.key, required this.user, required this.tr, required this.onToggleLang, required this.onLogout});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  int _tick = 0;
  void _refresh() => setState(() => _tick++);

  void _openAdmin({int initialTab = 0}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AdminSettingsPage(user: widget.user, tr: widget.tr, initialTab: initialTab, onToggleLang: widget.onToggleLang, onChanged: _refresh, onLogout: () { Navigator.of(context).pop(); widget.onLogout(); }),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    final pages = [
      DashboardTab(key: ValueKey('d_${_tick}_${tr.en}'), user: widget.user, tr: tr, onNavigate: (i) => setState(() => _tab = i), onOpenAdmin: (t) => _openAdmin(initialTab: t)),
      InvoiceTab(key: ValueKey('s_${_tick}_${tr.en}'), isSale: true, user: widget.user, tr: tr, onDone: _refresh),
      ItemsTab(key: ValueKey('i_${_tick}_${tr.en}'), user: widget.user, tr: tr, onChanged: _refresh),
      InvoiceTab(key: ValueKey('p_${_tick}_${tr.en}'), isSale: false, user: widget.user, tr: tr, onDone: _refresh),
      ClientsTab(key: ValueKey('c_${_tick}_${tr.en}'), user: widget.user, tr: tr, onChanged: _refresh),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr.appName, style: const TextStyle(fontSize: 15)),
          Text('${widget.user.name} • ${widget.user.role.label}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ]),
        actions: [
          TextButton(onPressed: widget.onToggleLang, style: TextButton.styleFrom(foregroundColor: Colors.white), child: Text(tr.en ? 'HA' : 'EN', style: const TextStyle(fontWeight: FontWeight.bold))),
          IconButton(icon: const Icon(Icons.settings), onPressed: () => _openAdmin(initialTab: 0)),
          IconButton(icon: const Icon(Icons.logout), onPressed: widget.onLogout),
        ],
      ),
      body: pages[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.dashboard), label: tr.tabHome),
          NavigationDestination(icon: const Icon(Icons.point_of_sale), label: tr.tabSales),
          NavigationDestination(icon: const Icon(Icons.inventory_2), label: tr.tabItems),
          NavigationDestination(icon: const Icon(Icons.shopping_cart), label: tr.tabPurchase),
          NavigationDestination(icon: const Icon(Icons.people), label: tr.tabClients),
        ],
      ),
    );
  }
}

class DashboardTab extends StatefulWidget {
  final StaffUser user;
  final AppStrings tr;
  final ValueChanged<int> onNavigate;
  final ValueChanged<int> onOpenAdmin;
  const DashboardTab({super.key, required this.user, required this.tr, required this.onNavigate, required this.onOpenAdmin});
  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  DashboardSummary? _s;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await AmanaDb.instance.getDashboardSummary();
    if (mounted) setState(() => _s = s);
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    final s = _s;
    if (s == null) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(14), children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          _card(tr.t('Cinikin Yau', 'Today Sales'), fmtMoney(s.todaySales), Icons.trending_up, const Color(0xFF0D6E4F)),
          if (widget.user.role != StaffRole.cashier) _card(tr.t('Ribar Yau (WAC)', 'Today Profit'), fmtMoney(s.todayProfit), Icons.monetization_on, Colors.blue.shade700),
          _card(tr.t('Kashe Kuɗin Yau', 'Today Expenses'), fmtMoney(s.todayExpenses), Icons.receipt_long, Colors.orange.shade800),
          _card(tr.t('Bashin Kwastomomi', 'Client Debt'), fmtMoney(s.totalReceivables), Icons.people_alt, Colors.red.shade700),
          _card(tr.t('Bashin Suppliers', 'Supplier Debt'), fmtMoney(s.totalPayables), Icons.local_shipping, Colors.purple.shade700),
          _card(tr.t('Ƙananan Kaya', 'Low Stock'), '${s.lowStockCount}', Icons.warning_amber, Colors.amber.shade800),
        ]),
        const SizedBox(height: 16),
        Text(tr.t('Ayyuka Masu Sauri', 'Quick Actions'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.2,
          children: [
            FilledButton.icon(onPressed: () => widget.onNavigate(1), icon: const Icon(Icons.point_of_sale), label: const Text('Add Sales')),
            FilledButton.tonalIcon(onPressed: () => widget.onNavigate(2), icon: const Icon(Icons.add_box), label: const Text('Add Items')),
            FilledButton.tonalIcon(onPressed: () => widget.onNavigate(3), icon: const Icon(Icons.shopping_cart_checkout), label: const Text('Add Purchase')),
            FilledButton.tonalIcon(onPressed: () => widget.onNavigate(4), icon: const Icon(Icons.person_add), label: const Text('Add Client')),
            OutlinedButton.icon(onPressed: () => widget.onOpenAdmin(0), icon: const Icon(Icons.money_off), label: Text(tr.t('Kashe Kuɗi', 'Expenses'))),
            OutlinedButton.icon(onPressed: () => widget.onOpenAdmin(2), icon: const Icon(Icons.cloud_sync), label: Text('Sync (${s.pendingSyncCount})')),
          ],
        ),
      ]),
    );
  }

  Widget _card(String t, String v, IconData i, Color c) {
    final w = (MediaQuery.of(context).size.width - 38) / 2;
    return SizedBox(
      width: w < 150 ? double.infinity : w,
      child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(i, color: c, size: 22),
        const SizedBox(height: 8),
        Text(t, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        Text(v, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: c)),
      ]))),
    );
  }
}

// ============================================================================
// SHARED INVOICE BUILDER FOR BOTH "ADD SALE" AND "ADD PURCHASE"
// ============================================================================
class InvoiceTab extends StatefulWidget {
  final bool isSale;
  final StaffUser user;
  final AppStrings tr;
  final VoidCallback onDone;
  const InvoiceTab({super.key, required this.isSale, required this.user, required this.tr, required this.onDone});
  @override
  State<InvoiceTab> createState() => _InvoiceTabState();
}

class _InvoiceTabState extends State<InvoiceTab> {
  int _sub = 0; // 0: Live Invoice Builder, 1: History, 2: Suppliers (purchase only)
  final List<CartLine> _cart = [];
  List<SaleRecord> _sales = [];
  List<PurchaseOrderRecord> _pos = [];
  List<Supplier> _suppliers = [];
  List<Product> _itemSuggestions = [];

  final _partyCtrl = TextEditingController();
  final _invCtrl = TextEditingController();
  final _itemCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _priceCtrl = TextEditingController();

  Customer? _selClient;
  Supplier? _selSupplier;
  Product? _selProd;
  DateTime _date = DateTime.now();
  String _histQuery = '';

  @override
  void initState() {
    super.initState();
    _resetInvNo();
    _load();
  }

  void _resetInvNo() {
    final stamp = DateTime.now().millisecondsSinceEpoch.toString().substring(6);
    _invCtrl.text = widget.isSale ? 'INV-$stamp' : 'PINV-$stamp';
  }

  @override
  void dispose() {
    _partyCtrl.dispose();
    _invCtrl.dispose();
    _itemCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.isSale) {
      final sales = await AmanaDb.instance.getSales(query: _histQuery);
      if (mounted) setState(() => _sales = sales);
    } else {
      final pos = await AmanaDb.instance.getPurchaseOrders(query: _histQuery);
      final sups = await AmanaDb.instance.getSuppliers();
      if (mounted) setState(() { _pos = pos; _suppliers = sups; });
    }
  }

  Future<void> _pickParty() async {
    final tr = widget.tr;
    String q = '';
    if (widget.isSale) {
      var list = await AmanaDb.instance.getCustomers();
      if (!mounted) return;
      final picked = await showDialog<Customer>(
        context: context,
        builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
          title: Text(tr.t('Zaɓi Client', 'Select Client')),
          content: SizedBox(width: double.maxFinite, height: 300, child: Column(children: [
            TextField(autofocus: true, decoration: InputDecoration(hintText: tr.t('Nemo...', 'Search...'), prefixIcon: const Icon(Icons.search), isDense: true, border: const OutlineInputBorder()), onChanged: (v) async {
              q = v;
              final r = await AmanaDb.instance.getCustomers(query: q);
              if (ctx.mounted) setD(() => list = r);
            }),
            const SizedBox(height: 8),
            Expanded(child: ListView(children: list.map((c) => ListTile(title: Text(c.name), subtitle: Text('${c.phone} • ${fmtMoney(c.balanceDue)}'), onTap: () => Navigator.pop(ctx, c))).toList())),
          ])),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel))],
        )),
      );
      if (picked != null && mounted) setState(() { _selClient = picked; _partyCtrl.text = picked.name; });
    } else {
      var list = await AmanaDb.instance.getSuppliers();
      if (!mounted) return;
      final picked = await showDialog<Supplier>(
        context: context,
        builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
          title: Text(tr.t('Zaɓi Supplier', 'Select Supplier')),
          content: SizedBox(width: double.maxFinite, height: 300, child: Column(children: [
            TextField(autofocus: true, decoration: InputDecoration(hintText: tr.t('Nemo...', 'Search...'), prefixIcon: const Icon(Icons.search), isDense: true, border: const OutlineInputBorder()), onChanged: (v) async {
              q = v;
              final r = await AmanaDb.instance.getSuppliers(query: q);
              if (ctx.mounted) setD(() => list = r);
            }),
            const SizedBox(height: 8),
            Expanded(child: ListView(children: list.map((s) => ListTile(title: Text(s.name), subtitle: Text('${s.phone} • ${fmtMoney(s.balanceOwed)}'), onTap: () => Navigator.pop(ctx, s))).toList())),
          ])),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel))],
        )),
      );
      if (picked != null && mounted) setState(() { _selSupplier = picked; _partyCtrl.text = picked.name; });
    }
  }

  Future<void> _pickItemDialog() async {
    final tr = widget.tr;
    var list = await AmanaDb.instance.getProducts();
    if (!mounted) return;
    final p = await showDialog<Product>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
        title: Text(tr.t('Nemo Kaya', 'Search Item')),
        content: SizedBox(width: double.maxFinite, height: 300, child: Column(children: [
          TextField(autofocus: true, decoration: InputDecoration(hintText: tr.t('Sunan kaya...', 'Item name...'), prefixIcon: const Icon(Icons.search), isDense: true, border: const OutlineInputBorder()), onChanged: (v) async {
            final r = await AmanaDb.instance.getProducts(query: v);
            if (ctx.mounted) setD(() => list = r);
          }),
          const SizedBox(height: 8),
          Expanded(child: ListView.builder(itemCount: list.length, itemBuilder: (_, i) {
            final item = list[i];
            return ListTile(title: Text(item.name), subtitle: Text('${fmtQty(item.stockQty)} ${item.unit} • ${fmtMoney(widget.isSale ? item.sellPrice : item.wacCost)}'), onTap: () => Navigator.pop(ctx, item));
          })),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel))],
      )),
    );
    if (p != null && mounted) _fillItem(p);
  }

  void _fillItem(Product p) {
    setState(() {
      _selProd = p;
      _itemCtrl.text = p.name;
      _priceCtrl.text = (widget.isSale ? p.sellPrice : p.wacCost).toStringAsFixed(0);
      _itemSuggestions = [];
    });
  }

  void _addLine() {
    final tr = widget.tr;
    final name = _itemCtrl.text.trim();
    final qty = parseNum(_qtyCtrl.text);
    final price = parseNum(_priceCtrl.text);
    if (name.isEmpty || qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr.t('Shigar da sunan kaya da Qty!', 'Enter item name and Qty!'))));
      return;
    }
    final prod = _selProd ?? Product(id: 0, sku: 'NEW', name: name, unit: 'pcs', stockQty: 999999, wacCost: price, sellPrice: price, updatedAt: '');
    if (widget.isSale && prod.id != null && prod.id! > 0) {
      final used = _cart.where((c) => c.product.id == prod.id).fold<double>(0, (s, c) => s + c.qty);
      if (used + qty > prod.stockQty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr.t('Kayan sun gaza a sito (${fmtQty(prod.stockQty)})!', 'Exceeds stock (${fmtQty(prod.stockQty)})!'))));
        return;
      }
    }
    setState(() {
      _cart.add(CartLine(product: prod, qty: qty, unitPrice: widget.isSale ? price : (prod.sellPrice > 0 ? prod.sellPrice : price), unitCost: widget.isSale ? prod.wacCost : price));
      _selProd = null;
      _itemCtrl.clear();
      _qtyCtrl.text = '1';
      _priceCtrl.clear();
      _itemSuggestions = [];
    });
  }

  double get _total => _cart.fold(0, (s, l) => s + (widget.isSale ? l.lineTotal : l.lineCostTotal));

  Future<void> _editRow(int i) async {
    final tr = widget.tr;
    final l = _cart[i];
    final qCtrl = TextEditingController(text: fmtQty(l.qty));
    final pCtrl = TextEditingController(text: (widget.isSale ? l.unitPrice : l.unitCost).toStringAsFixed(0));
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('${i + 1}. ${l.product.name}'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: qCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Qty')),
        TextField(controller: pCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: widget.isSale ? 'Price' : 'Cost')),
      ]),
      actions: [
        TextButton(style: TextButton.styleFrom(foregroundColor: Colors.red), onPressed: () { setState(() => _cart.removeAt(i)); Navigator.pop(ctx); }, child: Text(tr.t('Goge', 'Remove'))),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
        FilledButton(onPressed: () {
          final q = parseNum(qCtrl.text), p = parseNum(pCtrl.text);
          if (q <= 0) return;
          setState(() { l.qty = q; if (widget.isSale) l.unitPrice = p; else l.unitCost = p; });
          Navigator.pop(ctx);
        }, child: Text(tr.save)),
      ],
    ));
  }

  Future<void> _submitInvoice() async {
    final tr = widget.tr;
    final discCtrl = TextEditingController(text: '0');
    final paidCtrl = TextEditingController(text: _total.toStringAsFixed(0));
    String method = 'Cash';
    bool recvNow = true;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final disc = widget.isSale ? parseNum(discCtrl.text) : 0.0;
        final finalTotal = (_total - disc) < 0 ? 0.0 : (_total - disc);
        final paid = parseNum(paidCtrl.text);
        final bal = (finalTotal - paid) > 0 ? (finalTotal - paid) : 0.0;
        return Padding(
          padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(widget.isSale ? tr.t('Kammala Sales Invoice', 'Complete Sales Invoice') : tr.t('Kammala Purchase Invoice', 'Complete Purchase Invoice'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (widget.isSale) ...[
                Row(children: [
                  Expanded(child: TextField(controller: discCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Ragi', 'Discount'), border: const OutlineInputBorder()), onChanged: (_) => setS(() {}))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('An Biya', 'Paid'), border: const OutlineInputBorder()), onChanged: (_) => setS(() {}))),
                ]),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: ['Cash', 'Transfer', 'POS Card', 'Credit'].map((m) => ChoiceChip(label: Text(m == 'Credit' ? tr.t('Bashi', 'Credit') : m), selected: method == m, onSelected: (_) => setS(() { method = m; paidCtrl.text = m == 'Credit' ? '0' : finalTotal.toStringAsFixed(0); }))).toList()),
              ] else ...[
                TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Kuɗin da aka Biya', 'Amount Paid'), border: const OutlineInputBorder()), onChanged: (_) => setS(() {})),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(tr.t('Karɓi kaya nan take (WAC)', 'Receive Stock Now (WAC)')), value: recvNow, onChanged: (v) => setS(() => recvNow = v)),
              ],
              const SizedBox(height: 8),
              Text('${tr.t("Jimilla", "Total Amount")}: ${fmtMoney(finalTotal)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              if (bal > 0) Text('${tr.t("Bashi", "Balance")}: ${fmtMoney(bal)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.check_circle),
                label: Text(tr.t('Tabbatar & Buga Invoice', 'Confirm & Print Invoice')),
                onPressed: () async {
                  try {
                    if (widget.isSale) {
                      final res = await AmanaDb.instance.checkoutSale(cart: List.from(_cart), discount: disc, amountPaid: paid, paymentMethod: method, customer: _selClient, clientName: _partyCtrl.text, saleDate: _date, invoiceNo: _invCtrl.text, actor: widget.user);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      setState(() { _cart.clear(); _selClient = null; _partyCtrl.clear(); _date = DateTime.now(); _resetInvNo(); });
                      await _load();
                      widget.onDone();
                      if (!mounted) return;
                      await _showPdfDialog(isSale: true, sale: res.sale, saleItems: res.items);
                    } else {
                      final res = await AmanaDb.instance.createPurchaseOrder(supplier: _selSupplier, supplierName: _partyCtrl.text, items: List.from(_cart), amountPaid: paid, receiveNow: recvNow, purchaseDate: _date, invoiceNo: _invCtrl.text, actor: widget.user);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      setState(() { _cart.clear(); _selSupplier = null; _partyCtrl.clear(); _date = DateTime.now(); _resetInvNo(); });
                      await _load();
                      widget.onDone();
                      if (!mounted) return;
                      await _showPdfDialog(isSale: false, po: res.po, poItems: res.items);
                    }
                  } catch (e) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
                  }
                },
              ),
            ]),
          ),
        );
      }),
    );
  }

  Future<void> _showPdfDialog({required bool isSale, SaleRecord? sale, List<SaleItemRecord>? saleItems, PurchaseOrderRecord? po, List<PurchaseOrderItemRecord>? poItems}) async {
    final tr = widget.tr;
    final shop = await AmanaDb.instance.getShopSettings();
    if (!mounted) return;
    ReceiptPaper paper = ReceiptPaper.a4;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
        title: Text(isSale ? 'Sales Invoice: ${sale!.receiptNo}' : 'Purchase Invoice: ${po!.poNumber}'),
        content: Wrap(spacing: 6, children: [
          ChoiceChip(label: const Text('A4 Invoice'), selected: paper == ReceiptPaper.a4, onSelected: (_) => setD(() => paper = ReceiptPaper.a4)),
          ChoiceChip(label: const Text('80mm'), selected: paper == ReceiptPaper.thermal80, onSelected: (_) => setD(() => paper = ReceiptPaper.thermal80)),
          if (isSale) ChoiceChip(label: const Text('58mm'), selected: paper == ReceiptPaper.thermal58, onSelected: (_) => setD(() => paper = ReceiptPaper.thermal58)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.close)),
          OutlinedButton.icon(icon: const Icon(Icons.share), label: const Text('PDF'), onPressed: () => isSale ? ReceiptService.shareReceipt(paper: paper, shop: shop, sale: sale!, items: saleItems!) : ReceiptService.sharePurchaseInvoice(paper: paper, shop: shop, po: po!, items: poItems!)),
          FilledButton.icon(icon: const Icon(Icons.print), label: Text(tr.t('Buga', 'Print')), onPressed: () => isSale ? ReceiptService.printReceipt(paper: paper, shop: shop, sale: sale!, items: saleItems!) : ReceiptService.printPurchaseInvoice(paper: paper, shop: shop, po: po!, items: poItems!)),
        ],
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
        child: SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, label: Text(widget.isSale ? 'Add Sales' : 'Add Purchase')),
            ButtonSegment(value: 1, label: Text(tr.t('Tarihi', 'History'))),
            if (!widget.isSale) const ButtonSegment(value: 2, label: Text('Suppliers')),
          ],
          selected: {_sub},
          onSelectionChanged: (s) => setState(() => _sub = s.first),
        ),
      ),
      if (_sub == 0)
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Card(
                elevation: 2,
                clipBehavior: Clip.antiAlias,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Container(
                    color: const Color(0xFFE8F5E9),
                    padding: const EdgeInsets.all(10),
                    child: Column(children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(widget.isSale ? 'SALES INVOICE' : 'PURCHASE INVOICE', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0D6E4F))),
                        SizedBox(width: 135, child: TextField(controller: _invCtrl, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold), decoration: const InputDecoration(labelText: 'Invoice', border: OutlineInputBorder(), isDense: true, filled: true, fillColor: Colors.white))),
                      ]),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _partyCtrl,
                            onChanged: (_) => setState(() { _selClient = null; _selSupplier = null; }),
                            decoration: InputDecoration(
                              labelText: widget.isSale ? tr.t('Sunan Client (ko 🔍)', 'Client Name (or 🔍)') : tr.t('Sunan Supplier (ko 🔍)', 'Supplier Name (or 🔍)'),
                              border: const OutlineInputBorder(),
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                              suffixIcon: IconButton(icon: const Icon(Icons.search, color: Color(0xFF0D6E4F)), onPressed: _pickParty),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: InkWell(
                            onTap: () async { final dt = await pickDateTime(context, _date); if (dt != null && mounted) setState(() => _date = dt); },
                            child: InputDecorator(decoration: const InputDecoration(labelText: 'Date / Time', border: OutlineInputBorder(), isDense: true, filled: true, fillColor: Colors.white), child: Text(fmtDateTime(_date), style: const TextStyle(fontSize: 11))),
                          ),
                        ),
                      ]),
                    ]),
                  ),
                  Container(
                    color: const Color(0xFF0D6E4F),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Row(children: [
                      const Expanded(flex: 1, child: Text('S/N', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                      const Expanded(flex: 4, child: Text('Item', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                      const Expanded(flex: 2, child: Text('Qty', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                      Expanded(flex: 3, child: Text(widget.isSale ? 'Price' : 'Cost', textAlign: TextAlign.right, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                      const Expanded(flex: 3, child: Text('Total', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                    ]),
                  ),
                  if (_cart.isEmpty)
                    Padding(padding: const EdgeInsets.all(14), child: Text(tr.t('Shigar da sunan kaya, Qty da farashi a ƙasa.', 'Enter Item name, Qty & Price below.'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, fontSize: 12)))
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _cart.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final l = _cart[i];
                        final p = widget.isSale ? l.unitPrice : l.unitCost;
                        return InkWell(
                          onTap: () => _editRow(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                            child: Row(children: [
                              Expanded(flex: 1, child: Text('${i + 1}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                              Expanded(flex: 4, child: Text(l.product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                              Expanded(flex: 2, child: Text(fmtQty(l.qty), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                              Expanded(flex: 3, child: Text(fmtPlainMoney(p), textAlign: TextAlign.right, style: const TextStyle(fontSize: 11))),
                              Expanded(flex: 3, child: Text(fmtPlainMoney(l.qty * p), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                            ]),
                          ),
                        );
                      },
                    ),
                  Container(
                    color: const Color(0xFFF7F9F8),
                    padding: const EdgeInsets.all(10),
                    child: Column(children: [
                      TextField(
                        controller: _itemCtrl,
                        onChanged: (v) async {
                          _selProd = null;
                          if (v.trim().isEmpty) { setState(() => _itemSuggestions = []); return; }
                          final r = await AmanaDb.instance.getProducts(query: v);
                          if (mounted) setState(() => _itemSuggestions = r.take(4).toList());
                        },
                        decoration: InputDecoration(
                          labelText: tr.t('Sunan Kaya (rubuta ko 🔍)', 'Item Name (type or 🔍)'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                          filled: true,
                          fillColor: Colors.white,
                          suffixIcon: IconButton(icon: const Icon(Icons.search, color: Color(0xFF0D6E4F)), onPressed: _pickItemDialog),
                        ),
                      ),
                      if (_itemSuggestions.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey.shade300)),
                          child: Column(children: _itemSuggestions.map((p) => ListTile(dense: true, title: Text(p.name, style: const TextStyle(fontSize: 13)), subtitle: Text('${fmtQty(p.stockQty)} • ${fmtMoney(widget.isSale ? p.sellPrice : p.wacCost)}', style: const TextStyle(fontSize: 11)), onTap: () => _fillItem(p))).toList()),
                        ),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(flex: 2, child: TextField(controller: _qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Qty', border: OutlineInputBorder(), isDense: true, filled: true, fillColor: Colors.white))),
                        const SizedBox(width: 8),
                        Expanded(flex: 3, child: TextField(controller: _priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: widget.isSale ? 'Price (₦)' : 'Cost (₦)', border: const OutlineInputBorder(), isDense: true, filled: true, fillColor: Colors.white))),
                        const SizedBox(width: 8),
                        FilledButton.icon(onPressed: _addLine, icon: const Icon(Icons.add, size: 18), label: Text(tr.t('Ƙara', 'Add'))),
                      ]),
                    ]),
                  ),
                  Container(
                    color: const Color(0xFFE8F5E9),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(tr.t('Jimillar Kuɗi:', 'Total Amount:'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(fmtMoney(_total), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Color(0xFF0D6E4F))),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              if (_cart.isNotEmpty)
                SizedBox(height: 48, child: FilledButton.icon(icon: const Icon(Icons.receipt_long), label: Text('${tr.t("Ajiye & Buga Invoice", "Save & Print Invoice")} (${fmtMoney(_total)})'), onPressed: _submitInvoice)),
            ]),
          ),
        )
      else if (_sub == 1) ...[
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(decoration: InputDecoration(hintText: tr.t('Nemo ta Invoice, Suna, Kaya ko Date...', 'Search Invoice, Name, Item or Date...'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder(), isDense: true), onChanged: (v) { _histQuery = v; _load(); }),
        ),
        Expanded(
          child: widget.isSale
              ? ListView.builder(
                  itemCount: _sales.length,
                  itemBuilder: (_, i) {
                    final s = _sales[i];
                    final ref = s.status == 'refunded';
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: ListTile(
                        title: Text('${s.receiptNo} • ${fmtMoney(s.total)}', style: TextStyle(fontWeight: FontWeight.bold, decoration: ref ? TextDecoration.lineThrough : null)),
                        subtitle: Text('${s.customerName} • ${s.paymentMethod}\n${fmtIso(s.createdAt)}${ref ? " • REFUNDED" : ""}'),
                        isThreeLine: true,
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(icon: const Icon(Icons.print), onPressed: () async {
                            final items = await AmanaDb.instance.getSaleItems(s.id!);
                            if (!mounted) return;
                            await _showPdfDialog(isSale: true, sale: s, saleItems: items);
                          }),
                          if (!ref)
                            IconButton(icon: const Icon(Icons.undo, color: Colors.red), onPressed: () async {
                              final pin = TextEditingController();
                              await showDialog(context: context, builder: (ctx) => AlertDialog(
                                title: Text('Refund ${s.receiptNo}'),
                                content: TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Admin PIN')),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                                  FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () async {
                                    try {
                                      final adm = await AmanaDb.instance.verifyAdminPin(pin.text);
                                      if (adm == null) throw Exception('Invalid Admin PIN');
                                      await AmanaDb.instance.refundSale(saleId: s.id!, adminApprover: adm);
                                      if (!ctx.mounted) return;
                                      Navigator.pop(ctx);
                                      await _load();
                                      widget.onDone();
                                    } catch (e) {
                                      if (!ctx.mounted) return;
                                      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
                                    }
                                  }, child: const Text('Refund')),
                                ],
                              ));
                            }),
                        ]),
                      ),
                    );
                  },
                )
              : ListView.builder(
                  itemCount: _pos.length,
                  itemBuilder: (_, i) {
                    final po = _pos[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: ListTile(
                        title: Text('${po.poNumber} • ${po.supplierName}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${fmtMoney(po.totalAmount)} • ${po.status.toUpperCase()}\n${fmtIso(po.createdAt)}'),
                        isThreeLine: true,
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(icon: const Icon(Icons.print), onPressed: () async {
                            final items = await AmanaDb.instance.getPurchaseOrderItems(po.id!);
                            if (!mounted) return;
                            await _showPdfDialog(isSale: false, po: po, poItems: items);
                          }),
                          if (po.status == 'pending' && widget.user.role != StaffRole.cashier)
                            FilledButton(onPressed: () async { await AmanaDb.instance.receivePurchaseOrder(po.id!, widget.user); await _load(); widget.onDone(); }, child: Text(tr.t('Karɓi', 'Receive'))),
                        ]),
                      ),
                    );
                  },
                ),
        ),
      ] else
        Expanded(
          child: Scaffold(
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () async {
                final n = TextEditingController(), p = TextEditingController(), a = TextEditingController();
                await showDialog(context: context, builder: (ctx) => AlertDialog(
                  title: const Text('Add Supplier'),
                  content: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextField(controller: n, decoration: InputDecoration(labelText: tr.t('Suna', 'Name'))),
                    TextField(controller: p, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: tr.t('Waya', 'Phone'))),
                    TextField(controller: a, decoration: InputDecoration(labelText: tr.t('Adireshi', 'Address'))),
                  ]),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                    FilledButton(onPressed: () async {
                      if (n.text.trim().isEmpty) return;
                      await AmanaDb.instance.saveSupplier(Supplier(name: n.text.trim(), phone: p.text.trim(), address: a.text.trim(), createdAt: DateTime.now().toIso8601String()), widget.user);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      await _load();
                    }, child: Text(tr.save)),
                  ],
                ));
              },
              icon: const Icon(Icons.person_add),
              label: const Text('Add Supplier'),
            ),
            body: ListView.builder(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: _suppliers.length,
              itemBuilder: (_, i) {
                final s = _suppliers[i];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: ListTile(
                    title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${s.phone} • ${fmtMoney(s.balanceOwed)}'),
                    trailing: s.balanceOwed > 0
                        ? FilledButton.tonal(
                            onPressed: () async {
                              final c = TextEditingController(text: s.balanceOwed.toStringAsFixed(0));
                              await showDialog(context: context, builder: (ctx) => AlertDialog(
                                title: Text('Pay ${s.name}'),
                                content: TextField(controller: c, keyboardType: TextInputType.number),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                                  FilledButton(onPressed: () async { await AmanaDb.instance.paySupplier(supplierId: s.id!, amount: parseNum(c.text), actor: widget.user); if (!ctx.mounted) return; Navigator.pop(ctx); await _load(); widget.onDone(); }, child: const Text('Pay')),
                                ],
                              ));
                            },
                            child: Text(tr.t('Biya', 'Pay')),
                          )
                        : null,
                  ),
                );
              },
            ),
          ),
        ),
    ]);
  }
}

// ============================================================================
// ITEMS, CLIENTS & ADMIN PAGES
// ============================================================================
class ItemsTab extends StatefulWidget {
  final StaffUser user;
  final AppStrings tr;
  final VoidCallback onChanged;
  const ItemsTab({super.key, required this.user, required this.tr, required this.onChanged});
  @override
  State<ItemsTab> createState() => _ItemsTabState();
}

class _ItemsTabState extends State<ItemsTab> {
  List<Product> _products = [];
  String _query = '';
  bool get _canEdit => widget.user.role != StaffRole.cashier;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await AmanaDb.instance.getProducts(query: _query);
    if (mounted) setState(() => _products = p);
  }

  Future<void> _itemDialog({Product? existing}) async {
    final tr = widget.tr;
    final sku = TextEditingController(text: existing?.sku ?? 'SKU-${DateTime.now().millisecondsSinceEpoch % 10000}');
    final name = TextEditingController(text: existing?.name ?? '');
    final unit = TextEditingController(text: existing?.unit ?? 'pcs');
    final qty = TextEditingController(text: existing?.stockQty.toString() ?? '0');
    final cost = TextEditingController(text: existing?.wacCost.toString() ?? '0');
    final sell = TextEditingController(text: existing?.sellPrice.toString() ?? '0');
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(existing == null ? 'Add Items' : tr.t('Gyara Kaya', 'Edit Item')),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: sku, decoration: const InputDecoration(labelText: 'SKU')),
        TextField(controller: name, decoration: InputDecoration(labelText: tr.t('Sunan Kaya', 'Item Name'))),
        TextField(controller: unit, decoration: const InputDecoration(labelText: 'Unit')),
        if (existing == null) ...[
          TextField(controller: qty, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Adadi', 'Stock'))),
          TextField(controller: cost, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Farashin Saye', 'Cost'))),
        ],
        TextField(controller: sell, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Farashin Sayarwa', 'Price'))),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
        FilledButton(onPressed: () async {
          if (name.text.trim().isEmpty) return;
          await AmanaDb.instance.saveProduct(Product(id: existing?.id, sku: sku.text.trim(), name: name.text.trim(), unit: unit.text.trim().isEmpty ? 'pcs' : unit.text.trim(), stockQty: existing?.stockQty ?? parseNum(qty.text), wacCost: existing?.wacCost ?? parseNum(cost.text), sellPrice: parseNum(sell.text), updatedAt: DateTime.now().toIso8601String()), widget.user);
          if (!ctx.mounted) return;
          Navigator.pop(ctx);
          await _load();
          widget.onChanged();
        }, child: Text(tr.save)),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    return Scaffold(
      floatingActionButton: _canEdit ? FloatingActionButton.extended(onPressed: () => _itemDialog(), icon: const Icon(Icons.add), label: const Text('Add Items')) : null,
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(10), child: TextField(decoration: InputDecoration(hintText: tr.t('Nemo kaya...', 'Search items...'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder()), onChanged: (v) { _query = v; _load(); })),
        Expanded(child: ListView.builder(
          padding: const EdgeInsets.only(bottom: 80),
          itemCount: _products.length,
          itemBuilder: (_, i) {
            final p = _products[i];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: ListTile(
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${fmtQty(p.stockQty)} ${p.unit} • WAC: ${fmtMoney(p.wacCost)} • ${fmtMoney(p.sellPrice)}'),
                trailing: _canEdit ? IconButton(icon: const Icon(Icons.edit), onPressed: () => _itemDialog(existing: p)) : null,
              ),
            );
          },
        )),
      ]),
    );
  }
}

class ClientsTab extends StatefulWidget {
  final StaffUser user;
  final AppStrings tr;
  final VoidCallback onChanged;
  const ClientsTab({super.key, required this.user, required this.tr, required this.onChanged});
  @override
  State<ClientsTab> createState() => _ClientsTabState();
}

class _ClientsTabState extends State<ClientsTab> {
  List<Customer> _customers = [];
  List<DebtPaymentRecord> _payments = [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await AmanaDb.instance.getCustomers(query: _query);
    final p = await AmanaDb.instance.getDebtPayments();
    if (mounted) setState(() { _customers = c; _payments = p; });
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final n = TextEditingController(), p = TextEditingController(), a = TextEditingController();
          await showDialog(context: context, builder: (ctx) => AlertDialog(
            title: const Text('Add Client'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: n, decoration: InputDecoration(labelText: tr.t('Suna', 'Name'))),
              TextField(controller: p, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: tr.t('Waya', 'Phone'))),
              TextField(controller: a, decoration: InputDecoration(labelText: tr.t('Adireshi', 'Address'))),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
              FilledButton(onPressed: () async {
                if (n.text.trim().isEmpty) return;
                await AmanaDb.instance.saveCustomer(Customer(name: n.text.trim(), phone: p.text.trim(), address: a.text.trim(), createdAt: DateTime.now().toIso8601String()), widget.user);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                await _load();
                widget.onChanged();
              }, child: Text(tr.save)),
            ],
          ));
        },
        icon: const Icon(Icons.person_add),
        label: const Text('Add Client'),
      ),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(10), child: TextField(decoration: InputDecoration(hintText: tr.t('Nemo kwastoma...', 'Search clients...'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder()), onChanged: (v) { _query = v; _load(); })),
        Expanded(child: ListView(padding: const EdgeInsets.only(bottom: 80), children: [
          ..._customers.map((c) => Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ListTile(
              title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${c.phone} • ${fmtMoney(c.balanceDue)}'),
              trailing: c.balanceDue > 0
                  ? FilledButton(onPressed: () async {
                      final amt = TextEditingController(text: c.balanceDue.toStringAsFixed(0)), note = TextEditingController();
                      String m = 'Cash';
                      await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
                        title: Text(c.name),
                        content: Column(mainAxisSize: MainAxisSize.min, children: [
                          TextField(controller: amt, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Adadi', 'Amount'))),
                          Wrap(spacing: 6, children: ['Cash', 'Transfer', 'POS'].map((x) => ChoiceChip(label: Text(x), selected: m == x, onSelected: (_) => setD(() => m = x))).toList()),
                          TextField(controller: note, decoration: InputDecoration(labelText: tr.t('Bayani', 'Note'))),
                        ]),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                          FilledButton(onPressed: () async { await AmanaDb.instance.recordDebtPayment(customerId: c.id!, amount: parseNum(amt.text), method: m, note: note.text, actor: widget.user); if (!ctx.mounted) return; Navigator.pop(ctx); await _load(); widget.onChanged(); }, child: Text(tr.t('Karɓi', 'Collect'))),
                        ],
                      )));
                    }, child: Text(tr.t('Karɓi', 'Collect')))
                  : Text(tr.t('Babu Bashi', 'Paid'), style: const TextStyle(color: Colors.green)),
            ),
          )),
          if (_payments.isNotEmpty) ...[
            Padding(padding: const EdgeInsets.all(14), child: Text(tr.t('Tarihin Biyan Bashi', 'Debt Payments'), style: const TextStyle(fontWeight: FontWeight.bold))),
            ..._payments.take(10).map((p) => ListTile(dense: true, leading: const Icon(Icons.check_circle, color: Colors.green), title: Text('${p.customerName} • ${fmtMoney(p.amount)}'), subtitle: Text('${p.method} • ${p.staffName}'))),
          ],
        ])),
      ]),
    );
  }
}

class AdminSettingsPage extends StatefulWidget {
  final StaffUser user;
  final AppStrings tr;
  final int initialTab;
  final VoidCallback onToggleLang;
  final VoidCallback onChanged;
  final VoidCallback onLogout;
  const AdminSettingsPage({super.key, required this.user, required this.tr, this.initialTab = 0, required this.onToggleLang, required this.onChanged, required this.onLogout});
  @override
  State<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends State<AdminSettingsPage> {
  List<ExpenseRecord> _expenses = [];
  List<StaffUser> _staff = [];
  List<AuditLogRecord> _logs = [];
  List<SyncOutboxRecord> _outbox = [];
  List<File> _backups = [];
  Map<String, String> _shop = {};
  bool get _isAdmin => widget.user.role == StaffRole.admin;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final exp = await AmanaDb.instance.getExpenses();
    final staff = await AmanaDb.instance.getStaff();
    final logs = await AmanaDb.instance.getAuditLogs();
    final outbox = await AmanaDb.instance.getOutbox(onlyPending: true);
    final backups = await AmanaDb.instance.listLocalBackups();
    final shop = await AmanaDb.instance.getShopSettings();
    if (mounted) setState(() { _expenses = exp; _staff = staff; _logs = logs; _outbox = outbox; _backups = backups; _shop = shop; });
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr.t('Gudanarwa & Sync', 'Admin & Sync')),
          actions: [TextButton(onPressed: widget.onToggleLang, style: TextButton.styleFrom(foregroundColor: Colors.white), child: Text(tr.en ? 'HA' : 'EN', style: const TextStyle(fontWeight: FontWeight.bold)))],
          bottom: TabBar(isScrollable: true, labelColor: Colors.white, unselectedLabelColor: Colors.white70, tabs: [Tab(text: tr.t('Kashe Kuɗi', 'Expenses')), Tab(text: tr.t('Ma\'aikata', 'Staff')), const Tab(text: 'Backup & Sync'), Tab(text: tr.t('Tarihin Ayyuka', 'Audit'))]),
        ),
        body: TabBarView(children: [
          Scaffold(
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () async {
                String cat = 'Sufuri';
                final desc = TextEditingController(), amt = TextEditingController();
                await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
                  title: Text(tr.t('Kashe Kuɗi', 'Add Expense')),
                  content: Column(mainAxisSize: MainAxisSize.min, children: [
                    DropdownButton<String>(isExpanded: true, value: cat, items: ['Haya', 'Sufuri', 'Wuta/Fetur', 'Albashi', 'Sauransu'].map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) { if (v != null) setD(() => cat = v); }),
                    TextField(controller: desc, decoration: InputDecoration(labelText: tr.t('Bayani', 'Description'))),
                    TextField(controller: amt, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Adadi', 'Amount'))),
                  ]),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                    FilledButton(onPressed: () async { await AmanaDb.instance.addExpense(category: cat, description: desc.text, amount: parseNum(amt.text), actor: widget.user); if (!ctx.mounted) return; Navigator.pop(ctx); await _load(); widget.onChanged(); }, child: Text(tr.save)),
                  ],
                )));
              },
              icon: const Icon(Icons.add),
              label: Text(tr.t('Kashe Kuɗi', 'Expense')),
            ),
            body: ListView.builder(padding: const EdgeInsets.only(bottom: 80), itemCount: _expenses.length, itemBuilder: (_, i) => Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(title: Text('${_expenses[i].category} • ${fmtMoney(_expenses[i].amount)}', style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text(_expenses[i].description)))),
          ),
          !_isAdmin
              ? Center(child: Text(tr.noAccess))
              : Scaffold(
                  floatingActionButton: FloatingActionButton.extended(
                    onPressed: () async {
                      final n = TextEditingController(), p = TextEditingController();
                      StaffRole r = StaffRole.cashier;
                      await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
                        title: Text(tr.t('Ƙara Ma\'aikaci', 'Add Staff')),
                        content: Column(mainAxisSize: MainAxisSize.min, children: [
                          TextField(controller: n, decoration: InputDecoration(labelText: tr.t('Suna', 'Name'))),
                          TextField(controller: p, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'PIN')),
                          DropdownButton<StaffRole>(isExpanded: true, value: r, items: StaffRole.values.map((x) => DropdownMenuItem(value: x, child: Text(x.label))).toList(), onChanged: (v) { if (v != null) setD(() => r = v); }),
                        ]),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                          FilledButton(onPressed: () async { try { await AmanaDb.instance.addStaff(name: n.text, role: r, pin: p.text, actor: widget.user); if (!ctx.mounted) return; Navigator.pop(ctx); await _load(); } catch (e) { if (!ctx.mounted) return; ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e'))); } }, child: Text(tr.save)),
                        ],
                      )));
                    },
                    icon: const Icon(Icons.person_add),
                    label: Text(tr.t('Ma\'aikaci', 'Staff')),
                  ),
                  body: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: _staff.length,
                    itemBuilder: (_, i) {
                      final st = _staff[i];
                      return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(
                        title: Text(st.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${st.role.label} • ${st.active ? "Active" : "Disabled"}'),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) async {
                            if (v == 'pin') {
                              final c = TextEditingController();
                              await showDialog(context: context, builder: (ctx) => AlertDialog(
                                title: Text('PIN: ${st.name}'),
                                content: TextField(controller: c, obscureText: true, keyboardType: TextInputType.number),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                                  FilledButton(onPressed: () async { if (c.text.trim().length >= 4) { await AmanaDb.instance.updateStaffPin(staffId: st.id!, newPin: c.text, actor: widget.user); if (!ctx.mounted) return; Navigator.pop(ctx); } }, child: Text(tr.save)),
                                ],
                              ));
                            } else {
                              await AmanaDb.instance.toggleStaffActive(st.id!, !st.active, widget.user);
                              await _load();
                            }
                          },
                          itemBuilder: (_) => [const PopupMenuItem(value: 'pin', child: Text('Change PIN')), if (st.id != widget.user.id) PopupMenuItem(value: 't', child: Text(st.active ? 'Disable' : 'Enable'))],
                        ),
                      ));
                    },
                  ),
                ),
          !_isAdmin
              ? Center(child: Text(tr.noAccess))
              : ListView(padding: const EdgeInsets.all(12), children: [
                  Card(child: ListTile(leading: const Icon(Icons.translate), title: Text(tr.t('Yare (Language)', 'Language')), subtitle: Text(tr.en ? 'English' : 'Hausa'), trailing: FilledButton.tonal(onPressed: widget.onToggleLang, child: Text(tr.en ? 'Hausa' : 'English')))),
                  Card(child: ListTile(
                    leading: const Icon(Icons.store),
                    title: Text(_shop['shop_name'] ?? 'AMANA'),
                    subtitle: Text('Sync URL: ${(_shop['sync_url'] ?? '').isEmpty ? "-" : _shop['sync_url']}'),
                    trailing: FilledButton.tonal(onPressed: () async {
                      final sn = TextEditingController(text: _shop['shop_name']), sp = TextEditingController(text: _shop['shop_phone']), sa = TextEditingController(text: _shop['shop_address']), su = TextEditingController(text: _shop['sync_url']);
                      await showDialog(context: context, builder: (ctx) => AlertDialog(
                        title: const Text('Shop & Sync'),
                        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
                          TextField(controller: sn, decoration: const InputDecoration(labelText: 'Shop Name')),
                          TextField(controller: sp, decoration: const InputDecoration(labelText: 'Phone')),
                          TextField(controller: sa, decoration: const InputDecoration(labelText: 'Address')),
                          TextField(controller: su, decoration: const InputDecoration(labelText: 'Sync URL')),
                        ])),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                          FilledButton(onPressed: () async { await AmanaDb.instance.saveShopSettings({'shop_name': sn.text, 'shop_phone': sp.text, 'shop_address': sa.text, 'sync_url': su.text}, widget.user); if (!ctx.mounted) return; Navigator.pop(ctx); await _load(); }, child: Text(tr.save)),
                        ],
                      ));
                    }, child: Text(tr.edit)),
                  )),
                  Card(child: ListTile(leading: const Icon(Icons.cloud_upload), title: Text('Outbox (${_outbox.length})'), trailing: FilledButton(onPressed: () async {
                    try { final n = await AmanaDb.instance.runCloudSync(widget.user); if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Synced $n'))); await _load(); } catch (e) { if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'))); }
                  }, child: const Text('Sync')))),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(onPressed: () async { final f = await AmanaDb.instance.saveLocalBackupFile(); if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved: ${f.path.split('/').last}'))); await _load(); }, icon: const Icon(Icons.save), label: const Text('Backup')),
                    OutlinedButton.icon(onPressed: () async { await Clipboard.setData(ClipboardData(text: await AmanaDb.instance.exportBackupJson())); if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('JSON Copied!'))); }, icon: const Icon(Icons.copy), label: const Text('Copy JSON')),
                    OutlinedButton.icon(onPressed: () async {
                      final c = TextEditingController();
                      await showDialog(context: context, builder: (ctx) => AlertDialog(
                        title: const Text('Restore JSON'),
                        content: TextField(controller: c, maxLines: 5, decoration: const InputDecoration(border: OutlineInputBorder())),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                          FilledButton(onPressed: () async { try { await AmanaDb.instance.restoreBackupJson(c.text.trim()); if (!ctx.mounted) return; Navigator.pop(ctx); widget.onLogout(); } catch (e) { if (!ctx.mounted) return; ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e'))); } }, child: const Text('Restore')),
                        ],
                      ));
                    }, icon: const Icon(Icons.restore), label: const Text('Restore JSON')),
                  ]),
                  ..._backups.map((f) => ListTile(leading: const Icon(Icons.description), title: Text(f.path.split('/').last), trailing: TextButton(onPressed: () async { await AmanaDb.instance.restoreBackupJson(await f.readAsString()); if (!mounted) return; widget.onLogout(); }, child: const Text('Restore')))),
                ]),
          widget.user.role == StaffRole.cashier
              ? Center(child: Text(tr.noAccess))
              : ListView.builder(itemCount: _logs.length, itemBuilder: (_, i) => ListTile(dense: true, leading: const Icon(Icons.history), title: Text('${_logs[i].action} • ${_logs[i].actorName}'), subtitle: Text(_logs[i].details))),
        ]),
      ),
    );
  }
}
