import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'amana_db.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AmanaBusinessApp());
}

class AmanaBusinessApp extends StatelessWidget {
  const AmanaBusinessApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AMANA Business Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0D6E4F),
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0D6E4F), foregroundColor: Colors.white),
      ),
      home: const _RootGate(),
    );
  }
}

class _RootGate extends StatefulWidget {
  const _RootGate();
  @override
  State<_RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<_RootGate> {
  StaffUser? _user;
  @override
  Widget build(BuildContext context) {
    if (_user == null) return PinLockScreen(onAuthenticated: (u) => setState(() => _user = u));
    return MainShell(user: _user!, onLogout: () => setState(() => _user = null));
  }
}

class PinLockScreen extends StatefulWidget {
  final ValueChanged<StaffUser> onAuthenticated;
  const PinLockScreen({super.key, required this.onAuthenticated});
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
      setState(() => _error = 'Shigar da PIN aƙalla lambobi 4');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await AmanaDb.instance.authenticatePin(pin);
      if (!mounted) return;
      if (user == null) {
        setState(() {
          _error = 'PIN ba daidai ba ne ko an kashe asusun.';
          _loading = false;
        });
      } else {
        widget.onAuthenticated(user);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Kuskure: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircleAvatar(radius: 34, backgroundColor: Color(0xFF0D6E4F), child: Icon(Icons.storefront, size: 36, color: Colors.white)),
                    const SizedBox(height: 16),
                    const Text('AMANA BUSINESS MANAGER', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    const Text('Tsarin Kasuwanci Ba Tare da Intanet Ba', style: TextStyle(color: Colors.black54, fontSize: 13)),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _pinCtrl,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 8,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.bold),
                      decoration: const InputDecoration(labelText: 'Shigar da PIN', border: OutlineInputBorder(), counterText: ''),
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
                        label: Text(_loading ? 'Ana dubawa...' : 'Shiga da PIN'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(8)),
                      child: const Text('PIN na farko na Admin: 1234\n(Ka sauya PIN ɗin a Gudanarwa bayan ka shiga)',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Color(0xFF1B5E20))),
                    ),
                  ],
                ),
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
  final VoidCallback onLogout;
  const MainShell({super.key, required this.user, required this.onLogout});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  int _tick = 0;
  void _refresh() => setState(() => _tick++);

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardTab(key: ValueKey('d_$_tick'), user: widget.user, onNavigate: (i) => setState(() => _tab = i)),
      PosTab(key: ValueKey('p_$_tick'), user: widget.user, onSaleCompleted: _refresh),
      InventoryPoTab(key: ValueKey('i_$_tick'), user: widget.user, onChanged: _refresh),
      DebtExpensesTab(key: ValueKey('b_$_tick'), user: widget.user, onChanged: _refresh),
      AdminSettingsTab(key: ValueKey('a_$_tick'), user: widget.user, onChanged: _refresh, onLogout: widget.onLogout),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('AMANA BUSINESS MANAGER', style: TextStyle(fontSize: 16)),
          Text('${widget.user.name} • ${widget.user.role.label}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ]),
        actions: [IconButton(icon: const Icon(Icons.logout), onPressed: widget.onLogout)],
      ),
      body: pages[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Falo'),
          NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'Sayarwa'),
          NavigationDestination(icon: Icon(Icons.inventory_2), label: 'Kaya & PO'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'Bashi'),
          NavigationDestination(icon: Icon(Icons.admin_panel_settings), label: 'Gudanarwa'),
        ],
      ),
    );
  }
}

class DashboardTab extends StatefulWidget {
  final StaffUser user;
  final ValueChanged<int> onNavigate;
  const DashboardTab({super.key, required this.user, required this.onNavigate});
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
    final s = _s;
    if (s == null) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(14), children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          _card('Cinikin Yau', fmtMoney(s.todaySales), Icons.trending_up, const Color(0xFF0D6E4F)),
          if (widget.user.role != StaffRole.cashier)
            _card('Ribar Yau (WAC)', fmtMoney(s.todayProfit), Icons.monetization_on, Colors.blue.shade700),
          _card('Kashe Kuɗin Yau', fmtMoney(s.todayExpenses), Icons.receipt_long, Colors.orange.shade800),
          _card('Bashin Kwastomomi', fmtMoney(s.totalReceivables), Icons.people_alt, Colors.red.shade700),
          _card('Bashin Suppliers', fmtMoney(s.totalPayables), Icons.local_shipping, Colors.purple.shade700),
          _card('Ƙananan Kaya', '${s.lowStockCount} iri', Icons.warning_amber, Colors.amber.shade800),
        ]),
        const SizedBox(height: 16),
        const Text('Ayyuka Masu Sauri', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.3,
          children: [
            FilledButton.tonalIcon(onPressed: () => widget.onNavigate(1), icon: const Icon(Icons.point_of_sale), label: const Text('Fara Sayarwa')),
            FilledButton.tonalIcon(onPressed: () => widget.onNavigate(2), icon: const Icon(Icons.add_box), label: const Text('Kaya & PO')),
            FilledButton.tonalIcon(onPressed: () => widget.onNavigate(3), icon: const Icon(Icons.payments), label: const Text('Bashi & Kuɗi')),
            FilledButton.tonalIcon(onPressed: () => widget.onNavigate(4), icon: const Icon(Icons.cloud_sync), label: Text('Sync (${s.pendingSyncCount})')),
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

class PosTab extends StatefulWidget {
  final StaffUser user;
  final VoidCallback onSaleCompleted;
  const PosTab({super.key, required this.user, required this.onSaleCompleted});
  @override
  State<PosTab> createState() => _PosTabState();
}

class _PosTabState extends State<PosTab> {
  List<Product> _products = [];
  final List<CartLine> _cart = [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final list = await AmanaDb.instance.getProducts(query: _query);
    if (mounted) setState(() => _products = list);
  }

  void _addToCart(Product prod) {
    if (prod.stockQty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${prod.name} ya ƙare!')));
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

  double get _sub => _cart.fold(0, (s, l) => s + l.lineTotal);
  double get _cnt => _cart.fold(0, (s, l) => s + l.qty);

  Future<void> _checkoutModal() async {
    final customers = await AmanaDb.instance.getCustomers();
    if (!mounted) return;
    final discCtrl = TextEditingController(text: '0');
    final paidCtrl = TextEditingController(text: _sub.toStringAsFixed(0));
    String method = 'Cash';
    Customer? cust;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final disc = parseNum(discCtrl.text);
          final total = (_sub - disc) < 0 ? 0.0 : (_sub - disc);
          final paid = parseNum(paidCtrl.text);
          final debt = (total - paid) > 0 ? (total - paid) : 0.0;
          return Padding(
            padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('Kammala Ciniki', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ..._cart.map((l) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.product.name),
                      subtitle: Text('${l.qty} x ${fmtMoney(l.unitPrice)}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () {
                          setState(() => l.qty > 1 ? l.qty -= 1 : _cart.remove(l));
                          setS(() => paidCtrl.text = (_sub - parseNum(discCtrl.text)).clamp(0, double.infinity).toStringAsFixed(0));
                        }),
                        IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () {
                          if (l.qty + 1 <= l.product.stockQty) {
                            setState(() => l.qty += 1);
                            setS(() => paidCtrl.text = (_sub - parseNum(discCtrl.text)).clamp(0, double.infinity).toStringAsFixed(0));
                          }
                        }),
                      ]),
                    )),
                const Divider(),
                Row(children: [
                  Expanded(child: TextField(controller: discCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Ragi', border: OutlineInputBorder()), onChanged: (_) => setS(() {}))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'An Biya', border: OutlineInputBorder()), onChanged: (_) => setS(() {}))),
                ]),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Cash', 'Transfer', 'POS Card', 'Bashi'].map((m) => ChoiceChip(
                    label: Text(m),
                    selected: method == m,
                    onSelected: (_) => setS(() {
                      method = m;
                      paidCtrl.text = m == 'Bashi' ? '0' : total.toStringAsFixed(0);
                    }),
                  )).toList(),
                ),
                const SizedBox(height: 10),
                DropdownButton<Customer?>(
                  isExpanded: true,
                  value: cust,
                  items: [
                    const DropdownMenuItem<Customer?>(value: null, child: Text('Walk-in Customer')),
                    ...customers.map((c) => DropdownMenuItem<Customer?>(value: c, child: Text('${c.name} (${c.phone})'))),
                  ],
                  onChanged: (v) => setS(() => cust = v),
                ),
                const SizedBox(height: 10),
                Text('Jimilla: ${fmtMoney(total)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                if (debt > 0) Text('Bashi: ${fmtMoney(debt)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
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
                      await _loadProducts();
                      widget.onSaleCompleted();
                      if (!mounted) return;
                      await showReceiptOptionsDialog(context, res.sale, res.items);
                    } catch (e) {
                      if (!ctx.mounted) return;
                      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
                    }
                  },
                  icon: const Icon(Icons.check_circle),
                  label: const Text('Tabbatar & Fitar da Rasit'),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          decoration: const InputDecoration(hintText: 'Nemo kaya ta suna ko SKU...', prefixIcon: Icon(Icons.search), border: OutlineInputBorder()),
          onChanged: (v) { _query = v; _loadProducts(); },
        ),
      ),
      Expanded(
        child: _products.isEmpty
            ? const Center(child: Text('Babu kaya tukuna. Je "Kaya & PO" ka ƙara kaya.'))
            : ListView.builder(
                itemCount: _products.length,
                itemBuilder: (_, i) {
                  final p = _products[i];
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('SKU: ${p.sku} • Sito: ${p.stockQty} ${p.unit}'),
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
            Expanded(child: Text('Kwando: ${_cnt.toStringAsFixed(0)} • ${fmtMoney(_sub)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF0D6E4F)),
              onPressed: _checkoutModal,
              child: const Text('Biya / Rasit'),
            ),
          ]),
        ),
    ]);
  }
}

Future<void> showReceiptOptionsDialog(BuildContext context, SaleRecord sale, List<SaleItemRecord> items) async {
  final shop = await AmanaDb.instance.getShopSettings();
  if (!context.mounted) return;
  ReceiptPaper paper = ReceiptPaper.thermal80;
  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: Text('Rasit: ${sale.receiptNo}'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Kwastoma: ${sale.customerName}'),
          Text('Jimilla: ${fmtMoney(sale.total)} | An biya: ${fmtMoney(sale.amountPaid)}'),
          const SizedBox(height: 10),
          Wrap(spacing: 6, children: [
            ChoiceChip(label: const Text('80mm'), selected: paper == ReceiptPaper.thermal80, onSelected: (_) => setD(() => paper = ReceiptPaper.thermal80)),
            ChoiceChip(label: const Text('58mm'), selected: paper == ReceiptPaper.thermal58, onSelected: (_) => setD(() => paper = ReceiptPaper.thermal58)),
            ChoiceChip(label: const Text('A4'), selected: paper == ReceiptPaper.a4, onSelected: (_) => setD(() => paper = ReceiptPaper.a4)),
          ]),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Rufe')),
          OutlinedButton.icon(onPressed: () => ReceiptService.shareReceipt(paper: paper, shop: shop, sale: sale, items: items), icon: const Icon(Icons.share), label: const Text('Aika PDF')),
          FilledButton.icon(onPressed: () => ReceiptService.printReceipt(paper: paper, shop: shop, sale: sale, items: items), icon: const Icon(Icons.print), label: const Text('Buga')),
        ],
      ),
    ),
  );
}

class InventoryPoTab extends StatefulWidget {
  final StaffUser user;
  final VoidCallback onChanged;
  const InventoryPoTab({super.key, required this.user, required this.onChanged});
  @override
  State<InventoryPoTab> createState() => _InventoryPoTabState();
}

class _InventoryPoTabState extends State<InventoryPoTab> {
  int _sub = 0;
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

  Future<void> _prodDialog({Product? existing}) async {
    final sku = TextEditingController(text: existing?.sku ?? 'SKU-${DateTime.now().millisecondsSinceEpoch % 10000}');
    final name = TextEditingController(text: existing?.name ?? '');
    final unit = TextEditingController(text: existing?.unit ?? 'pcs');
    final qty = TextEditingController(text: existing?.stockQty.toString() ?? '0');
    final cost = TextEditingController(text: existing?.wacCost.toString() ?? '0');
    final sell = TextEditingController(text: existing?.sellPrice.toString() ?? '0');
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Sabon Kaya' : 'Gyara Kaya'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: sku, decoration: const InputDecoration(labelText: 'SKU')),
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Suna')),
            TextField(controller: unit, decoration: const InputDecoration(labelText: 'Ma\'auni (pcs/kg)')),
            if (existing == null) ...[
              TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Adadi')),
              TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Farashin Saye')),
            ],
            TextField(controller: sell, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Farashin Sayarwa')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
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
          }, child: const Text('Ajiye')),
        ],
      ),
    );
  }

  Future<void> _receiveDialog(Product p) async {
    final qty = TextEditingController();
    final cost = TextEditingController(text: p.wacCost.toStringAsFixed(0));
    final sell = TextEditingController(text: p.sellPrice.toStringAsFixed(0));
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Karɓar Kaya: ${p.name}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Sito: ${p.stockQty} | WAC: ${fmtMoney(p.wacCost)}'),
          TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Adadin da aka karɓa')),
          TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Sabon Purchase Price')),
          TextField(controller: sell, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Farashin Sayarwa')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
          FilledButton(onPressed: () async {
            try {
              await AmanaDb.instance.receiveStock(productId: p.id!, addedQty: parseNum(qty.text), purchasePrice: parseNum(cost.text), newSellPrice: parseNum(sell.text), actor: widget.user);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              await _load();
              widget.onChanged();
            } catch (e) {
              if (!ctx.mounted) return;
              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
            }
          }, child: const Text('Sabunta WAC')),
        ],
      ),
    );
  }

  Future<void> _addSupplierDialog() async {
    final name = TextEditingController(), phone = TextEditingController(), addr = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sabon Supplier'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Suna')),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Waya')),
          TextField(controller: addr, decoration: const InputDecoration(labelText: 'Adireshi')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
          FilledButton(onPressed: () async {
            if (name.text.trim().isEmpty) return;
            await AmanaDb.instance.saveSupplier(Supplier(name: name.text.trim(), phone: phone.text.trim(), address: addr.text.trim(), createdAt: DateTime.now().toIso8601String()), widget.user);
            if (!ctx.mounted) return;
            Navigator.pop(ctx);
            await _load();
            widget.onChanged();
          }, child: const Text('Ajiye')),
        ],
      ),
    );
  }

  Future<void> _createPoDialog() async {
    if (_suppliers.isEmpty || _products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fara ƙara Supplier da Kaya tukuna.')));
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
          title: const Text('Sabon Purchase Order'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButton<Supplier>(isExpanded: true, value: sup, items: _suppliers.map((s) => DropdownMenuItem(value: s, child: Text(s.name))).toList(), onChanged: (v) { if (v != null) setD(() => sup = v); }),
              DropdownButton<Product>(isExpanded: true, value: prod, items: _products.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(), onChanged: (v) { if (v != null) setD(() { prod = v; cost.text = v.wacCost.toStringAsFixed(0); }); }),
              Row(children: [
                Expanded(child: TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Adadi'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Farashi'))),
                IconButton(icon: const Icon(Icons.add_circle, color: Color(0xFF0D6E4F)), onPressed: () {
                  final q = parseNum(qty.text);
                  if (q > 0) setD(() => items.add(CartLine(product: prod, qty: q, unitPrice: prod.sellPrice, unitCost: parseNum(cost.text))));
                }),
              ]),
              ...items.map((l) => Text('${l.product.name}: ${l.qty} x ${fmtMoney(l.unitCost)}')),
              TextField(controller: paid, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Kuɗin da aka Biya')),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Karɓi kaya nan take'), value: recvNow, onChanged: (v) => setD(() => recvNow = v)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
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
            }, child: const Text('Ajiye PO')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(10),
        child: SegmentedButton<int>(
          segments: const [ButtonSegment(value: 0, label: Text('Kaya')), ButtonSegment(value: 1, label: Text('PO')), ButtonSegment(value: 2, label: Text('Suppliers'))],
          selected: {_sub},
          onSelectionChanged: (s) => setState(() => _sub = s.first),
        ),
      ),
      Expanded(
        child: _sub == 0
            ? Scaffold(
                floatingActionButton: _canEdit ? FloatingActionButton.extended(onPressed: () => _prodDialog(), icon: const Icon(Icons.add), label: const Text('Sabon Kaya')) : null,
                body: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: _products.length,
                  itemBuilder: (_, i) {
                    final p = _products[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: ListTile(
                        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Sito: ${p.stockQty} ${p.unit} • WAC: ${fmtMoney(p.wacCost)} • Sayarwa: ${fmtMoney(p.sellPrice)}'),
                        trailing: _canEdit
                            ? PopupMenuButton<String>(
                                onSelected: (v) => v == 'r' ? _receiveDialog(p) : _prodDialog(existing: p),
                                itemBuilder: (_) => const [PopupMenuItem(value: 'r', child: Text('Karɓi Kaya (WAC)')), PopupMenuItem(value: 'e', child: Text('Gyara'))],
                              )
                            : null,
                      ),
                    );
                  },
                ),
              )
            : _sub == 1
                ? Scaffold(
                    floatingActionButton: _canEdit ? FloatingActionButton.extended(onPressed: _createPoDialog, icon: const Icon(Icons.add_shopping_cart), label: const Text('Sabon PO')) : null,
                    body: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      itemCount: _pos.length,
                      itemBuilder: (_, i) {
                        final po = _pos[i];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          child: ListTile(
                            title: Text('${po.poNumber} • ${po.supplierName}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('Jimilla: ${fmtMoney(po.totalAmount)} • ${po.status.toUpperCase()}'),
                            trailing: po.status == 'pending' && _canEdit
                                ? FilledButton(onPressed: () async { await AmanaDb.instance.receivePurchaseOrder(po.id!, widget.user); await _load(); widget.onChanged(); }, child: const Text('Karɓi'))
                                : const Icon(Icons.check_circle, color: Colors.green),
                          ),
                        );
                      },
                    ),
                  )
                : Scaffold(
                    floatingActionButton: _canEdit ? FloatingActionButton.extended(onPressed: _addSupplierDialog, icon: const Icon(Icons.person_add), label: const Text('Supplier')) : null,
                    body: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      itemCount: _suppliers.length,
                      itemBuilder: (_, i) {
                        final s = _suppliers[i];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          child: ListTile(
                            title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${s.phone} • Bashi: ${fmtMoney(s.balanceOwed)}'),
                            trailing: s.balanceOwed > 0 && _canEdit
                                ? FilledButton.tonal(
                                    onPressed: () async {
                                      final c = TextEditingController(text: s.balanceOwed.toStringAsFixed(0));
                                      await showDialog(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: Text('Biya ${s.name}'),
                                          content: TextField(controller: c, keyboardType: TextInputType.number),
                                          actions: [
                                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
                                            FilledButton(onPressed: () async {
                                              await AmanaDb.instance.paySupplier(supplierId: s.id!, amount: parseNum(c.text), actor: widget.user);
                                              if (!ctx.mounted) return;
                                              Navigator.pop(ctx);
                                              await _load();
                                              widget.onChanged();
                                            }, child: const Text('Biya')),
                                          ],
                                        ),
                                      );
                                    },
                                    child: const Text('Biya'),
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

class DebtExpensesTab extends StatefulWidget {
  final StaffUser user;
  final VoidCallback onChanged;
  const DebtExpensesTab({super.key, required this.user, required this.onChanged});
  @override
  State<DebtExpensesTab> createState() => _DebtExpensesTabState();
}

class _DebtExpensesTabState extends State<DebtExpensesTab> {
  int _sub = 0;
  List<Customer> _customers = [];
  List<DebtPaymentRecord> _payments = [];
  List<ExpenseRecord> _expenses = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await AmanaDb.instance.getCustomers();
    final p = await AmanaDb.instance.getDebtPayments();
    final e = await AmanaDb.instance.getExpenses();
    if (mounted) setState(() { _customers = c; _payments = p; _expenses = e; });
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(10),
        child: SegmentedButton<int>(
          segments: const [ButtonSegment(value: 0, label: Text('Kwastomomi & Bashi')), ButtonSegment(value: 1, label: Text('Kashe Kuɗi'))],
          selected: {_sub},
          onSelectionChanged: (s) => setState(() => _sub = s.first),
        ),
      ),
      Expanded(
        child: _sub == 0
            ? Scaffold(
                floatingActionButton: FloatingActionButton.extended(
                  onPressed: () async {
                    final n = TextEditingController(), p = TextEditingController(), a = TextEditingController();
                    await showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Ƙara Kwastoma'),
                        content: Column(mainAxisSize: MainAxisSize.min, children: [
                          TextField(controller: n, decoration: const InputDecoration(labelText: 'Suna')),
                          TextField(controller: p, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Waya')),
                          TextField(controller: a, decoration: const InputDecoration(labelText: 'Adireshi')),
                        ]),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
                          FilledButton(onPressed: () async {
                            if (n.text.trim().isEmpty) return;
                            await AmanaDb.instance.saveCustomer(Customer(name: n.text.trim(), phone: p.text.trim(), address: a.text.trim(), createdAt: DateTime.now().toIso8601String()), widget.user);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            await _load();
                          }, child: const Text('Ajiye')),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.person_add),
                  label: const Text('Kwastoma'),
                ),
                body: ListView(padding: const EdgeInsets.only(bottom: 80), children: [
                  ..._customers.map((c) => Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        child: ListTile(
                          title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${c.phone} • Bashi: ${fmtMoney(c.balanceDue)}'),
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
                                          title: Text('Biyan Bashi: ${c.name}'),
                                          content: Column(mainAxisSize: MainAxisSize.min, children: [
                                            TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Adadi')),
                                            Wrap(spacing: 6, children: ['Cash', 'Transfer', 'POS'].map((x) => ChoiceChip(label: Text(x), selected: m == x, onSelected: (_) => setD(() => m = x))).toList()),
                                            TextField(controller: note, decoration: const InputDecoration(labelText: 'Bayani')),
                                          ]),
                                          actions: [
                                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
                                            FilledButton(onPressed: () async {
                                              await AmanaDb.instance.recordDebtPayment(customerId: c.id!, amount: parseNum(amt.text), method: m, note: note.text, actor: widget.user);
                                              if (!ctx.mounted) return;
                                              Navigator.pop(ctx);
                                              await _load();
                                              widget.onChanged();
                                            }, child: const Text('Karɓi')),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Karɓi Bashi'),
                                )
                              : const Text('Babu Bashi', style: TextStyle(color: Colors.green)),
                        ),
                      )),
                  if (_payments.isNotEmpty) ...[
                    const Padding(padding: EdgeInsets.all(14), child: Text('Tarihin Biyan Bashi', style: TextStyle(fontWeight: FontWeight.bold))),
                    ..._payments.take(15).map((p) => ListTile(dense: true, leading: const Icon(Icons.check_circle, color: Colors.green), title: Text('${p.customerName} • ${fmtMoney(p.amount)}'), subtitle: Text('${p.method} • ${p.staffName}'))),
                  ],
                ]),
              )
            : Scaffold(
                floatingActionButton: FloatingActionButton.extended(
                  onPressed: () async {
                    String cat = 'Sufuri';
                    final desc = TextEditingController(), amt = TextEditingController();
                    await showDialog(
                      context: context,
                      builder: (ctx) => StatefulBuilder(
                        builder: (ctx, setD) => AlertDialog(
                          title: const Text('Kashe Kuɗi'),
                          content: Column(mainAxisSize: MainAxisSize.min, children: [
                            DropdownButton<String>(isExpanded: true, value: cat, items: ['Haya', 'Sufuri', 'Wuta/Fetur', 'Albashi', 'Sauransu'].map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) { if (v != null) setD(() => cat = v); }),
                            TextField(controller: desc, decoration: const InputDecoration(labelText: 'Bayani')),
                            TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Adadi')),
                          ]),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
                            FilledButton(onPressed: () async {
                              await AmanaDb.instance.addExpense(category: cat, description: desc.text, amount: parseNum(amt.text), actor: widget.user);
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              await _load();
                              widget.onChanged();
                            }, child: const Text('Ajiye')),
                          ],
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Kashe Kuɗi'),
                ),
                body: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: _expenses.length,
                  itemBuilder: (_, i) {
                    final e = _expenses[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: ListTile(title: Text('${e.category} • ${fmtMoney(e.amount)}', style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('${e.description} (${e.staffName})')),
                    );
                  },
                ),
              ),
      ),
    ]);
  }
}

class AdminSettingsTab extends StatefulWidget {
  final StaffUser user;
  final VoidCallback onChanged;
  final VoidCallback onLogout;
  const AdminSettingsTab({super.key, required this.user, required this.onChanged, required this.onLogout});
  @override
  State<AdminSettingsTab> createState() => _AdminSettingsTabState();
}

class _AdminSettingsTabState extends State<AdminSettingsTab> {
  List<SaleRecord> _sales = [];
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
    final sales = await AmanaDb.instance.getSales();
    final staff = await AmanaDb.instance.getStaff();
    final logs = await AmanaDb.instance.getAuditLogs();
    final outbox = await AmanaDb.instance.getOutbox(onlyPending: true);
    final backups = await AmanaDb.instance.listLocalBackups();
    final shop = await AmanaDb.instance.getShopSettings();
    if (mounted) setState(() { _sales = sales; _staff = staff; _logs = logs; _outbox = outbox; _backups = backups; _shop = shop; });
  }

  Future<void> _refundDialog(SaleRecord s) async {
    final pin = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Refund ${s.receiptNo}'),
        content: TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Shigar da Admin PIN')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                final admin = await AmanaDb.instance.verifyAdminPin(pin.text);
                if (admin == null) throw Exception('PIN ɗin ba na Admin ba ne!');
                await AmanaDb.instance.refundSale(saleId: s.id!, adminApprover: admin);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                await _load();
                widget.onChanged();
              } catch (e) {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
              }
            },
            child: const Text('Tabbatar Refund'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Column(children: [
        const TabBar(isScrollable: true, tabs: [Tab(text: 'Ciniki & Refund'), Tab(text: 'Ma\'aikata'), Tab(text: 'Backup & Sync'), Tab(text: 'Tarihin Ayyuka')]),
        Expanded(
          child: TabBarView(children: [
            ListView.builder(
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
                        await showReceiptOptionsDialog(context, s, items);
                      }),
                      if (!ref) IconButton(icon: const Icon(Icons.undo, color: Colors.red), onPressed: () => _refundDialog(s)),
                    ]),
                  ),
                );
              },
            ),
            !_isAdmin
                ? const Center(child: Text('Admin kaɗai zai iya sarrafa ma\'aikata.'))
                : Scaffold(
                    floatingActionButton: FloatingActionButton.extended(
                      onPressed: () async {
                        final n = TextEditingController(), p = TextEditingController();
                        StaffRole r = StaffRole.cashier;
                        await showDialog(
                          context: context,
                          builder: (ctx) => StatefulBuilder(
                            builder: (ctx, setD) => AlertDialog(
                              title: const Text('Ƙara Ma\'aikaci'),
                              content: Column(mainAxisSize: MainAxisSize.min, children: [
                                TextField(controller: n, decoration: const InputDecoration(labelText: 'Suna')),
                                TextField(controller: p, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'PIN')),
                                DropdownButton<StaffRole>(isExpanded: true, value: r, items: StaffRole.values.map((x) => DropdownMenuItem(value: x, child: Text(x.label))).toList(), onChanged: (v) { if (v != null) setD(() => r = v); }),
                              ]),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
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
                                }, child: const Text('Ajiye')),
                              ],
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.person_add),
                      label: const Text('Ma\'aikaci'),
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
                            subtitle: Text('${st.role.label} • ${st.active ? "Yana aiki" : "An kashe"}'),
                            trailing: PopupMenuButton<String>(
                              onSelected: (v) async {
                                if (v == 'pin') {
                                  final c = TextEditingController();
                                  await showDialog(context: context, builder: (ctx) => AlertDialog(
                                    title: Text('Sauya PIN: ${st.name}'),
                                    content: TextField(controller: c, obscureText: true, keyboardType: TextInputType.number),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
                                      FilledButton(onPressed: () async {
                                        if (c.text.trim().length >= 4) {
                                          await AmanaDb.instance.updateStaffPin(staffId: st.id!, newPin: c.text, actor: widget.user);
                                          if (!ctx.mounted) return;
                                          Navigator.pop(ctx);
                                        }
                                      }, child: const Text('Ajiye')),
                                    ],
                                  ));
                                } else {
                                  await AmanaDb.instance.toggleStaffActive(st.id!, !st.active, widget.user);
                                  await _load();
                                }
                              },
                              itemBuilder: (_) => [const PopupMenuItem(value: 'pin', child: Text('Sauya PIN')), if (st.id != widget.user.id) PopupMenuItem(value: 't', child: Text(st.active ? 'Kashe' : 'Kunna'))],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
            !_isAdmin
                ? const Center(child: Text('Admin kaɗai zai iya Backup & Sync.'))
                : ListView(padding: const EdgeInsets.all(12), children: [
                    Card(child: ListTile(
                      leading: const Icon(Icons.store),
                      title: Text(_shop['shop_name'] ?? 'AMANA'),
                      subtitle: Text('Sync URL: ${(_shop['sync_url'] ?? '').isEmpty ? "Babu" : _shop['sync_url']}'),
                      trailing: FilledButton.tonal(onPressed: () async {
                        final sn = TextEditingController(text: _shop['shop_name']), sp = TextEditingController(text: _shop['shop_phone']),
                            sa = TextEditingController(text: _shop['shop_address']), su = TextEditingController(text: _shop['sync_url']);
                        await showDialog(context: context, builder: (ctx) => AlertDialog(
                          title: const Text('Bayanan Shago & Sync'),
                          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
                            TextField(controller: sn, decoration: const InputDecoration(labelText: 'Sunan Shago')),
                            TextField(controller: sp, decoration: const InputDecoration(labelText: 'Waya')),
                            TextField(controller: sa, decoration: const InputDecoration(labelText: 'Adireshi')),
                            TextField(controller: su, decoration: const InputDecoration(labelText: 'Cloud Sync URL')),
                          ])),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
                            FilledButton(onPressed: () async {
                              await AmanaDb.instance.saveShopSettings({'shop_name': sn.text, 'shop_phone': sp.text, 'shop_address': sa.text, 'sync_url': su.text}, widget.user);
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              await _load();
                            }, child: const Text('Ajiye')),
                          ],
                        ));
                      }, child: const Text('Gyara')),
                    )),
                    Card(child: ListTile(
                      leading: const Icon(Icons.cloud_upload),
                      title: Text('Outbox (${_outbox.length} na jira)'),
                      trailing: FilledButton(onPressed: () async {
                        try {
                          final n = await AmanaDb.instance.runCloudSync(widget.user);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('An tura $n zuwa Cloud!')));
                          await _load();
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                        }
                      }, child: const Text('Sync Yanzu')),
                    )),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      FilledButton.icon(onPressed: () async {
                        final f = await AmanaDb.instance.saveLocalBackupFile();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('An ajiye: ${f.path.split('/').last}')));
                        await _load();
                      }, icon: const Icon(Icons.save), label: const Text('Ajiye Backup')),
                      OutlinedButton.icon(onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: await AmanaDb.instance.exportBackupJson()));
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('An kwafi JSON zuwa Clipboard!')));
                      }, icon: const Icon(Icons.copy), label: const Text('Kwafi JSON')),
                      OutlinedButton.icon(onPressed: () async {
                        final c = TextEditingController();
                        await showDialog(context: context, builder: (ctx) => AlertDialog(
                          title: const Text('Mayar da Backup (JSON)'),
                          content: TextField(controller: c, maxLines: 5, decoration: const InputDecoration(border: OutlineInputBorder())),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Soke')),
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
                            }, child: const Text('Mayar')),
                          ],
                        ));
                      }, icon: const Icon(Icons.restore), label: const Text('Restore JSON')),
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
                ? const Center(child: Text('Manager/Admin ne kaɗai za su duba Tarihin Ayyuka.'))
                : ListView.builder(
                    itemCount: _logs.length,
                    itemBuilder: (_, i) {
                      final l = _logs[i];
                      return ListTile(dense: true, leading: const Icon(Icons.history), title: Text('${l.action} • ${l.actorName}'), subtitle: Text(l.details));
                    },
                  ),
          ]),
        ),
      ]),
    );
  }
}
