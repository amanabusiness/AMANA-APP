import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'amana_db.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AmanaBusinessApp());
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
  String get pinLenErr => t('Shigar da PIN aƙalla lambobi 4', 'Enter at least 4 digits');
  String get pinBadErr => t('PIN ba daidai ba ne ko an kashe asusun.', 'Invalid PIN or inactive user.');
  String get defaultPinHint => t(
      'PIN na farko na Admin: 1234\n(Ka sauya PIN a Gudanarwa bayan ka shiga)',
      'Default Admin PIN: 1234\n(Change PIN in Admin Settings after login)');

  String get tabHome => t('Falo', 'Home');
  String get tabSales => t('Sayarwa', 'Sales');
  String get tabItems => t('Kaya', 'Items');
  String get tabPurchase => t('Saye', 'Purchase');
  String get tabClients => t('Kwastomomi', 'Clients');

  String get todaySales => t('Cinikin Yau', 'Today Sales');
  String get todayProfit => t('Ribar Yau (WAC)', 'Today Profit (WAC)');
  String get todayExpenses => t('Kashe Kuɗin Yau', 'Today Expenses');
  String get clientDebt => t('Bashin Kwastomomi', 'Client Debt');
  String get supplierDebt => t('Bashin Suppliers', 'Supplier Debt');
  String get lowStock => t('Ƙananan Kaya', 'Low Stock');
  String get itemsWord => t('iri', 'items');

  String get quickActions => t('Ayyuka Masu Sauri', 'Quick Actions');
  String get addSales => t('Ƙara Ciniki (Add Sales)', 'Add Sales');
  String get addItems => t('Ƙara Kaya (Add Items)', 'Add Items');
  String get addPurchase => t('Ƙara Saye (Add Purchase)', 'Add Purchase');
  String get addClient => t('Ƙara Kwastoma (Add Client)', 'Add Client');
  String get expensesBtn => t('Kashe Kuɗi (Expenses)', 'Expenses');
  String get adminBtn => t('Gudanarwa & Sync', 'Admin & Sync');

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
      await db.rawInsert(
        "INSERT OR REPLACE INTO app_settings (key, value) VALUES ('lang', ?)",
        [next ? 'en' : 'ha'],
      );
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
    if (_user == null) {
      return PinLockScreen(
        tr: widget.tr,
        onToggleLang: widget.onToggleLang,
        onAuthenticated: (u) => setState(() => _user = u),
      );
    }
    return MainShell(
      user: _user!,
      tr: widget.tr,
      onToggleLang: widget.onToggleLang,
      onLogout: () => setState(() => _user = null),
    );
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
      setState(() => _error = widget.tr.pinLenErr);
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final user = await AmanaDb.instance.authenticatePin(pin);
      if (!mounted) return;
      if (user == null) {
        setState(() { _error = widget.tr.pinBadErr; _loading = false; });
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
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: const Icon(Icons.translate, size: 18),
              label: Text(tr.en ? 'Hausa' : 'English'),
              onPressed: widget.onToggleLang,
            ),
          ),
        ],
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
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _loading ? null : _submit,
                      icon: const Icon(Icons.lock_open),
                      label: Text(_loading ? tr.checking : tr.signIn),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(8)),
                    child: Text(tr.defaultPinHint, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF1B5E20))),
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

  void _openAdminPage({int initialTab = 0}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AdminSettingsPage(
        user: widget.user,
        tr: widget.tr,
        initialTab: initialTab,
        onToggleLang: widget.onToggleLang,
        onChanged: _refresh,
        onLogout: () {
          Navigator.of(context).pop();
          widget.onLogout();
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    final pages = [
      DashboardTab(
        key: ValueKey('d_${_tick}_${tr.en}'),
        user: widget.user,
        tr: tr,
        onNavigate: (i) => setState(() => _tab = i),
        onOpenAdmin: (t) => _openAdminPage(initialTab: t),
      ),
      SalesTab(key: ValueKey('s_${_tick}_${tr.en}'), user: widget.user, tr: tr, onSaleCompleted: _refresh),
      ItemsTab(key: ValueKey('i_${_tick}_${tr.en}'), user: widget.user, tr: tr, onChanged: _refresh),
      PurchaseTab(key: ValueKey('p_${_tick}_${tr.en}'), user: widget.user, tr: tr, onChanged: _refresh),
      ClientsTab(key: ValueKey('c_${_tick}_${tr.en}'), user: widget.user, tr: tr, onChanged: _refresh),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr.appName, style: const TextStyle(fontSize: 15)),
          Text('${widget.user.name} • ${widget.user.role.label}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ]),
        actions: [
          TextButton(
            onPressed: widget.onToggleLang,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: Text(tr.en ? 'HA' : 'EN', style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          IconButton(tooltip: tr.adminBtn, icon: const Icon(Icons.settings), onPressed: () => _openAdminPage(initialTab: 0)),
          IconButton(tooltip: tr.t('Fita', 'Logout'), icon: const Icon(Icons.logout), onPressed: widget.onLogout),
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

// ============================================================================
// HOME / DASHBOARD (SEPARATE QUICK BUTTONS FOR SALES, ITEMS, PURCHASE, CLIENT)
// ============================================================================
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
          _card(tr.todaySales, fmtMoney(s.todaySales), Icons.trending_up, const Color(0xFF0D6E4F)),
          if (widget.user.role != StaffRole.cashier)
            _card(tr.todayProfit, fmtMoney(s.todayProfit), Icons.monetization_on, Colors.blue.shade700),
          _card(tr.todayExpenses, fmtMoney(s.todayExpenses), Icons.receipt_long, Colors.orange.shade800),
          _card(tr.clientDebt, fmtMoney(s.totalReceivables), Icons.people_alt, Colors.red.shade700),
          _card(tr.supplierDebt, fmtMoney(s.totalPayables), Icons.local_shipping, Colors.purple.shade700),
          _card(tr.lowStock, '${s.lowStockCount} ${tr.itemsWord}', Icons.warning_amber, Colors.amber.shade800),
        ]),
        const SizedBox(height: 16),
        Text(tr.quickActions, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.2,
          children: [
            FilledButton.icon(onPressed: () => widget.onNavigate(1), icon: const Icon(Icons.point_of_sale), label: Text(tr.addSales)),
            FilledButton.tonalIcon(onPressed: () => widget.onNavigate(2), icon: const Icon(Icons.add_box), label: Text(tr.addItems)),
            FilledButton.tonalIcon(onPressed: () => widget.onNavigate(3), icon: const Icon(Icons.shopping_cart_checkout), label: Text(tr.addPurchase)),
            FilledButton.tonalIcon(onPressed: () => widget.onNavigate(4), icon: const Icon(Icons.person_add), label: Text(tr.addClient)),
            OutlinedButton.icon(onPressed: () => widget.onOpenAdmin(0), icon: const Icon(Icons.money_off), label: Text(tr.expensesBtn)),
            OutlinedButton.icon(onPressed: () => widget.onOpenAdmin(2), icon: const Icon(Icons.cloud_sync), label: Text('${tr.adminBtn} (${s.pendingSyncCount})')),
          ],
        ),
      ]),
    );
  }

  Widget _card(String t, String v, IconData i, Color c) {
    final w = (MediaQuery.of(context).size.width - 38) / 2;
    return SizedBox(
      width: w < 150 ? double.infinity : w,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, color: c, size: 22),
            const SizedBox(height: 8),
            Text(t, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            Text(v, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: c)),
          ]),
        ),
      ),
    );
  }
}

// ============================================================================
// 1. SALES TAB (ADD SALES POS + SALES HISTORY / RECEIPT / REFUND)
// ============================================================================
class SalesTab extends StatefulWidget {
  final StaffUser user;
  final AppStrings tr;
  final VoidCallback onSaleCompleted;
  const SalesTab({super.key, required this.user, required this.tr, required this.onSaleCompleted});
  @override
  State<SalesTab> createState() => _SalesTabState();
}

class _SalesTabState extends State<SalesTab> {
  int _sub = 0; // 0: Add Sales (POS), 1: Sales History
  List<Product> _products = [];
  List<SaleRecord> _sales = [];
  final List<CartLine> _cart = [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await AmanaDb.instance.getProducts(query: _query);
    final sales = await AmanaDb.instance.getSales();
    if (mounted) setState(() { _products = list; _sales = sales; });
  }

  void _addToCart(Product prod) {
    if (prod.stockQty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.tr.t('${prod.name} ya ƙare!', '${prod.name} is out of stock!'))));
      return;
    }
    setState(() {
      final idx = _cart.indexWhere((c) => c.product.id == prod.id);
      if (idx >= 0) {
        if (_cart[idx].qty + 1 <= prod.stockQty) _cart[idx].qty += 1;
      } else {
        _cart.add(CartLine(product: prod, qty: 1, unitPrice: prod.sellPrice, unitCost: prod.wacCost));
      }
    });
  }

  double get _subTotal => _cart.fold(0, (s, l) => s + l.lineTotal);
  double get _cnt => _cart.fold(0, (s, l) => s + l.qty);

  Future<void> _checkoutModal() async {
    final tr = widget.tr;
    final customers = await AmanaDb.instance.getCustomers();
    if (!mounted) return;
    final discCtrl = TextEditingController(text: '0');
    final paidCtrl = TextEditingController(text: _subTotal.toStringAsFixed(0));
    String method = 'Cash';
    Customer? cust;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final disc = parseNum(discCtrl.text);
          final total = (_subTotal - disc) < 0 ? 0.0 : (_subTotal - disc);
          final paid = parseNum(paidCtrl.text);
          final debt = (total - paid) > 0 ? (total - paid) : 0.0;
          return Padding(
            padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(tr.t('Kammala Ciniki', 'Complete Sale'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ..._cart.map((l) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.product.name),
                      subtitle: Text('${l.qty} x ${fmtMoney(l.unitPrice)}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () {
                          setState(() => l.qty > 1 ? l.qty -= 1 : _cart.remove(l));
                          setS(() => paidCtrl.text = (_subTotal - parseNum(discCtrl.text)).clamp(0, double.infinity).toStringAsFixed(0));
                        }),
                        IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () {
                          if (l.qty + 1 <= l.product.stockQty) {
                            setState(() => l.qty += 1);
                            setS(() => paidCtrl.text = (_subTotal - parseNum(discCtrl.text)).clamp(0, double.infinity).toStringAsFixed(0));
                          }
                        }),
                      ]),
                    )),
                const Divider(),
                Row(children: [
                  Expanded(child: TextField(controller: discCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Ragi', 'Discount'), border: const OutlineInputBorder()), onChanged: (_) => setS(() {}))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('An Biya', 'Amount Paid'), border: const OutlineInputBorder()), onChanged: (_) => setS(() {}))),
                ]),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Cash', 'Transfer', 'POS Card', 'Credit'].map((m) => ChoiceChip(
                    label: Text(m == 'Credit' ? tr.t('Bashi', 'Credit') : m),
                    selected: method == m,
                    onSelected: (_) => setS(() {
                      method = m;
                      paidCtrl.text = m == 'Credit' ? '0' : total.toStringAsFixed(0);
                    }),
                  )).toList(),
                ),
                const SizedBox(height: 10),
                DropdownButton<Customer?>(
                  isExpanded: true,
                  value: cust,
                  items: [
                    DropdownMenuItem<Customer?>(value: null, child: Text(tr.t('Walk-in (Babu Suna)', 'Walk-in Client'))),
                    ...customers.map((c) => DropdownMenuItem<Customer?>(value: c, child: Text('${c.name} (${c.phone})'))),
                  ],
                  onChanged: (v) => setS(() => cust = v),
                ),
                const SizedBox(height: 10),
                Text('${tr.t("Jimilla", "Total")}: ${fmtMoney(total)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                if (debt > 0) Text('${tr.t("Bashi", "Debt")}: ${fmtMoney(debt)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _cart.isEmpty ? null : () async {
                    try {
                      final res = await AmanaDb.instance.checkoutSale(
                        cart: List.from(_cart), discount: disc, amountPaid: paid,
                        paymentMethod: method, customer: cust, actor: widget.user,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      setState(() => _cart.clear());
                      await _load();
                      widget.onSaleCompleted();
                      if (!mounted) return;
                      await showReceiptOptionsDialog(context, tr, res.sale, res.items);
                    } catch (e) {
                      if (!ctx.mounted) return;
                      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
                    }
                  },
                  icon: const Icon(Icons.check_circle),
                  label: Text(tr.t('Tabbatar & Fitar da Rasit', 'Confirm Sale & Receipt')),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  Future<void> _refundDialog(SaleRecord s) async {
    final tr = widget.tr;
    final pin = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Refund ${s.receiptNo}'),
        content: TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Shigar da Admin PIN', 'Enter Admin PIN'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                final admin = await AmanaDb.instance.verifyAdminPin(pin.text);
                if (admin == null) throw Exception(tr.t('PIN ɗin ba na Admin ba ne!', 'Invalid Admin PIN!'));
                await AmanaDb.instance.refundSale(saleId: s.id!, adminApprover: admin);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                await _load();
                widget.onSaleCompleted();
              } catch (e) {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
              }
            },
            child: Text(tr.t('Tabbatar Refund', 'Confirm Refund')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
        child: SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, label: Text(tr.addSales)),
            ButtonSegment(value: 1, label: Text(tr.t('Tarihin Ciniki', 'Sales History'))),
          ],
          selected: {_sub},
          onSelectionChanged: (s) => setState(() => _sub = s.first),
        ),
      ),
      if (_sub == 0) ...[
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(
            decoration: InputDecoration(hintText: tr.t('Nemo kaya ta suna ko SKU...', 'Search items by name or SKU...'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder()),
            onChanged: (v) { _query = v; _load(); },
          ),
        ),
        Expanded(
          child: _products.isEmpty
              ? Center(child: Text(tr.t('Babu kaya tukuna. Je "Kaya" ka ƙara kaya.', 'No items yet. Go to "Items" to add items.')))
              : ListView.builder(
                  itemCount: _products.length,
                  itemBuilder: (_, i) {
                    final p = _products[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: ListTile(
                        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('SKU: ${p.sku} • ${tr.t("Sito", "Stock")}: ${p.stockQty} ${p.unit}'),
                        trailing: FilledButton.tonal(onPressed: () => _addToCart(p), child: Text('${fmtMoney(p.sellPrice)} +')),
                      ),
                    );
                  },
                ),
        ),
        if (_cart.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            color: const Color(0xFF0D6E4F),
            child: Row(children: [
              Expanded(child: Text('${tr.t("Kwando", "Cart")}: ${_cnt.toStringAsFixed(0)} • ${fmtMoney(_subTotal)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF0D6E4F)),
                onPressed: _checkoutModal,
                child: Text(tr.t('Biya / Rasit', 'Pay / Receipt')),
              ),
            ]),
          ),
      ] else
        Expanded(
          child: ListView.builder(
            itemCount: _sales.length,
            itemBuilder: (_, i) {
              final s = _sales[i];
              final ref = s.status == 'refunded';
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: ListTile(
                  title: Text('${s.receiptNo} • ${fmtMoney(s.total)}', style: TextStyle(fontWeight: FontWeight.bold, decoration: ref ? TextDecoration.lineThrough : null)),
                  subtitle: Text('${s.customerName} • ${s.paymentMethod}${ref ? " • REFUNDED" : ""}'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(icon: const Icon(Icons.print), onPressed: () async {
                      final items = await AmanaDb.instance.getSaleItems(s.id!);
                      if (!mounted) return;
                      await showReceiptOptionsDialog(context, tr, s, items);
                    }),
                    if (!ref) IconButton(icon: const Icon(Icons.undo, color: Colors.red), onPressed: () => _refundDialog(s)),
                  ]),
                ),
              );
            },
          ),
        ),
    ]);
  }
}

Future<void> showReceiptOptionsDialog(BuildContext context, AppStrings tr, SaleRecord sale, List<SaleItemRecord> items) async {
  final shop = await AmanaDb.instance.getShopSettings();
  if (!context.mounted) return;
  ReceiptPaper paper = ReceiptPaper.thermal80;
  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: Text('${tr.t("Rasit", "Receipt")}: ${sale.receiptNo}'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${tr.t("Kwastoma", "Client")}: ${sale.customerName}'),
          Text('${tr.t("Jimilla", "Total")}: ${fmtMoney(sale.total)} | ${tr.t("An biya", "Paid")}: ${fmtMoney(sale.amountPaid)}'),
          const SizedBox(height: 10),
          Wrap(spacing: 6, children: [
            ChoiceChip(label: const Text('80mm'), selected: paper == ReceiptPaper.thermal80, onSelected: (_) => setD(() => paper = ReceiptPaper.thermal80)),
            ChoiceChip(label: const Text('58mm'), selected: paper == ReceiptPaper.thermal58, onSelected: (_) => setD(() => paper = ReceiptPaper.thermal58)),
            ChoiceChip(label: const Text('A4'), selected: paper == ReceiptPaper.a4, onSelected: (_) => setD(() => paper = ReceiptPaper.a4)),
          ]),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.close)),
          OutlinedButton.icon(onPressed: () => ReceiptService.shareReceipt(paper: paper, shop: shop, sale: sale, items: items), icon: const Icon(Icons.share), label: Text(tr.t('Aika PDF', 'Share PDF'))),
          FilledButton.icon(onPressed: () => ReceiptService.printReceipt(paper: paper, shop: shop, sale: sale, items: items), icon: const Icon(Icons.print), label: Text(tr.t('Buga', 'Print'))),
        ],
      ),
    ),
  );
}

// ============================================================================
// 2. ITEMS TAB (ONLY PRODUCTS: ADD ITEM, EDIT ITEM, STOCK & WAC VIEW)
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
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? tr.addItems : tr.t('Gyara Kaya', 'Edit Item')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: sku, decoration: const InputDecoration(labelText: 'SKU')),
            TextField(controller: name, decoration: InputDecoration(labelText: tr.t('Sunan Kaya', 'Item Name'))),
            TextField(controller: unit, decoration: InputDecoration(labelText: tr.t('Ma\'auni (pcs/kg)', 'Unit (pcs/kg)'))),
            if (existing == null) ...[
              TextField(controller: qty, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Adadi na Farko', 'Initial Stock'))),
              TextField(controller: cost, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Farashin Saye', 'Cost Price'))),
            ],
            TextField(controller: sell, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Farashin Sayarwa', 'Selling Price'))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
          FilledButton(onPressed: () async {
            if (name.text.trim().isEmpty) return;
            await AmanaDb.instance.saveProduct(Product(
              id: existing?.id, sku: sku.text.trim(), name: name.text.trim(),
              unit: unit.text.trim().isEmpty ? 'pcs' : unit.text.trim(),
              stockQty: existing?.stockQty ?? parseNum(qty.text),
              wacCost: existing?.wacCost ?? parseNum(cost.text),
              sellPrice: parseNum(sell.text), updatedAt: DateTime.now().toIso8601String(),
            ), widget.user);
            if (!ctx.mounted) return;
            Navigator.pop(ctx);
            await _load();
            widget.onChanged();
          }, child: Text(tr.save)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    return Scaffold(
      floatingActionButton: _canEdit
          ? FloatingActionButton.extended(onPressed: () => _itemDialog(), icon: const Icon(Icons.add), label: Text(tr.addItems))
          : null,
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(
            decoration: InputDecoration(hintText: tr.t('Nemo kaya...', 'Search items...'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder()),
            onChanged: (v) { _query = v; _load(); },
          ),
        ),
        Expanded(
          child: _products.isEmpty
              ? Center(child: Text(tr.t('Babu kaya tukuna.', 'No items yet.')))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: _products.length,
                  itemBuilder: (_, i) {
                    final p = _products[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: ListTile(
                        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${tr.t("Sito", "Stock")}: ${p.stockQty} ${p.unit} • WAC: ${fmtMoney(p.wacCost)} • ${tr.t("Sayarwa", "Sell")}: ${fmtMoney(p.sellPrice)}'),
                        trailing: _canEdit ? IconButton(icon: const Icon(Icons.edit), onPressed: () => _itemDialog(existing: p)) : null,
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

// ============================================================================
// 3. PURCHASE TAB (ONLY PURCHASES: QUICK RECEIVE STOCK + PO + SUPPLIERS)
// ============================================================================
class PurchaseTab extends StatefulWidget {
  final StaffUser user;
  final AppStrings tr;
  final VoidCallback onChanged;
  const PurchaseTab({super.key, required this.user, required this.tr, required this.onChanged});
  @override
  State<PurchaseTab> createState() => _PurchaseTabState();
}

class _PurchaseTabState extends State<PurchaseTab> {
  int _sub = 0; // 0: Purchases / PO, 1: Suppliers
  List<Product> _products = [];
  List<PurchaseOrderRecord> _pos = [];
  List<Supplier> _suppliers = [];
  bool get _canEdit => widget.user.role != StaffRole.cashier;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await AmanaDb.instance.getProducts();
    final po = await AmanaDb.instance.getPurchaseOrders();
    final s = await AmanaDb.instance.getSuppliers();
    if (mounted) setState(() { _products = p; _pos = po; _suppliers = s; });
  }

  Future<void> _quickRestockDialog() async {
    final tr = widget.tr;
    if (_products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr.t('Fara ƙara kaya a shafin Items tukuna.', 'Add an item in Items tab first.'))));
      return;
    }
    Product prod = _products.first;
    final qty = TextEditingController();
    final cost = TextEditingController(text: prod.wacCost.toStringAsFixed(0));
    final sell = TextEditingController(text: prod.sellPrice.toStringAsFixed(0));
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(tr.t('Karɓar Sabon Saye (WAC)', 'Receive Purchase Stock (WAC)')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButton<Product>(
              isExpanded: true,
              value: prod,
              items: _products.map((p) => DropdownMenuItem(value: p, child: Text('${p.name} (${p.stockQty})'))).toList(),
              onChanged: (v) {
                if (v != null) {
                  setD(() {
                    prod = v;
                    cost.text = v.wacCost.toStringAsFixed(0);
                    sell.text = v.sellPrice.toStringAsFixed(0);
                  });
                }
              },
            ),
            TextField(controller: qty, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Adadin da aka saya', 'Purchased Qty'))),
            TextField(controller: cost, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Farashin Saye', 'Purchase Price'))),
            TextField(controller: sell, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Farashin Sayarwa', 'Selling Price'))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
            FilledButton(onPressed: () async {
              try {
                await AmanaDb.instance.receiveStock(productId: prod.id!, addedQty: parseNum(qty.text), purchasePrice: parseNum(cost.text), newSellPrice: parseNum(sell.text), actor: widget.user);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                await _load();
                widget.onChanged();
              } catch (e) {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
              }
            }, child: Text(tr.save)),
          ],
        ),
      ),
    );
  }

  Future<void> _createPoDialog() async {
    final tr = widget.tr;
    if (_suppliers.isEmpty || _products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr.t('Fara ƙara Supplier da Kaya tukuna.', 'Add a Supplier and an Item first.'))));
      return;
    }
    Supplier sup = _suppliers.first;
    Product prod = _products.first;
    final qty = TextEditingController(text: '10'), cost = TextEditingController(text: prod.wacCost.toStringAsFixed(0)), paid = TextEditingController(text: '0');
    final items = <CartLine>[];
    bool recvNow = true;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(tr.t('Sabon Purchase Order (Supplier)', 'New Supplier Purchase Order')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButton<Supplier>(isExpanded: true, value: sup, items: _suppliers.map((s) => DropdownMenuItem(value: s, child: Text(s.name))).toList(), onChanged: (v) { if (v != null) setD(() => sup = v); }),
              DropdownButton<Product>(isExpanded: true, value: prod, items: _products.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(), onChanged: (v) { if (v != null) setD(() { prod = v; cost.text = v.wacCost.toStringAsFixed(0); }); }),
              Row(children: [
                Expanded(child: TextField(controller: qty, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Adadi', 'Qty')))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: cost, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Farashi', 'Cost')))),
                IconButton(icon: const Icon(Icons.add_circle, color: Color(0xFF0D6E4F)), onPressed: () {
                  final q = parseNum(qty.text);
                  if (q > 0) setD(() => items.add(CartLine(product: prod, qty: q, unitPrice: prod.sellPrice, unitCost: parseNum(cost.text))));
                }),
              ]),
              ...items.map((l) => Text('${l.product.name}: ${l.qty} x ${fmtMoney(l.unitCost)}')),
              TextField(controller: paid, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Kuɗin da aka Biya', 'Amount Paid'))),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(tr.t('Karɓi kaya nan take', 'Receive stock now')), value: recvNow, onChanged: (v) => setD(() => recvNow = v)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
            FilledButton(onPressed: () async {
              try {
                await AmanaDb.instance.createPurchaseOrder(supplier: sup, items: items, amountPaid: parseNum(paid.text), receiveNow: recvNow, actor: widget.user);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                await _load();
                widget.onChanged();
              } catch (e) {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
              }
            }, child: Text(tr.save)),
          ],
        ),
      ),
    );
  }

  Future<void> _addSupplierDialog() async {
    final tr = widget.tr;
    final name = TextEditingController(), phone = TextEditingController(), addr = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.t('Sabon Supplier', 'Add Supplier')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: InputDecoration(labelText: tr.t('Suna', 'Name'))),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: tr.t('Waya', 'Phone'))),
          TextField(controller: addr, decoration: InputDecoration(labelText: tr.t('Adireshi', 'Address'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
          FilledButton(onPressed: () async {
            if (name.text.trim().isEmpty) return;
            await AmanaDb.instance.saveSupplier(Supplier(name: name.text.trim(), phone: phone.text.trim(), address: addr.text.trim(), createdAt: DateTime.now().toIso8601String()), widget.user);
            if (!ctx.mounted) return;
            Navigator.pop(ctx);
            await _load();
            widget.onChanged();
          }, child: Text(tr.save)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(10),
        child: SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, label: Text(tr.t('Saye (Purchases)', 'Purchases'))),
            const ButtonSegment(value: 1, label: Text('Suppliers')),
          ],
          selected: {_sub},
          onSelectionChanged: (s) => setState(() => _sub = s.first),
        ),
      ),
      Expanded(
        child: _sub == 0
            ? Scaffold(
                floatingActionButton: _canEdit
                    ? FloatingActionButton.extended(
                        onPressed: () async {
                          await showModalBottomSheet(
                            context: context,
                            builder: (ctx) => SafeArea(
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                ListTile(
                                  leading: const Icon(Icons.flash_on, color: Color(0xFF0D6E4F)),
                                  title: Text(tr.t('Karɓi Saye Kai Tsaye (WAC)', 'Quick Stock Purchase (WAC)')),
                                  onTap: () { Navigator.pop(ctx); _quickRestockDialog(); },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.receipt_long, color: Colors.blue),
                                  title: Text(tr.t('Sabon Purchase Order (Supplier)', 'New Supplier Purchase Order')),
                                  onTap: () { Navigator.pop(ctx); _createPoDialog(); },
                                ),
                              ]),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_shopping_cart),
                        label: Text(tr.addPurchase),
                      )
                    : null,
                body: _pos.isEmpty
                    ? Center(child: Text(tr.t('Babu Purchase Order tukuna. Danna "+ Ƙara Saye".', 'No purchases yet. Tap "+ Add Purchase".')))
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: _pos.length,
                        itemBuilder: (_, i) {
                          final po = _pos[i];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            child: ListTile(
                              title: Text('${po.poNumber} • ${po.supplierName}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('${tr.t("Jimilla", "Total")}: ${fmtMoney(po.totalAmount)} • ${po.status.toUpperCase()}'),
                              trailing: po.status == 'pending' && _canEdit
                                  ? FilledButton(onPressed: () async { await AmanaDb.instance.receivePurchaseOrder(po.id!, widget.user); await _load(); widget.onChanged(); }, child: Text(tr.t('Karɓi', 'Receive')))
                                  : const Icon(Icons.check_circle, color: Colors.green),
                            ),
                          );
                        },
                      ),
              )
            : Scaffold(
                floatingActionButton: _canEdit ? FloatingActionButton.extended(onPressed: _addSupplierDialog, icon: const Icon(Icons.person_add), label: Text(tr.t('Ƙara Supplier', 'Add Supplier'))) : null,
                body: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: _suppliers.length,
                  itemBuilder: (_, i) {
                    final s = _suppliers[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: ListTile(
                        title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${s.phone} • ${tr.t("Bashi", "Owed")}: ${fmtMoney(s.balanceOwed)}'),
                        trailing: s.balanceOwed > 0 && _canEdit
                            ? FilledButton.tonal(
                                onPressed: () async {
                                  final c = TextEditingController(text: s.balanceOwed.toStringAsFixed(0));
                                  await showDialog(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text('${tr.t("Biya", "Pay")} ${s.name}'),
                                      content: TextField(controller: c, keyboardType: TextInputType.number),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                                        FilledButton(onPressed: () async {
                                          await AmanaDb.instance.paySupplier(supplierId: s.id!, amount: parseNum(c.text), actor: widget.user);
                                          if (!ctx.mounted) return;
                                          Navigator.pop(ctx);
                                          await _load();
                                          widget.onChanged();
                                        }, child: Text(tr.t('Biya', 'Pay'))),
                                      ],
                                    ),
                                  );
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
// 4. CLIENTS TAB (ONLY CLIENTS: ADD CLIENT, SEARCH, DEBT LEDGER)
// ============================================================================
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

  Future<void> _addClientDialog() async {
    final tr = widget.tr;
    final n = TextEditingController(), p = TextEditingController(), a = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.addClient),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: n, decoration: InputDecoration(labelText: tr.t('Suna', 'Client Name'))),
          TextField(controller: p, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: tr.t('Lambar Waya', 'Phone'))),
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(onPressed: _addClientDialog, icon: const Icon(Icons.person_add), label: Text(tr.addClient)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(
            decoration: InputDecoration(hintText: tr.t('Nemo kwastoma...', 'Search clients...'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder()),
            onChanged: (v) { _query = v; _load(); },
          ),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.only(bottom: 80), children: [
            ..._customers.map((c) => Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: ListTile(
                    title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${c.phone} • ${tr.t("Bashi", "Debt")}: ${fmtMoney(c.balanceDue)}'),
                    trailing: c.balanceDue > 0
                        ? FilledButton(
                            onPressed: () async {
                              final amt = TextEditingController(text: c.balanceDue.toStringAsFixed(0));
                              final note = TextEditingController();
                              String m = 'Cash';
                              await showDialog(
                                context: context,
                                builder: (ctx) => StatefulBuilder(
                                  builder: (ctx, setD) => AlertDialog(
                                    title: Text('${tr.t("Biyan Bashi", "Debt Payment")}: ${c.name}'),
                                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                                      TextField(controller: amt, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Adadi', 'Amount'))),
                                      Wrap(spacing: 6, children: ['Cash', 'Transfer', 'POS'].map((x) => ChoiceChip(label: Text(x), selected: m == x, onSelected: (_) => setD(() => m = x))).toList()),
                                      TextField(controller: note, decoration: InputDecoration(labelText: tr.t('Bayani', 'Note'))),
                                    ]),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                                      FilledButton(onPressed: () async {
                                        await AmanaDb.instance.recordDebtPayment(customerId: c.id!, amount: parseNum(amt.text), method: m, note: note.text, actor: widget.user);
                                        if (!ctx.mounted) return;
                                        Navigator.pop(ctx);
                                        await _load();
                                        widget.onChanged();
                                      }, child: Text(tr.t('Karɓi', 'Collect'))),
                                    ],
                                  ),
                                ),
                              );
                            },
                            child: Text(tr.t('Karɓi Bashi', 'Collect Debt')),
                          )
                        : Text(tr.t('Babu Bashi', 'Paid'), style: const TextStyle(color: Colors.green)),
                  ),
                )),
            if (_payments.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.all(14), child: Text(tr.t('Tarihin Biyan Bashi', 'Recent Debt Payments'), style: const TextStyle(fontWeight: FontWeight.bold))),
              ..._payments.take(15).map((p) => ListTile(dense: true, leading: const Icon(Icons.check_circle, color: Colors.green), title: Text('${p.customerName} • ${fmtMoney(p.amount)}'), subtitle: Text('${p.method} • ${p.staffName}'))),
            ],
          ]),
        ),
      ]),
    );
  }
}

// ============================================================================
// 5. ADMIN & SETTINGS PAGE (EXPENSES, STAFF, BACKUP & SYNC, AUDIT LOGS)
// ============================================================================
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
          title: Text(tr.adminBtn),
          actions: [
            TextButton(
              onPressed: widget.onToggleLang,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: Text(tr.en ? 'HA' : 'EN', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: tr.expensesBtn),
              Tab(text: tr.t('Ma\'aikata', 'Staff')),
              Tab(text: tr.t('Backup & Sync', 'Backup & Sync')),
              Tab(text: tr.t('Tarihin Ayyuka', 'Audit Logs')),
            ],
          ),
        ),
        body: TabBarView(children: [
          Scaffold(
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () async {
                String cat = 'Sufuri';
                final desc = TextEditingController(), amt = TextEditingController();
                await showDialog(
                  context: context,
                  builder: (ctx) => StatefulBuilder(
                    builder: (ctx, setD) => AlertDialog(
                      title: Text(tr.expensesBtn),
                      content: Column(mainAxisSize: MainAxisSize.min, children: [
                        DropdownButton<String>(isExpanded: true, value: cat, items: ['Haya', 'Sufuri', 'Wuta/Fetur', 'Albashi', 'Sauransu'].map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) { if (v != null) setD(() => cat = v); }),
                        TextField(controller: desc, decoration: InputDecoration(labelText: tr.t('Bayani', 'Description'))),
                        TextField(controller: amt, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Adadi', 'Amount'))),
                      ]),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                        FilledButton(onPressed: () async {
                          await AmanaDb.instance.addExpense(category: cat, description: desc.text, amount: parseNum(amt.text), actor: widget.user);
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          await _load();
                          widget.onChanged();
                        }, child: Text(tr.save)),
                      ],
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: Text(tr.t('Ƙara Kashe Kuɗi', 'Add Expense')),
            ),
            body: ListView.builder(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: _expenses.length,
              itemBuilder: (_, i) {
                final e = _expenses[i];
                return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(title: Text('${e.category} • ${fmtMoney(e.amount)}', style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('${e.description} (${e.staffName})')));
              },
            ),
          ),
          !_isAdmin
              ? Center(child: Text(tr.noAccess))
              : Scaffold(
                  floatingActionButton: FloatingActionButton.extended(
                    onPressed: () async {
                      final n = TextEditingController(), p = TextEditingController();
                      StaffRole r = StaffRole.cashier;
                      await showDialog(
                        context: context,
                        builder: (ctx) => StatefulBuilder(
                          builder: (ctx, setD) => AlertDialog(
                            title: Text(tr.t('Ƙara Ma\'aikaci', 'Add Staff')),
                            content: Column(mainAxisSize: MainAxisSize.min, children: [
                              TextField(controller: n, decoration: InputDecoration(labelText: tr.t('Suna', 'Name'))),
                              TextField(controller: p, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'PIN')),
                              DropdownButton<StaffRole>(isExpanded: true, value: r, items: StaffRole.values.map((x) => DropdownMenuItem(value: x, child: Text(x.label))).toList(), onChanged: (v) { if (v != null) setD(() => r = v); }),
                            ]),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                              FilledButton(onPressed: () async {
                                try {
                                  await AmanaDb.instance.addStaff(name: n.text, role: r, pin: p.text, actor: widget.user);
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  await _load();
                                } catch (e) {
                                  if (!ctx.mounted) return;
                                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
                                }
                              }, child: Text(tr.save)),
                            ],
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.person_add),
                    label: Text(tr.t('Ƙara Ma\'aikaci', 'Add Staff')),
                  ),
                  body: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: _staff.length,
                    itemBuilder: (_, i) {
                      final st = _staff[i];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        child: ListTile(
                          title: Text(st.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${st.role.label} • ${st.active ? tr.t("Yana aiki", "Active") : tr.t("An kashe", "Disabled")}'),
                          trailing: PopupMenuButton<String>(
                            onSelected: (v) async {
                              if (v == 'pin') {
                                final c = TextEditingController();
                                await showDialog(context: context, builder: (ctx) => AlertDialog(
                                  title: Text('${tr.t("Sauya PIN", "Change PIN")}: ${st.name}'),
                                  content: TextField(controller: c, obscureText: true, keyboardType: TextInputType.number),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                                    FilledButton(onPressed: () async {
                                      if (c.text.trim().length >= 4) {
                                        await AmanaDb.instance.updateStaffPin(staffId: st.id!, newPin: c.text, actor: widget.user);
                                        if (!ctx.mounted) return;
                                        Navigator.pop(ctx);
                                      }
                                    }, child: Text(tr.save)),
                                  ],
                                ));
                              } else {
                                await AmanaDb.instance.toggleStaffActive(st.id!, !st.active, widget.user);
                                await _load();
                              }
                            },
                            itemBuilder: (_) => [PopupMenuItem(value: 'pin', child: Text(tr.t('Sauya PIN', 'Change PIN'))), if (st.id != widget.user.id) PopupMenuItem(value: 't', child: Text(st.active ? tr.t('Kashe', 'Disable') : tr.t('Kunna', 'Enable')))],
                          ),
                        ),
                      );
                    },
                  ),
                ),
          !_isAdmin
              ? Center(child: Text(tr.noAccess))
              : ListView(padding: const EdgeInsets.all(12), children: [
                  Card(child: ListTile(
                    leading: const Icon(Icons.translate),
                    title: Text(tr.t('Yaren Manhaja (Language)', 'App Language')),
                    subtitle: Text(tr.en ? 'English' : 'Hausa'),
                    trailing: FilledButton.tonal(onPressed: widget.onToggleLang, child: Text(tr.en ? 'Koma Hausa' : 'Switch to English')),
                  )),
                  Card(child: ListTile(
                    leading: const Icon(Icons.store),
                    title: Text(_shop['shop_name'] ?? 'AMANA'),
                    subtitle: Text('Sync URL: ${(_shop['sync_url'] ?? '').isEmpty ? "-" : _shop['sync_url']}'),
                    trailing: FilledButton.tonal(onPressed: () async {
                      final sn = TextEditingController(text: _shop['shop_name']), sp = TextEditingController(text: _shop['shop_phone']),
                          sa = TextEditingController(text: _shop['shop_address']), su = TextEditingController(text: _shop['sync_url']);
                      await showDialog(context: context, builder: (ctx) => AlertDialog(
                        title: Text(tr.t('Bayanan Shago & Sync', 'Shop Info & Sync')),
                        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
                          TextField(controller: sn, decoration: InputDecoration(labelText: tr.t('Sunan Shago', 'Shop Name'))),
                          TextField(controller: sp, decoration: InputDecoration(labelText: tr.t('Waya', 'Phone'))),
                          TextField(controller: sa, decoration: InputDecoration(labelText: tr.t('Adireshi', 'Address'))),
                          TextField(controller: su, decoration: const InputDecoration(labelText: 'Cloud Sync URL')),
                        ])),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                          FilledButton(onPressed: () async {
                            await AmanaDb.instance.saveShopSettings({'shop_name': sn.text, 'shop_phone': sp.text, 'shop_address': sa.text, 'sync_url': su.text}, widget.user);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            await _load();
                          }, child: Text(tr.save)),
                        ],
                      ));
                    }, child: Text(tr.edit)),
                  )),
                  Card(child: ListTile(
                    leading: const Icon(Icons.cloud_upload),
                    title: Text('Outbox (${_outbox.length})'),
                    trailing: FilledButton(onPressed: () async {
                      try {
                        final n = await AmanaDb.instance.runCloudSync(widget.user);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Synced $n')));
                        await _load();
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                      }
                    }, child: Text(tr.t('Sync Yanzu', 'Sync Now'))),
                  )),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(onPressed: () async {
                      final f = await AmanaDb.instance.saveLocalBackupFile();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${tr.t("An ajiye", "Saved")}: ${f.path.split('/').last}')));
                      await _load();
                    }, icon: const Icon(Icons.save), label: Text(tr.t('Ajiye Backup', 'Save Backup'))),
                    OutlinedButton.icon(onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: await AmanaDb.instance.exportBackupJson()));
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr.t('An kwafi JSON!', 'JSON Copied!'))));
                    }, icon: const Icon(Icons.copy), label: Text(tr.t('Kwafi JSON', 'Copy JSON'))),
                    OutlinedButton.icon(onPressed: () async {
                      final c = TextEditingController();
                      await showDialog(context: context, builder: (ctx) => AlertDialog(
                        title: Text(tr.t('Mayar da Backup (JSON)', 'Restore Backup (JSON)')),
                        content: TextField(controller: c, maxLines: 5, decoration: const InputDecoration(border: OutlineInputBorder())),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                          FilledButton(onPressed: () async {
                            try {
                              await AmanaDb.instance.restoreBackupJson(c.text.trim());
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              widget.onLogout();
                            } catch (e) {
                              if (!ctx.mounted) return;
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
                            }
                          }, child: Text(tr.t('Mayar', 'Restore'))),
                        ],
                      ));
                    }, icon: const Icon(Icons.restore), label: Text(tr.t('Mayar JSON', 'Restore JSON'))),
                  ]),
                  ..._backups.map((f) => ListTile(
                        leading: const Icon(Icons.description),
                        title: Text(f.path.split('/').last),
                        trailing: TextButton(onPressed: () async {
                          await AmanaDb.instance.restoreBackupJson(await f.readAsString());
                          if (!mounted) return;
                          widget.onLogout();
                        }, child: const Text('Restore')),
                      )),
                ]),
          widget.user.role == StaffRole.cashier
              ? Center(child: Text(tr.noAccess))
              : ListView.builder(
                  itemCount: _logs.length,
                  itemBuilder: (_, i) {
                    final l = _logs[i];
                    return ListTile(dense: true, leading: const Icon(Icons.history), title: Text('${l.action} • ${l.actorName}'), subtitle: Text(l.details));
                  },
                ),
        ]),
      ),
    );
  }
}
