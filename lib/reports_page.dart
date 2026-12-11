import 'package:flutter/material.dart';
import 'amana_db.dart';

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
  String get reports => t('Rahotanni', 'Reports');
  String get cancel => t('Soke', 'Cancel');
  String get save => t('Ajiye', 'Save');
  String get close => t('Rufe', 'Close');
  String get edit => t('Gyara', 'Edit');
  String get deleteWord => t('Goge', 'Delete');
  String get noAccess => t('Ba ka da izinin wannan sashe.', 'Access restricted.');
}

Future<void> showPdfDialog(
  BuildContext context,
  AppStrings tr, {
  required bool isSale,
  SaleRecord? sale,
  List<SaleItemRecord>? saleItems,
  PurchaseOrderRecord? po,
  List<PurchaseOrderItemRecord>? poItems,
}) async {
  final shop = await AmanaDb.instance.getShopSettings();
  if (!context.mounted) return;
  ReceiptPaper paper = ReceiptPaper.a4;
  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: Text(isSale ? 'Sales Invoice: ${sale!.receiptNo}' : 'Purchase Invoice: ${po!.poNumber}'),
        content: Wrap(spacing: 6, children: [
          ChoiceChip(label: const Text('A4 Invoice'), selected: paper == ReceiptPaper.a4, onSelected: (_) => setD(() => paper = ReceiptPaper.a4)),
          ChoiceChip(label: const Text('80mm'), selected: paper == ReceiptPaper.thermal80, onSelected: (_) => setD(() => paper = ReceiptPaper.thermal80)),
          if (isSale) ChoiceChip(label: const Text('58mm'), selected: paper == ReceiptPaper.thermal58, onSelected: (_) => setD(() => paper = ReceiptPaper.thermal58)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.close)),
          OutlinedButton.icon(
            icon: const Icon(Icons.share),
            label: const Text('PDF'),
            onPressed: () => isSale
                ? ReceiptService.shareReceipt(paper: paper, shop: shop, sale: sale!, items: saleItems!)
                : ReceiptService.sharePurchaseInvoice(paper: paper, shop: shop, po: po!, items: poItems!),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.print),
            label: Text(tr.t('Buga', 'Print')),
            onPressed: () => isSale
                ? ReceiptService.printReceipt(paper: paper, shop: shop, sale: sale!, items: saleItems!)
                : ReceiptService.printPurchaseInvoice(paper: paper, shop: shop, po: po!, items: poItems!),
          ),
        ],
      ),
    ),
  );
}

class ReportsPage extends StatefulWidget {
  final StaffUser user;
  final AppStrings tr;
  final VoidCallback onChanged;
  const ReportsPage({super.key, required this.user, required this.tr, required this.onChanged});
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  List<SaleRecord> _sales = [];
  List<PurchaseOrderRecord> _pos = [];
  String _salesQuery = '';
  String _poQuery = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await AmanaDb.instance.getSales(query: _salesQuery);
    final p = await AmanaDb.instance.getPurchaseOrders(query: _poQuery);
    if (mounted) setState(() { _sales = s; _pos = p; });
  }

  Future<StaffUser?> _requireAdmin() async {
    if (widget.user.role == StaffRole.admin) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(widget.tr.t('Tabbatar da Gogewa', 'Confirm Delete')),
          content: Text(widget.tr.t('Kana da tabbacin goge wannan Invoice ɗin?', 'Are you sure you want to delete this invoice?')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(widget.tr.cancel)),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: Text(widget.tr.deleteWord)),
          ],
        ),
      );
      return ok == true ? widget.user : null;
    }
    final pinCtrl = TextEditingController();
    return showDialog<StaffUser>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.tr.t('Izinin Admin', 'Admin Approval')),
        content: TextField(controller: pinCtrl, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Admin PIN')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(widget.tr.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final adm = await AmanaDb.instance.verifyAdminPin(pinCtrl.text);
              if (!ctx.mounted) return;
              if (adm == null) {
                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(widget.tr.t('PIN ɗin ba na Admin ba ne!', 'Invalid Admin PIN!'))));
              } else {
                Navigator.pop(ctx, adm);
              }
            },
            child: Text(widget.tr.deleteWord),
          ),
        ],
      ),
    );
  }

  Future<void> _editSaleDialog(SaleRecord sale) async {
    final tr = widget.tr;
    final dbItems = await AmanaDb.instance.getSaleItems(sale.id!);
    if (!mounted) return;
    final lines = dbItems.map((e) => CartLine(
      product: Product(id: e.productId, sku: '', name: e.productName, unit: 'pcs', stockQty: 999999, wacCost: e.unitCost, sellPrice: e.unitPrice, updatedAt: ''),
      qty: e.qty,
      unitPrice: e.unitPrice,
      unitCost: e.unitCost,
    )).toList();

    final clientCtrl = TextEditingController(text: sale.customerName);
    final invCtrl = TextEditingController(text: sale.receiptNo);
    final discCtrl = TextEditingController(text: sale.discount.toStringAsFixed(0));
    final paidCtrl = TextEditingController(text: sale.amountPaid.toStringAsFixed(0));
    DateTime dt = DateTime.tryParse(sale.createdAt) ?? DateTime.now();
    String method = sale.paymentMethod;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        final sub = lines.fold<double>(0, (s, l) => s + l.lineTotal);
        final total = (sub - parseNum(discCtrl.text)) < 0 ? 0.0 : (sub - parseNum(discCtrl.text));
        final paid = parseNum(paidCtrl.text);
        final rem = (total - paid) > 0 ? (total - paid) : 0.0;
        return AlertDialog(
          title: Text('${tr.edit}: ${sale.receiptNo}'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(controller: clientCtrl, decoration: InputDecoration(labelText: tr.t('Sunan Client', 'Client Name'), isDense: true)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: TextField(controller: invCtrl, decoration: const InputDecoration(labelText: 'Invoice', isDense: true))),
                const SizedBox(width: 8),
                TextButton.icon(icon: const Icon(Icons.calendar_month, size: 16), label: Text(fmtDateTime(dt), style: const TextStyle(fontSize: 11)), onPressed: () async {
                  final picked = await pickDateTime(ctx, dt);
                  if (picked != null) setD(() => dt = picked);
                }),
              ]),
              const Divider(),
              ...lines.asMap().entries.map((e) {
                final i = e.key;
                final l = e.value;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('${i + 1}. ${l.product.name}'),
                  subtitle: Text('${fmtQty(l.qty)} x ${fmtMoney(l.unitPrice)} = ${fmtMoney(l.lineTotal)}'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: () async {
                      final qC = TextEditingController(text: fmtQty(l.qty));
                      final pC = TextEditingController(text: l.unitPrice.toStringAsFixed(0));
                      await showDialog(context: ctx, builder: (dCtx) => AlertDialog(
                        title: Text(l.product.name),
                        content: Column(mainAxisSize: MainAxisSize.min, children: [
                          TextField(controller: qC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Qty')),
                          TextField(controller: pC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price')),
                        ]),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr.cancel)),
                          FilledButton(onPressed: () {
                            if (parseNum(qC.text) > 0) {
                              setD(() { l.qty = parseNum(qC.text); l.unitPrice = parseNum(pC.text); });
                            }
                            Navigator.pop(dCtx);
                          }, child: Text(tr.save)),
                        ],
                      ));
                    }),
                    IconButton(icon: const Icon(Icons.delete, size: 18, color: Colors.red), onPressed: () => setD(() => lines.removeAt(i))),
                  ]),
                );
              }),
              const Divider(),
              Row(children: [
                Expanded(child: TextField(controller: discCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Ragi', 'Discount')), onChanged: (_) => setD(() {}))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('An Biya', 'Paid')), onChanged: (_) => setD(() {}))),
              ]),
              const SizedBox(height: 6),
              Wrap(spacing: 6, children: ['Cash', 'Transfer', 'POS Card', 'Credit'].map((m) => ChoiceChip(label: Text(m), selected: method == m, onSelected: (_) => setD(() => method = m))).toList()),
              const SizedBox(height: 6),
              Text('${tr.t("Jimilla", "Total")}: ${fmtMoney(total)} • ${tr.t("Saura", "Remaining")}: ${fmtMoney(rem)}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ])),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
            FilledButton(onPressed: () async {
              if (clientCtrl.text.trim().isEmpty || lines.isEmpty) return;
              try {
                await AmanaDb.instance.updateSale(
                  saleId: sale.id!,
                  clientName: clientCtrl.text,
                  cart: lines,
                  discount: parseNum(discCtrl.text),
                  amountPaid: parseNum(paidCtrl.text),
                  paymentMethod: method,
                  saleDate: dt,
                  invoiceNo: invCtrl.text,
                  actor: widget.user,
                );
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
        );
      }),
    );
  }

  Future<void> _editPurchaseDialog(PurchaseOrderRecord po) async {
    final tr = widget.tr;
    final dbItems = await AmanaDb.instance.getPurchaseOrderItems(po.id!);
    if (!mounted) return;
    final lines = dbItems.map((e) => CartLine(
      product: Product(id: e.productId, sku: '', name: e.productName, unit: 'pcs', stockQty: 0, wacCost: e.unitCost, sellPrice: e.unitCost, updatedAt: ''),
      qty: e.qty,
      unitPrice: e.unitCost,
      unitCost: e.unitCost,
    )).toList();

    final supCtrl = TextEditingController(text: po.supplierName);
    final invCtrl = TextEditingController(text: po.poNumber);
    final paidCtrl = TextEditingController(text: po.amountPaid.toStringAsFixed(0));
    DateTime dt = DateTime.tryParse(po.createdAt) ?? DateTime.now();
    bool recvNow = po.status == 'received';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        final total = lines.fold<double>(0, (s, l) => s + l.lineCostTotal);
        final paid = parseNum(paidCtrl.text);
        final rem = (total - paid) > 0 ? (total - paid) : 0.0;
        return AlertDialog(
          title: Text('${tr.edit}: ${po.poNumber}'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(controller: supCtrl, decoration: InputDecoration(labelText: tr.t('Sunan Supplier', 'Supplier Name'), isDense: true)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: TextField(controller: invCtrl, decoration: const InputDecoration(labelText: 'Invoice', isDense: true))),
                const SizedBox(width: 8),
                TextButton.icon(icon: const Icon(Icons.calendar_month, size: 16), label: Text(fmtDateTime(dt), style: const TextStyle(fontSize: 11)), onPressed: () async {
                  final picked = await pickDateTime(ctx, dt);
                  if (picked != null) setD(() => dt = picked);
                }),
              ]),
              const Divider(),
              ...lines.asMap().entries.map((e) {
                final i = e.key;
                final l = e.value;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('${i + 1}. ${l.product.name}'),
                  subtitle: Text('${fmtQty(l.qty)} x ${fmtMoney(l.unitCost)} = ${fmtMoney(l.lineCostTotal)}'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: () async {
                      final qC = TextEditingController(text: fmtQty(l.qty));
                      final cC = TextEditingController(text: l.unitCost.toStringAsFixed(0));
                      await showDialog(context: ctx, builder: (dCtx) => AlertDialog(
                        title: Text(l.product.name),
                        content: Column(mainAxisSize: MainAxisSize.min, children: [
                          TextField(controller: qC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Qty')),
                          TextField(controller: cC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cost')),
                        ]),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr.cancel)),
                          FilledButton(onPressed: () {
                            if (parseNum(qC.text) > 0) {
                              setD(() { l.qty = parseNum(qC.text); l.unitCost = parseNum(cC.text); });
                            }
                            Navigator.pop(dCtx);
                          }, child: Text(tr.save)),
                        ],
                      ));
                    }),
                    IconButton(icon: const Icon(Icons.delete, size: 18, color: Colors.red), onPressed: () => setD(() => lines.removeAt(i))),
                  ]),
                );
              }),
              const Divider(),
              TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('An Biya', 'Paid')), onChanged: (_) => setD(() {})),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(tr.t('An karɓi kaya (Received)', 'Stock Received')), value: recvNow, onChanged: (v) => setD(() => recvNow = v)),
              Text('${tr.t("Jimilla", "Total")}: ${fmtMoney(total)} • ${tr.t("Saura", "Remaining")}: ${fmtMoney(rem)}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ])),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
            FilledButton(onPressed: () async {
              if (supCtrl.text.trim().isEmpty || lines.isEmpty) return;
              try {
                await AmanaDb.instance.updatePurchaseOrder(
                  poId: po.id!,
                  supplierName: supCtrl.text,
                  items: lines,
                  amountPaid: parseNum(paidCtrl.text),
                  receiveNow: recvNow,
                  purchaseDate: dt,
                  invoiceNo: invCtrl.text,
                  actor: widget.user,
                );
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
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    final salesTotal = _sales.fold<double>(0, (s, x) => s + x.total);
    final salesPaid = _sales.fold<double>(0, (s, x) => s + x.amountPaid);
    final salesRem = _sales.fold<double>(0, (s, x) => s + x.balanceAdded);

    final poTotal = _pos.fold<double>(0, (s, x) => s + x.totalAmount);
    final poPaid = _pos.fold<double>(0, (s, x) => s + x.amountPaid);
    final poRem = (poTotal - poPaid) > 0 ? (poTotal - poPaid) : 0.0;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr.reports),
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [Tab(text: tr.t('Rahoton Sayarwa (Sales)', 'Sales Report')), Tab(text: tr.t('Rahoton Saye (Purchase)', 'Purchase Report'))],
          ),
        ),
        body: TabBarView(children: [
          Column(children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(children: [
                TextField(
                  decoration: InputDecoration(hintText: tr.t('Nemo ta Invoice, Client, Item ko Date...', 'Search Invoice, Client, Item or Date...'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder(), isDense: true),
                  onChanged: (v) { _salesQuery = v; _load(); },
                ),
                const SizedBox(height: 6),
                Card(
                  color: const Color(0xFFE8F5E9),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${tr.t("Jimilla", "Total")}: ${fmtMoney(salesTotal)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      Text('${tr.t("Biya", "Paid")}: ${fmtMoney(salesPaid)}', style: const TextStyle(fontSize: 12, color: Color(0xFF0D6E4F))),
                      Text('${tr.t("Bashi", "Bal")}: ${fmtMoney(salesRem)}', style: const TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                ),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: _sales.length,
                itemBuilder: (_, i) {
                  final s = _sales[i];
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: ListTile(
                      title: Text('${s.receiptNo} • ${s.customerName}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${fmtIso(s.createdAt)} • ${s.paymentMethod}\n${tr.t("Jimilla", "Total")}: ${fmtMoney(s.total)} | ${tr.t("Biya", "Paid")}: ${fmtMoney(s.amountPaid)} | ${tr.t("Saura", "Bal")}: ${fmtMoney(s.balanceAdded)}'),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'print') {
                            final items = await AmanaDb.instance.getSaleItems(s.id!);
                            if (!mounted) return;
                            await showPdfDialog(context, tr, isSale: true, sale: s, saleItems: items);
                          } else if (v == 'edit') {
                            await _editSaleDialog(s);
                          } else if (v == 'del') {
                            final adm = await _requireAdmin();
                            if (adm != null) {
                              await AmanaDb.instance.deleteSale(saleId: s.id!, adminApprover: adm);
                              await _load();
                              widget.onChanged();
                            }
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'print', child: Text(tr.t('Duba / Buga Invoice', 'View / Print Invoice'))),
                          PopupMenuItem(value: 'edit', child: Text(tr.t('Gyara (Edit)', 'Edit'))),
                          PopupMenuItem(value: 'del', child: Text(tr.t('Goge (Delete)', 'Delete'), style: const TextStyle(color: Colors.red))),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ]),
          Column(children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(children: [
                TextField(
                  decoration: InputDecoration(hintText: tr.t('Nemo ta Invoice, Supplier, Item ko Date...', 'Search Invoice, Supplier, Item or Date...'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder(), isDense: true),
                  onChanged: (v) { _poQuery = v; _load(); },
                ),
                const SizedBox(height: 6),
                Card(
                  color: const Color(0xFFE8F5E9),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${tr.t("Jimilla", "Total")}: ${fmtMoney(poTotal)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      Text('${tr.t("Biya", "Paid")}: ${fmtMoney(poPaid)}', style: const TextStyle(fontSize: 12, color: Color(0xFF0D6E4F))),
                      Text('${tr.t("Saura", "Bal")}: ${fmtMoney(poRem)}', style: const TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                ),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: _pos.length,
                itemBuilder: (_, i) {
                  final po = _pos[i];
                  final rem = (po.totalAmount - po.amountPaid) > 0 ? (po.totalAmount - po.amountPaid) : 0.0;
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: ListTile(
                      title: Text('${po.poNumber} • ${po.supplierName}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${fmtIso(po.createdAt)} • ${po.status.toUpperCase()}\n${tr.t("Jimilla", "Total")}: ${fmtMoney(po.totalAmount)} | ${tr.t("Biya", "Paid")}: ${fmtMoney(po.amountPaid)} | ${tr.t("Saura", "Bal")}: ${fmtMoney(rem)}'),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'print') {
                            final items = await AmanaDb.instance.getPurchaseOrderItems(po.id!);
                            if (!mounted) return;
                            await showPdfDialog(context, tr, isSale: false, po: po, poItems: items);
                          } else if (v == 'recv') {
                            await AmanaDb.instance.receivePurchaseOrder(po.id!, widget.user);
                            await _load();
                            widget.onChanged();
                          } else if (v == 'edit') {
                            await _editPurchaseDialog(po);
                          } else if (v == 'del') {
                            final adm = await _requireAdmin();
                            if (adm != null) {
                              await AmanaDb.instance.deletePurchaseOrder(poId: po.id!, adminApprover: adm);
                              await _load();
                              widget.onChanged();
                            }
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'print', child: Text(tr.t('Duba / Buga Invoice', 'View / Print Invoice'))),
                          if (po.status == 'pending' && widget.user.role != StaffRole.cashier) PopupMenuItem(value: 'recv', child: Text(tr.t('Karɓi Kaya (Receive)', 'Receive Stock'))),
                          PopupMenuItem(value: 'edit', child: Text(tr.t('Gyara (Edit)', 'Edit'))),
                          PopupMenuItem(value: 'del', child: Text(tr.t('Goge (Delete)', 'Delete'), style: const TextStyle(color: Colors.red))),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
