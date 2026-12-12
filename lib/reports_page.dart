import 'package:flutter/material.dart';
import 'amana_db.dart';

String fmtDateTime(DateTime dt) {
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  final h = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '${dt.year}-$m-$d $h:$min';
}

String fmtDateOnly(DateTime dt) {
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '${dt.year}-$m-$d';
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

Future<StaffUser?> verifyAdminPinDialog(BuildContext context, AppStrings tr, {String? title}) async {
  final pinCtrl = TextEditingController();
  return showDialog<StaffUser>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title ?? tr.t('Shigar da Mabuɗin Sirri (PIN)', 'Enter Secret PIN (Admin)')),
      content: TextField(
        controller: pinCtrl,
        obscureText: true,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: tr.t('PIN na Sirri', 'Secret PIN'), border: const OutlineInputBorder()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
        FilledButton(
          onPressed: () async {
            final adm = await AmanaDb.instance.verifyAdminPin(pinCtrl.text);
            if (!ctx.mounted) return;
            if (adm == null) {
              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(backgroundColor: Colors.red, content: Text(tr.t('PIN ba daidai ba ne!', 'Invalid PIN!'))));
            } else {
              Navigator.pop(ctx, adm);
            }
          },
          child: Text(tr.t('Tabbatar', 'Confirm')),
        ),
      ],
    ),
  );
}

Future<void> showReportPreview(
  BuildContext context,
  AppStrings tr, {
  required String title,
  String subtitle = '',
  required List<String> headers,
  required List<List<String>> rows,
  List<({String label, String value, bool bold})> summaryLines = const [],
}) async {
  final shop = await AmanaDb.instance.getShopSettings();
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => ReportTablePreviewPage(
      tr: tr,
      shop: shop,
      title: title,
      subtitle: subtitle,
      headers: headers,
      rows: rows,
      summaryLines: summaryLines,
    ),
  ));
}

class ReportTablePreviewPage extends StatefulWidget {
  final AppStrings tr;
  final Map<String, String> shop;
  final String title;
  final String subtitle;
  final List<String> headers;
  final List<List<String>> rows;
  final List<({String label, String value, bool bold})> summaryLines;
  const ReportTablePreviewPage({
    super.key,
    required this.tr,
    required this.shop,
    required this.title,
    required this.subtitle,
    required this.headers,
    required this.rows,
    required this.summaryLines,
  });
  @override
  State<ReportTablePreviewPage> createState() => _ReportTablePreviewPageState();
}

class _ReportTablePreviewPageState extends State<ReportTablePreviewPage> {
  ReceiptPaper _paper = ReceiptPaper.a4;

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    final shop = widget.shop;
    return Scaffold(
      backgroundColor: const Color(0xFFECEFF1),
      appBar: AppBar(title: Text(tr.t('Duba Rahoto (Preview)', 'Report Preview'))),
      body: Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade400)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(shop['shop_name'] ?? 'AMANA BUSINESS MANAGER', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                if ((shop['shop_phone'] ?? '').isNotEmpty)
                  Text('Tel: ${shop['shop_phone']}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                const Divider(height: 16),
                Text(widget.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0D6E4F))),
                if (widget.subtitle.isNotEmpty)
                  Text(widget.subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                const SizedBox(height: 10),
                Container(
                  color: Colors.grey.shade200,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: Row(
                    children: widget.headers.asMap().entries.map((e) {
                      final flex = e.key == 0 ? 1 : (e.key == 1 ? 3 : 2);
                      return Expanded(flex: flex, child: Text(e.value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)));
                    }).toList(),
                  ),
                ),
                if (widget.rows.isEmpty)
                  Padding(padding: const EdgeInsets.all(16), child: Text(tr.t('Babu bayanai.', 'No records.'), textAlign: TextAlign.center))
                else
                  ...widget.rows.map((r) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade300))),
                        child: Row(
                          children: r.asMap().entries.map((e) {
                            final flex = e.key == 0 ? 1 : (e.key == 1 ? 3 : 2);
                            return Expanded(flex: flex, child: Text(e.value, style: const TextStyle(fontSize: 10)));
                          }).toList(),
                        ),
                      )),
                if (widget.summaryLines.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ...widget.summaryLines.map((s) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text(s.label, style: TextStyle(fontSize: 12, fontWeight: s.bold ? FontWeight.bold : FontWeight.normal)),
                          Text(s.value, style: TextStyle(fontSize: 12, fontWeight: s.bold ? FontWeight.bold : FontWeight.normal, color: const Color(0xFF0D6E4F))),
                        ]),
                      )),
                ],
              ]),
            ),
          ),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Wrap(spacing: 8, children: [
              ChoiceChip(label: const Text('A4'), selected: _paper == ReceiptPaper.a4, onSelected: (_) => setState(() => _paper = ReceiptPaper.a4)),
              ChoiceChip(label: const Text('80mm'), selected: _paper == ReceiptPaper.thermal80, onSelected: (_) => setState(() => _paper = ReceiptPaper.thermal80)),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.share),
                  label: Text(tr.t('Aika PDF', 'Share PDF')),
                  onPressed: () => ReceiptService.shareTableReport(paper: _paper, shop: shop, title: widget.title, subtitle: widget.subtitle, headers: widget.headers, rows: widget.rows, summaryLines: widget.summaryLines),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.print),
                  label: Text(tr.t('Buga (Print)', 'Print')),
                  onPressed: () => ReceiptService.printTableReport(paper: _paper, shop: shop, title: widget.title, subtitle: widget.subtitle, headers: widget.headers, rows: widget.rows, summaryLines: widget.summaryLines),
                ),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

Future<void> showPdfDialog(
  BuildContext context,
  AppStrings tr, {
  required bool isSale,
  SaleRecord? sale,
  List<SaleItemRecord>? saleItems,
  PurchaseOrderRecord? po,
  List<PurchaseOrderItemRecord>? poItems,
  String? cashierName,
}) async {
  final shop = await AmanaDb.instance.getShopSettings();
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => InvoicePreviewPage(tr: tr, shop: shop, isSale: isSale, sale: sale, saleItems: saleItems, po: po, poItems: poItems, cashierName: cashierName),
  ));
}

class InvoicePreviewPage extends StatefulWidget {
  final AppStrings tr;
  final Map<String, String> shop;
  final bool isSale;
  final SaleRecord? sale;
  final List<SaleItemRecord>? saleItems;
  final PurchaseOrderRecord? po;
  final List<PurchaseOrderItemRecord>? poItems;
  final String? cashierName;
  const InvoicePreviewPage({super.key, required this.tr, required this.shop, required this.isSale, this.sale, this.saleItems, this.po, this.poItems, this.cashierName});
  @override
  State<InvoicePreviewPage> createState() => _InvoicePreviewPageState();
}

class _InvoicePreviewPageState extends State<InvoicePreviewPage> {
  ReceiptPaper _paper = ReceiptPaper.a4;

  @override
  Widget build(BuildContext context) {
    final tr = widget.tr;
    final shop = widget.shop;
    final isSale = widget.isSale;
    final sale = widget.sale;
    final po = widget.po;
    final invNo = isSale ? sale!.receiptNo : po!.poNumber;
    final dateStr = fmtIso(isSale ? sale!.createdAt : po!.createdAt);
    final party = isSale ? sale!.customerName : po!.supplierName;
    final cashier = isSale ? sale!.staffName : (widget.cashierName ?? '');
    final total = isSale ? sale!.total : po!.totalAmount;
    final paid = isSale ? sale!.amountPaid : po!.amountPaid;
    final rem = isSale ? sale!.balanceAdded : ((po!.totalAmount - po.amountPaid) > 0 ? (po.totalAmount - po.amountPaid) : 0.0);

    return Scaffold(
      backgroundColor: const Color(0xFFECEFF1),
      appBar: AppBar(title: Text(tr.t('Duba Invoice (Screenshot)', 'Invoice Preview'))),
      body: Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade400)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(shop['shop_name'] ?? 'AMANA BUSINESS MANAGER', textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                if ((shop['shop_address'] ?? '').isNotEmpty) Text(shop['shop_address']!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                if ((shop['shop_phone'] ?? '').isNotEmpty) Text('Tel: ${shop['shop_phone']}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                const Divider(height: 18),
                Center(child: Text(isSale ? 'SALES INVOICE' : 'PURCHASE INVOICE', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0D6E4F)))),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Invoice: $invNo', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  Text(dateStr, style: const TextStyle(fontSize: 12)),
                ]),
                const SizedBox(height: 4),
                Text('${isSale ? "Client" : "Supplier"}: $party${isSale ? " (${sale!.paymentMethod})" : ""}', style: const TextStyle(fontSize: 12)),
                if (cashier.isNotEmpty) Text('Cashier: $cashier', style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 10),
                Container(
                  color: Colors.grey.shade200,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Row(children: [
                    const Expanded(flex: 1, child: Text('S/N', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    const Expanded(flex: 4, child: Text('Item', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    const Expanded(flex: 2, child: Text('Qty', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    Expanded(flex: 3, child: Text(isSale ? 'Price' : 'Cost', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    const Expanded(flex: 3, child: Text('Total', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  ]),
                ),
                if (isSale)
                  ...(widget.saleItems ?? []).asMap().entries.map((e) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade300))),
                        child: Row(children: [
                          Expanded(flex: 1, child: Text('${e.key + 1}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11))),
                          Expanded(flex: 4, child: Text(e.value.productName, style: const TextStyle(fontSize: 11))),
                          Expanded(flex: 2, child: Text(fmtQty(e.value.qty), textAlign: TextAlign.center, style: const TextStyle(fontSize: 11))),
                          Expanded(flex: 3, child: Text(fmtPlainMoney(e.value.unitPrice), textAlign: TextAlign.right, style: const TextStyle(fontSize: 11))),
                          Expanded(flex: 3, child: Text(fmtPlainMoney(e.value.qty * e.value.unitPrice), textAlign: TextAlign.right, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                        ]),
                      ))
                else
                  ...(widget.poItems ?? []).asMap().entries.map((e) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade300))),
                        child: Row(children: [
                          Expanded(flex: 1, child: Text('${e.key + 1}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11))),
                          Expanded(flex: 4, child: Text(e.value.productName, style: const TextStyle(fontSize: 11))),
                          Expanded(flex: 2, child: Text(fmtQty(e.value.qty), textAlign: TextAlign.center, style: const TextStyle(fontSize: 11))),
                          Expanded(flex: 3, child: Text(fmtPlainMoney(e.value.unitCost), textAlign: TextAlign.right, style: const TextStyle(fontSize: 11))),
                          Expanded(flex: 3, child: Text(fmtPlainMoney(e.value.qty * e.value.unitCost), textAlign: TextAlign.right, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                        ]),
                      )),
                const SizedBox(height: 10),
                if (isSale && sale!.discount > 0) ...[
                  _sumRow('Subtotal:', fmtMoney(sale.subtotal)),
                  _sumRow('Discount:', '-${fmtMoney(sale.discount)}'),
                ],
                _sumRow('TOTAL AMOUNT:', fmtMoney(total), bold: true, size: 14),
                _sumRow('Paid Amount:', fmtMoney(paid)),
                _sumRow('Remaining Balance:', fmtMoney(rem), bold: rem > 0, color: rem > 0 ? Colors.red : const Color(0xFF0D6E4F)),
                const SizedBox(height: 12),
                const Text('Mun gode da kasuwanci!', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
              ]),
            ),
          ),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Wrap(spacing: 6, children: [
              ChoiceChip(label: const Text('A4'), selected: _paper == ReceiptPaper.a4, onSelected: (_) => setState(() => _paper = ReceiptPaper.a4)),
              ChoiceChip(label: const Text('80mm'), selected: _paper == ReceiptPaper.thermal80, onSelected: (_) => setState(() => _paper = ReceiptPaper.thermal80)),
              if (isSale) ChoiceChip(label: const Text('58mm'), selected: _paper == ReceiptPaper.thermal58, onSelected: (_) => setState(() => _paper = ReceiptPaper.thermal58)),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.share), label: Text(tr.t('Aika PDF', 'Share PDF')), onPressed: () => isSale ? ReceiptService.shareReceipt(paper: _paper, shop: shop, sale: sale!, items: widget.saleItems ?? []) : ReceiptService.sharePurchaseInvoice(paper: _paper, shop: shop, po: po!, items: widget.poItems ?? []))),
              const SizedBox(width: 8),
              Expanded(child: FilledButton.icon(icon: const Icon(Icons.print), label: Text(tr.t('Buga (Print)', 'Print')), onPressed: () => isSale ? ReceiptService.printReceipt(paper: _paper, shop: shop, sale: sale!, items: widget.saleItems ?? []) : ReceiptService.printPurchaseInvoice(paper: _paper, shop: shop, po: po!, items: widget.poItems ?? []))),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _sumRow(String l, String v, {bool bold = false, double size = 12, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(l, style: TextStyle(fontSize: size, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
        Text(v, style: TextStyle(fontSize: size, fontWeight: bold ? FontWeight.bold : FontWeight.normal, color: color)),
      ]),
    );
  }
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
  ProfitLossSummary? _pl;
  OpenCloseReport? _oc;
  String _salesQuery = '';
  String _poQuery = '';
  int _preset = 0; // 0: Today, 1: 7 Days, 2: Month, 3: All, 4: Custom
  late DateTime _fromDt;
  late DateTime _toDt;

  @override
  void initState() {
    super.initState();
    _applyPreset(0, reload: false);
    _load();
  }

  void _applyPreset(int p, {bool reload = true}) {
    final now = DateTime.now();
    _preset = p;
    if (p == 0) {
      _fromDt = DateTime(now.year, now.month, now.day, 0, 0);
      _toDt = DateTime(now.year, now.month, now.day, 23, 59, 59);
    } else if (p == 1) {
      final start = now.subtract(const Duration(days: 6));
      _fromDt = DateTime(start.year, start.month, start.day, 0, 0);
      _toDt = DateTime(now.year, now.month, now.day, 23, 59, 59);
    } else if (p == 2) {
      _fromDt = DateTime(now.year, now.month, 1, 0, 0);
      _toDt = DateTime(now.year, now.month, now.day, 23, 59, 59);
    } else if (p == 3) {
      _fromDt = DateTime(2020, 1, 1, 0, 0);
      _toDt = DateTime(now.year + 1, 12, 31, 23, 59, 59);
    }
    if (reload) _load();
  }

  Future<void> _load() async {
    final s = await AmanaDb.instance.getSales(query: _salesQuery, from: _preset == 3 ? null : _fromDt, to: _preset == 3 ? null : _toDt);
    final p = await AmanaDb.instance.getPurchaseOrders(query: _poQuery, from: _preset == 3 ? null : _fromDt, to: _preset == 3 ? null : _toDt);
    final pl = await AmanaDb.instance.getProfitLoss(from: _preset == 3 ? null : _fromDt, to: _preset == 3 ? null : _toDt);
    final oc = await AmanaDb.instance.getOpenCloseReport(from: _preset == 3 ? null : _fromDt, to: _preset == 3 ? null : _toDt);
    if (mounted) setState(() { _sales = s; _pos = p; _pl = pl; _oc = oc; });
  }

  String get _rangeSubtitle => _preset == 3 ? 'All Time' : '${fmtDateTime(_fromDt)}  ->  ${fmtDateTime(_toDt)}';

  Widget _rangeFilterBar(AppStrings tr) {
    return Container(
      color: const Color(0xFFF1F6F3),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            ChoiceChip(label: Text(tr.t('Yau', 'Today')), selected: _preset == 0, onSelected: (_) => setState(() => _applyPreset(0))),
            const SizedBox(width: 6),
            ChoiceChip(label: Text(tr.t('Kwana 7', '7 Days')), selected: _preset == 1, onSelected: (_) => setState(() => _applyPreset(1))),
            const SizedBox(width: 6),
            ChoiceChip(label: Text(tr.t('Wannan Wata', 'Month')), selected: _preset == 2, onSelected: (_) => setState(() => _applyPreset(2))),
            const SizedBox(width: 6),
            ChoiceChip(label: Text(tr.t('Duka', 'All')), selected: _preset == 3, onSelected: (_) => setState(() => _applyPreset(3))),
          ]),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.date_range, size: 15),
              label: Text('From: ${fmtDateTime(_fromDt)}', style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis),
              onPressed: () async {
                final dt = await pickDateTime(context, _fromDt);
                if (dt != null && mounted) { setState(() { _preset = 4; _fromDt = dt; }); _load(); }
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.date_range, size: 15),
              label: Text('To: ${fmtDateTime(_toDt)}', style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis),
              onPressed: () async {
                final dt = await pickDateTime(context, _toDt);
                if (dt != null && mounted) { setState(() { _preset = 4; _toDt = dt; }); _load(); }
              },
            ),
          ),
        ]),
      ]),
    );
  }

  Future<void> _editSaleDialog(SaleRecord sale) async {
    final tr = widget.tr;
    final adm = await verifyAdminPinDialog(context, tr, title: tr.t('PIN na Gyara Ciniki', 'PIN to Edit Sale'));
    if (adm == null || !mounted) return;
    final dbItems = await AmanaDb.instance.getSaleItems(sale.id!);
    if (!mounted) return;
    final lines = dbItems.map((e) => CartLine(product: Product(id: e.productId, sku: '', name: e.productName, unit: 'pcs', stockQty: 999999, wacCost: e.unitCost, sellPrice: e.unitPrice, updatedAt: ''), qty: e.qty, unitPrice: e.unitPrice, unitCost: e.unitCost)).toList();
    final clientCtrl = TextEditingController(text: sale.customerName);
    final invCtrl = TextEditingController(text: sale.receiptNo);
    final discCtrl = TextEditingController(text: sale.discount > 0 ? sale.discount.toStringAsFixed(0) : '');
    final paidCtrl = TextEditingController(text: sale.amountPaid > 0 ? sale.amountPaid.toStringAsFixed(0) : '');
    DateTime dt = DateTime.tryParse(sale.createdAt) ?? DateTime.now();
    String method = sale.paymentMethod;

    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
      final sub = lines.fold<double>(0, (s, l) => s + l.lineTotal);
      final total = (sub - parseNum(discCtrl.text)) < 0 ? 0.0 : (sub - parseNum(discCtrl.text));
      final rem = (total - parseNum(paidCtrl.text)) > 0 ? (total - parseNum(paidCtrl.text)) : 0.0;
      return AlertDialog(
        title: Text('${tr.edit}: ${sale.receiptNo}'),
        content: SizedBox(width: double.maxFinite, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: clientCtrl, decoration: InputDecoration(labelText: tr.t('Sunan Client', 'Client Name'), isDense: true)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: TextField(controller: invCtrl, decoration: const InputDecoration(labelText: 'Invoice', isDense: true))),
            TextButton.icon(icon: const Icon(Icons.calendar_month, size: 16), label: Text(fmtDateTime(dt), style: const TextStyle(fontSize: 11)), onPressed: () async { final p = await pickDateTime(ctx, dt); if (p != null) setD(() => dt = p); }),
          ]),
          const Divider(),
          ...lines.asMap().entries.map((e) => ListTile(
            dense: true, contentPadding: EdgeInsets.zero,
            title: Text('${e.key + 1}. ${e.value.product.name}'),
            subtitle: Text('${fmtQty(e.value.qty)} x ${fmtMoney(e.value.unitPrice)}'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: () async {
                final qC = TextEditingController(text: fmtQty(e.value.qty)), pC = TextEditingController(text: e.value.unitPrice.toStringAsFixed(0));
                await showDialog(context: ctx, builder: (dCtx) => AlertDialog(title: Text(e.value.product.name), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: qC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Qty')), TextField(controller: pC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price'))]), actions: [TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr.cancel)), FilledButton(onPressed: () { if (parseNum(qC.text) > 0) setD(() { e.value.qty = parseNum(qC.text); e.value.unitPrice = parseNum(pC.text); }); Navigator.pop(dCtx); }, child: Text(tr.save))]));
              }),
              IconButton(icon: const Icon(Icons.delete, size: 18, color: Colors.red), onPressed: () => setD(() => lines.removeAt(e.key))),
            ]),
          )),
          const Divider(),
          Row(children: [
            Expanded(child: TextField(controller: discCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('Ragi', 'Discount'), hintText: '0'), onChanged: (_) => setD(() {}))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('An Biya', 'Paid'), hintText: '0'), onChanged: (_) => setD(() {}))),
          ]),
          const SizedBox(height: 6),
          Wrap(spacing: 6, children: ['Cash', 'Transfer', 'POS Card', 'Credit'].map((m) => ChoiceChip(label: Text(m), selected: method == m, onSelected: (_) => setD(() => method = m))).toList()),
          Text('${tr.t("Jimilla", "Total")}: ${fmtMoney(total)} • ${tr.t("Saura", "Bal")}: ${fmtMoney(rem)}', style: const TextStyle(fontWeight: FontWeight.bold)),
        ]))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
          FilledButton(onPressed: () async {
            if (clientCtrl.text.trim().isEmpty || lines.isEmpty) return;
            try {
              await AmanaDb.instance.updateSale(saleId: sale.id!, clientName: clientCtrl.text, cart: lines, discount: parseNum(discCtrl.text), amountPaid: parseNum(paidCtrl.text), paymentMethod: method, saleDate: dt, invoiceNo: invCtrl.text, actor: adm);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              await _load();
              widget.onChanged();
            } catch (e) { if (!ctx.mounted) return; ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e'))); }
          }, child: Text(tr.save)),
        ],
      );
    }));
  }

  Future<void> _editPurchaseDialog(PurchaseOrderRecord po) async {
    final tr = widget.tr;
    final adm = await verifyAdminPinDialog(context, tr, title: tr.t('PIN na Gyara Saye', 'PIN to Edit Purchase'));
    if (adm == null || !mounted) return;
    final dbItems = await AmanaDb.instance.getPurchaseOrderItems(po.id!);
    if (!mounted) return;
    final lines = dbItems.map((e) => CartLine(product: Product(id: e.productId, sku: '', name: e.productName, unit: 'pcs', stockQty: 0, wacCost: e.unitCost, sellPrice: e.unitCost, updatedAt: ''), qty: e.qty, unitPrice: e.unitCost, unitCost: e.unitCost)).toList();
    final supCtrl = TextEditingController(text: po.supplierName);
    final invCtrl = TextEditingController(text: po.poNumber);
    final paidCtrl = TextEditingController(text: po.amountPaid > 0 ? po.amountPaid.toStringAsFixed(0) : '');
    DateTime dt = DateTime.tryParse(po.createdAt) ?? DateTime.now();
    bool recvNow = po.status == 'received';

    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
      final total = lines.fold<double>(0, (s, l) => s + l.lineCostTotal);
      final rem = (total - parseNum(paidCtrl.text)) > 0 ? (total - parseNum(paidCtrl.text)) : 0.0;
      return AlertDialog(
        title: Text('${tr.edit}: ${po.poNumber}'),
        content: SizedBox(width: double.maxFinite, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: supCtrl, decoration: InputDecoration(labelText: tr.t('Sunan Supplier', 'Supplier Name'), isDense: true)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: TextField(controller: invCtrl, decoration: const InputDecoration(labelText: 'Invoice', isDense: true))),
            TextButton.icon(icon: const Icon(Icons.calendar_month, size: 16), label: Text(fmtDateTime(dt), style: const TextStyle(fontSize: 11)), onPressed: () async { final p = await pickDateTime(ctx, dt); if (p != null) setD(() => dt = p); }),
          ]),
          const Divider(),
          ...lines.asMap().entries.map((e) => ListTile(
            dense: true, contentPadding: EdgeInsets.zero,
            title: Text('${e.key + 1}. ${e.value.product.name}'),
            subtitle: Text('${fmtQty(e.value.qty)} x ${fmtMoney(e.value.unitCost)}'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: () async {
                final qC = TextEditingController(text: fmtQty(e.value.qty)), cC = TextEditingController(text: e.value.unitCost.toStringAsFixed(0));
                await showDialog(context: ctx, builder: (dCtx) => AlertDialog(title: Text(e.value.product.name), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: qC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Qty')), TextField(controller: cC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cost'))]), actions: [TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr.cancel)), FilledButton(onPressed: () { if (parseNum(qC.text) > 0) setD(() { e.value.qty = parseNum(qC.text); e.value.unitCost = parseNum(cC.text); }); Navigator.pop(dCtx); }, child: Text(tr.save))]));
              }),
              IconButton(icon: const Icon(Icons.delete, size: 18, color: Colors.red), onPressed: () => setD(() => lines.removeAt(e.key))),
            ]),
          )),
          const Divider(),
          TextField(controller: paidCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('An Biya', 'Paid'), hintText: '0'), onChanged: (_) => setD(() {})),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(tr.t('An karɓi kaya', 'Stock Received')), value: recvNow, onChanged: (v) => setD(() => recvNow = v)),
          Text('${tr.t("Jimilla", "Total")}: ${fmtMoney(total)} • ${tr.t("Saura", "Bal")}: ${fmtMoney(rem)}', style: const TextStyle(fontWeight: FontWeight.bold)),
        ]))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
          FilledButton(onPressed: () async {
            if (supCtrl.text.trim().isEmpty || lines.isEmpty) return;
            try {
              await AmanaDb.instance.updatePurchaseOrder(poId: po.id!, supplierName: supCtrl.text, items: lines, amountPaid: parseNum(paidCtrl.text), receiveNow: recvNow, purchaseDate: dt, invoiceNo: invCtrl.text, actor: adm);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              await _load();
              widget.onChanged();
            } catch (e) { if (!ctx.mounted) return; ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e'))); }
          }, child: Text(tr.save)),
        ],
      );
    }));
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
    final pl = _pl;
    final oc = _oc;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr.reports),
          bottom: TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [Tab(text: tr.t('Sayarwa (Sales)', 'Sales')), Tab(text: tr.t('Saye (Purchase)', 'Purchase')), Tab(text: tr.t('Riba / Asara', 'Profit / Loss')), Tab(text: tr.t('Open / Close', 'Open / Close'))],
          ),
        ),
        body: Column(children: [
          _rangeFilterBar(tr),
          Expanded(
            child: TabBarView(children: [
              Column(children: [
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(children: [
                    TextField(decoration: InputDecoration(hintText: tr.t('Nemo ta Invoice, Client, Item...', 'Search Invoice, Client, Item...'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder(), isDense: true), onChanged: (v) { _salesQuery = v; _load(); }),
                    const SizedBox(height: 6),
                    Card(color: const Color(0xFFE8F5E9), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${tr.t("Jimilla", "Total")}: ${fmtMoney(salesTotal)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      Text('${tr.t("Biya", "Paid")}: ${fmtMoney(salesPaid)}', style: const TextStyle(fontSize: 12, color: Color(0xFF0D6E4F))),
                      Text('${tr.t("Bashi", "Bal")}: ${fmtMoney(salesRem)}', style: const TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold)),
                    ]))),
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
                          title: Text('${i + 1}. ${s.receiptNo} • ${s.customerName}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${fmtIso(s.createdAt)} • Cashier: ${s.staffName}\n${tr.t("Jimilla", "Total")}: ${fmtMoney(s.total)} | ${tr.t("Biya", "Paid")}: ${fmtMoney(s.amountPaid)} | ${tr.t("Saura", "Bal")}: ${fmtMoney(s.balanceAdded)}'),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            onSelected: (v) async {
                              if (v == 'print') { final items = await AmanaDb.instance.getSaleItems(s.id!); if (!mounted) return; await showPdfDialog(context, tr, isSale: true, sale: s, saleItems: items); }
                              else if (v == 'edit') { await _editSaleDialog(s); }
                              else if (v == 'del') { final adm = await verifyAdminPinDialog(context, tr, title: tr.t('PIN na Goge Ciniki', 'PIN to Delete Sale')); if (adm != null) { await AmanaDb.instance.deleteSale(saleId: s.id!, adminApprover: adm); await _load(); widget.onChanged(); } }
                            },
                            itemBuilder: (_) => [PopupMenuItem(value: 'print', child: Text(tr.t('Duba / Buga Invoice', 'Preview / Print'))), PopupMenuItem(value: 'edit', child: Text(tr.t('Gyara (Edit - PIN)', 'Edit (PIN)'))), PopupMenuItem(value: 'del', child: Text(tr.t('Goge (Delete - PIN)', 'Delete (PIN)'), style: const TextStyle(color: Colors.red)))],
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
                    TextField(decoration: InputDecoration(hintText: tr.t('Nemo ta Invoice, Supplier, Item...', 'Search Invoice, Supplier, Item...'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder(), isDense: true), onChanged: (v) { _poQuery = v; _load(); }),
                    const SizedBox(height: 6),
                    Card(color: const Color(0xFFE8F5E9), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${tr.t("Jimilla", "Total")}: ${fmtMoney(poTotal)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      Text('${tr.t("Biya", "Paid")}: ${fmtMoney(poPaid)}', style: const TextStyle(fontSize: 12, color: Color(0xFF0D6E4F))),
                      Text('${tr.t("Saura", "Bal")}: ${fmtMoney(poRem)}', style: const TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold)),
                    ]))),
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
                          title: Text('${i + 1}. ${po.poNumber} • ${po.supplierName}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${fmtIso(po.createdAt)} • ${po.status.toUpperCase()}\n${tr.t("Jimilla", "Total")}: ${fmtMoney(po.totalAmount)} | ${tr.t("Biya", "Paid")}: ${fmtMoney(po.amountPaid)} | ${tr.t("Saura", "Bal")}: ${fmtMoney(rem)}'),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            onSelected: (v) async {
                              if (v == 'print') { final items = await AmanaDb.instance.getPurchaseOrderItems(po.id!); if (!mounted) return; await showPdfDialog(context, tr, isSale: false, po: po, poItems: items, cashierName: widget.user.name); }
                              else if (v == 'recv') { await AmanaDb.instance.receivePurchaseOrder(po.id!, widget.user); await _load(); widget.onChanged(); }
                              else if (v == 'edit') { await _editPurchaseDialog(po); }
                              else if (v == 'del') { final adm = await verifyAdminPinDialog(context, tr, title: tr.t('PIN na Goge Saye', 'PIN to Delete Purchase')); if (adm != null) { await AmanaDb.instance.deletePurchaseOrder(poId: po.id!, adminApprover: adm); await _load(); widget.onChanged(); } }
                            },
                            itemBuilder: (_) => [PopupMenuItem(value: 'print', child: Text(tr.t('Duba / Buga Invoice', 'Preview / Print'))), if (po.status == 'pending' && widget.user.role != StaffRole.cashier) PopupMenuItem(value: 'recv', child: Text(tr.t('Karɓi Kaya', 'Receive Stock'))), PopupMenuItem(value: 'edit', child: Text(tr.t('Gyara (Edit - PIN)', 'Edit (PIN)'))), PopupMenuItem(value: 'del', child: Text(tr.t('Goge (Delete - PIN)', 'Delete (PIN)'), style: const TextStyle(color: Colors.red)))],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ]),
              pl == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(padding: const EdgeInsets.all(14), children: [
                      Card(
                        color: pl.netProfit >= 0 ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                        child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [
                          Text(pl.netProfit >= 0 ? tr.t('AINIHIN RIBA (NET PROFIT)', 'NET PROFIT') : tr.t('ASARA (NET LOSS)', 'NET LOSS'), style: TextStyle(fontWeight: FontWeight.bold, color: pl.netProfit >= 0 ? const Color(0xFF0D6E4F) : Colors.red)),
                          const SizedBox(height: 6),
                          Text(fmtMoney(pl.netProfit), style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: pl.netProfit >= 0 ? const Color(0xFF0D6E4F) : Colors.red)),
                        ])),
                      ),
                      const SizedBox(height: 10),
                      Card(child: Column(children: [
                        _plTile('1. ${tr.t("Jimillar Sayarwa (Sales)", "Total Sales Revenue")}', fmtMoney(pl.sales), Colors.black87),
                        const Divider(height: 1),
                        _plTile('2. ${tr.t("Farashin Saye (WAC Cost)", "Cost of Goods Sold")}', '- ${fmtMoney(pl.cogs)}', Colors.orange.shade800),
                        const Divider(height: 1),
                        _plTile('3. ${tr.t("Ribar Kaya (Gross Profit)", "Gross Profit")}', fmtMoney(pl.grossProfit), Colors.blue.shade700, bold: true),
                        const Divider(height: 1),
                        _plTile('4. ${tr.t("Kashe Kuɗi (Expenses)", "Operating Expenses")}', '- ${fmtMoney(pl.expenses)}', Colors.red.shade700),
                        const Divider(height: 1),
                        _plTile('5. ${tr.t("Jimillar Saye (Purchases)", "Total Purchases")}', fmtMoney(pl.purchases), Colors.purple.shade700),
                      ])),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        icon: const Icon(Icons.print),
                        label: Text(tr.t('Preview / Print Profit & Loss', 'Preview / Print Profit & Loss')),
                        onPressed: () => showReportPreview(
                          context,
                          tr,
                          title: 'PROFIT & LOSS REPORT',
                          subtitle: _rangeSubtitle,
                          headers: ['S/N', 'Description', 'Amount (NGN)'],
                          rows: [
                            ['1', 'Total Sales Revenue', fmtPlainMoney(pl.sales)],
                            ['2', 'Cost of Goods Sold (WAC)', fmtPlainMoney(pl.cogs)],
                            ['3', 'Gross Profit', fmtPlainMoney(pl.grossProfit)],
                            ['4', 'Operating Expenses', fmtPlainMoney(pl.expenses)],
                            ['5', 'Total Purchases', fmtPlainMoney(pl.purchases)],
                          ],
                          summaryLines: [
                            (label: pl.netProfit >= 0 ? 'NET PROFIT:' : 'NET LOSS:', value: fmtMoney(pl.netProfit), bold: true),
                          ],
                        ),
                      ),
                    ]),
              oc == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(padding: const EdgeInsets.all(12), children: [
                      FilledButton.icon(
                        icon: const Icon(Icons.print),
                        label: Text(tr.t('Preview / Print Open & Close', 'Preview / Print Open & Close')),
                        onPressed: () => showReportPreview(
                          context,
                          tr,
                          title: 'OPEN & CLOSE STOCK REPORT',
                          subtitle: _rangeSubtitle,
                          headers: ['S/N', 'Item', 'Open Qty/Amt', 'Price', 'Close Qty/Amt'],
                          rows: oc.items.asMap().entries.map((e) {
                            final it = e.value;
                            return [
                              '${e.key + 1}',
                              it.name,
                              '${fmtQty(it.openQty)}\n${fmtPlainMoney(it.openAmount)}',
                              fmtPlainMoney(it.price),
                              '${fmtQty(it.closeQty)}\n${fmtPlainMoney(it.closeAmount)}',
                            ];
                          }).toList(),
                          summaryLines: [
                            (label: 'Total Open Amount:', value: fmtMoney(oc.totalOpenAmount), bold: false),
                            (label: 'Total Close Amount:', value: fmtMoney(oc.totalCloseAmount), bold: true),
                            (label: 'Amount In (Sales + Debt):', value: fmtMoney(oc.amountIn), bold: false),
                            (label: 'Amount Out (Purchase + Exp):', value: fmtMoney(oc.amountOut), bold: false),
                            (label: 'Net Cash:', value: fmtMoney(oc.netCash), bold: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        color: const Color(0xFFE8F5E9),
                        child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(tr.t('Amount In (Kuɗin Shiga):', 'Amount In:'), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D6E4F))), Text(fmtMoney(oc.amountIn), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D6E4F)))]),
                          Text('Sales: ${fmtMoney(oc.salesIn)} • Debt Collected: ${fmtMoney(oc.debtIn)}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                          const Divider(height: 14),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(tr.t('Amount Out (Kuɗin Fita):', 'Amount Out:'), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)), Text(fmtMoney(oc.amountOut), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red))]),
                          Text('Purchases: ${fmtMoney(oc.purchaseOut)} • Expenses: ${fmtMoney(oc.expenseOut)}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                          const Divider(height: 14),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(tr.t('Net Cash:', 'Net Cash:'), style: const TextStyle(fontWeight: FontWeight.bold)), Text(fmtMoney(oc.netCash), style: TextStyle(fontWeight: FontWeight.bold, color: oc.netCash >= 0 ? const Color(0xFF0D6E4F) : Colors.red))]),
                        ])),
                      ),
                      const SizedBox(height: 8),
                      Card(child: Padding(padding: const EdgeInsets.all(12), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tr.t('Open Amount', 'Total Open Amount'), style: const TextStyle(fontSize: 11, color: Colors.black54)), Text(fmtMoney(oc.totalOpenAmount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))]),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(tr.t('Close Amount', 'Total Close Amount'), style: const TextStyle(fontSize: 11, color: Colors.black54)), Text(fmtMoney(oc.totalCloseAmount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0D6E4F)))]),
                      ]))),
                      const SizedBox(height: 8),
                      ...oc.items.asMap().entries.map((e) {
                        final it = e.value;
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Expanded(child: Text('${e.key + 1}. ${it.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
                              Text('Price: ${fmtMoney(it.price)}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                            ]),
                            const SizedBox(height: 6),
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('OPEN: ${fmtQty(it.openQty)} ${it.unit}', style: const TextStyle(fontSize: 12)), Text('Amt: ${fmtMoney(it.openAmount)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))]),
                            Text('In: +${fmtQty(it.inQty)}  |  Out: -${fmtQty(it.outQty)}', style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('CLOSE: ${fmtQty(it.closeQty)} ${it.unit}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0D6E4F))), Text('Amt: ${fmtMoney(it.closeAmount)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0D6E4F)))]),
                          ])),
                        );
                      }),
                    ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _plTile(String title, String val, Color color, {bool bold = false}) {
    return ListTile(title: Text(title, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.bold : FontWeight.normal)), trailing: Text(val, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)));
  }
}
