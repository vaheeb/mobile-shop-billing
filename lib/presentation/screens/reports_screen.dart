import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:money_management/data/models/enums.dart';
import 'package:money_management/data/models/transaction_model.dart';
import 'package:money_management/data/models/category_model.dart';
import 'package:money_management/presentation/widgets/money_text.dart';
import 'package:money_management/presentation/widgets/transaction_list_item.dart';
import 'package:money_management/presentation/screens/add_transaction_screen.dart';
import 'package:money_management/presentation/providers/providers.dart';
import 'package:money_management/presentation/providers/theme_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  bool _isMonthly = true; // Toggle between monthly and yearly
  TransactionType _reportType = TransactionType.expense;

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider);
    final currency = ref.watch(currencyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final now = DateTime.now();
    
    // Filter transactions by period and type
    final filteredTransactions = transactions.where((tx) {
      final sameYear = tx.date.year == now.year;
      final sameMonth = tx.date.month == now.month;
      final matchesPeriod = _isMonthly ? (sameYear && sameMonth) : sameYear;
      return matchesPeriod && tx.type == _reportType;
    }).toList();

    final double totalAmount = filteredTransactions.fold(0.0, (sum, item) => sum + item.amount);

    // Group by category
    final Map<String, double> categoryTotals = {};
    for (var tx in filteredTransactions) {
      final categoryList = categories.where((c) => c.id == tx.categoryId).toList();
      final cat = categoryList.isNotEmpty ? categoryList.first : null;
      final catName = cat?.name ?? 'Other';
      categoryTotals[catName] = (categoryTotals[catName] ?? 0.0) + tx.amount;
    }

    final sortedItems = categoryTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text('Financial Analytics', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => _showExportDialog(context, ref),
            icon: const Icon(Icons.picture_as_pdf_rounded),
            tooltip: 'Export as PDF',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
        child: Column(
          children: [
            _buildPeriodToggle(isDark),
            const SizedBox(height: 20),
            _buildTypeToggle(isDark),
            const SizedBox(height: 24),
            _buildTotalCard(isDark, totalAmount, currency),
            const SizedBox(height: 24),
            if (sortedItems.isNotEmpty) ...[
              _buildCategoryList(context, ref, isDark, sortedItems, totalAmount, currency, categories, filteredTransactions),
              const SizedBox(height: 160), // Space for floating nav
            ] else
              _buildEmptyState(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodToggle(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2135) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(child: _ToggleItem(label: 'Monthly', isSelected: _isMonthly, onTap: () => setState(() => _isMonthly = true), isDark: isDark)),
          Expanded(child: _ToggleItem(label: 'Yearly', isSelected: !_isMonthly, onTap: () => setState(() => _isMonthly = false), isDark: isDark)),
        ],
      ),
    );
  }

  Widget _buildTypeToggle(bool isDark) {
     return Row(
       mainAxisAlignment: MainAxisAlignment.center,
       children: [
         _TabItem(
           label: 'Expenses', 
           isSelected: _reportType == TransactionType.expense, 
           onTap: () => setState(() => _reportType = TransactionType.expense),
           color: Colors.red.shade400,
         ),
         const SizedBox(width: 12),
         _TabItem(
           label: 'Income', 
           isSelected: _reportType == TransactionType.income, 
           onTap: () => setState(() => _reportType = TransactionType.income),
           color: Colors.green.shade400,
         ),
       ],
     );
  }

  Widget _buildTotalCard(bool isDark, double amount, String currency) {
    final isExpense = _reportType == TransactionType.expense;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isExpense 
            ? [const Color(0xFFFF5252), const Color(0xFFFF1744)] 
            : [const Color(0xFF00C853), const Color(0xFF00E676)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: (isExpense ? Colors.red : Colors.green).withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        children: [
          Text(
            _isMonthly ? 'Monthly Total ${isExpense ? "Spent" : "Earned"}' : 'Yearly Total ${isExpense ? "Spent" : "Earned"}',
            style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          MoneyText(
            amount: amount,
            currency: currency,
            maxChars: 16,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryList(BuildContext context, WidgetRef ref, bool isDark, List<MapEntry<String, double>> items, double total, String currency, List categories, List<TransactionModel> filteredTransactions) {
    final List<Color> colors = [Colors.blue, Colors.green, Colors.orange, Colors.purple, Colors.red, Colors.cyan, Colors.amber];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 12),
          child: Text('Category Breakdown', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        ...items.asMap().entries.map((entry) {
          final color = colors[entry.key % colors.length];
          final percentage = total > 0 ? (entry.value.value / total) : 0.0;
          final catList = categories.where((c) => c.name == entry.value.key).toList();
          final cat = catList.isNotEmpty ? catList.first : null;
          final icon = cat != null ? IconData(cat.iconCode, fontFamily: cat.iconFamily) : Icons.category_rounded;

          return GestureDetector(
            onTap: () {
              if (cat != null) {
                final categoryTransactions = filteredTransactions.where((tx) => tx.categoryId == cat.id).toList()
                  ..sort((a, b) => b.date.compareTo(a.date));
                _showCategoryTransactions(context, ref, isDark, cat, categoryTransactions, currency, color);
              }
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E2135) : Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, color: color, size: 18),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(entry.value.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                            MoneyText(amount: entry.value.value, currency: currency, maxChars: 14, style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: percentage,
                            backgroundColor: color.withValues(alpha: 0.05),
                            valueColor: AlwaysStoppedAnimation<Color>(color),
                            minHeight: 6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400, size: 20),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  void _showCategoryTransactions(BuildContext context, WidgetRef ref, bool isDark, dynamic category, List<TransactionModel> transactions, String currency, Color color) {
    final accounts = ref.read(accountsProvider);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1D2E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2)),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                      child: Icon(
                        IconData(category.iconCode, fontFamily: category.iconFamily),
                        color: color,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(category.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          Text(
                            '${transactions.length} transaction${transactions.length != 1 ? 's' : ''}',
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    MoneyText(
                      amount: transactions.fold(0.0, (sum, tx) => sum + tx.amount),
                      currency: currency,
                      maxChars: 14,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: isDark ? Colors.white10 : Colors.grey.shade200),
              // Transaction list
              Expanded(
                child: transactions.isEmpty
                    ? Center(child: Text('No transactions', style: TextStyle(color: Colors.grey.shade500)))
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: transactions.length,
                        itemBuilder: (_, index) {
                          final tx = transactions[index];
                          final account = accounts.where((a) => a.id == tx.accountId).firstOrNull;
                          final catModel = category as CategoryModel;

                          return TransactionListItem(
                            transaction: tx,
                            category: catModel,
                            accountName: account?.name,
                            currency: currency,
                            onDismiss: () {
                              ref.read(transactionsProvider.notifier).deleteTransaction(tx);
                              Navigator.pop(ctx);
                            },
                            onTap: () {
                              Navigator.pop(ctx);
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (_) => AddTransactionBottomSheet(
                                  initialType: tx.type,
                                  initialTransaction: tx,
                                ),
                              );
                            },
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

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 40),
          Icon(Icons.analytics_outlined, size: 64, color: isDark ? Colors.white10 : Colors.grey[200]),
          const SizedBox(height: 16),
          Text('No data for this period', style: TextStyle(color: Colors.grey[600])),
        ],
      ),
    );
  }

  void _showExportDialog(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final transactions = ref.read(transactionsProvider);
    final categories = ref.read(categoriesProvider);
    final accounts = ref.read(accountsProvider);
    final currency = ref.read(currencyProvider);

    String filterMode = 'all'; // all, category, account
    String? selectedCategoryId;
    String? selectedAccountId;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.picture_as_pdf_rounded, color: Colors.red),
              SizedBox(width: 8),
              Text('Export PDF Report'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Filter by:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : Colors.black87)),
                const SizedBox(height: 8),
                // Filter mode chips
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text('All Data', style: TextStyle(color: filterMode == 'all' ? Colors.white : (isDark ? Colors.white : Colors.black87), fontSize: 13)),
                      selected: filterMode == 'all',
                      selectedColor: Theme.of(context).colorScheme.primary,
                      backgroundColor: isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100,
                      onSelected: (_) => setDialogState(() { filterMode = 'all'; selectedCategoryId = null; selectedAccountId = null; }),
                    ),
                    ChoiceChip(
                      label: Text('By Category', style: TextStyle(color: filterMode == 'category' ? Colors.white : (isDark ? Colors.white : Colors.black87), fontSize: 13)),
                      selected: filterMode == 'category',
                      selectedColor: Theme.of(context).colorScheme.primary,
                      backgroundColor: isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100,
                      onSelected: (_) => setDialogState(() { filterMode = 'category'; selectedAccountId = null; }),
                    ),
                    ChoiceChip(
                      label: Text('By Account', style: TextStyle(color: filterMode == 'account' ? Colors.white : (isDark ? Colors.white : Colors.black87), fontSize: 13)),
                      selected: filterMode == 'account',
                      selectedColor: Theme.of(context).colorScheme.primary,
                      backgroundColor: isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100,
                      onSelected: (_) => setDialogState(() { filterMode = 'account'; selectedCategoryId = null; }),
                    ),
                  ],
                ),
                if (filterMode == 'category') ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                    child: DropdownButton<String>(
                      value: selectedCategoryId,
                      hint: Text('Select category', style: TextStyle(color: Colors.grey[500])),
                      isExpanded: true,
                      underline: const SizedBox(),
                      dropdownColor: isDark ? const Color(0xFF2A2E44) : Colors.white,
                      items: categories.where((c) => c.type == _reportType).map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                      onChanged: (v) => setDialogState(() => selectedCategoryId = v),
                    ),
                  ),
                ],
                if (filterMode == 'account') ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                    child: DropdownButton<String>(
                      value: selectedAccountId,
                      hint: Text('Select account', style: TextStyle(color: Colors.grey[500])),
                      isExpanded: true,
                      underline: const SizedBox(),
                      dropdownColor: isDark ? const Color(0xFF2A2E44) : Colors.white,
                      items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                      onChanged: (v) => setDialogState(() => selectedAccountId = v),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton.icon(
              onPressed: () {
                if (filterMode == 'category' && selectedCategoryId == null) return;
                if (filterMode == 'account' && selectedAccountId == null) return;
                Navigator.pop(ctx);

                // Build filtered data
                final now = DateTime.now();
                var filtered = transactions.where((tx) {
                  final sameYear = tx.date.year == now.year;
                  final sameMonth = tx.date.month == now.month;
                  final matchesPeriod = _isMonthly ? (sameYear && sameMonth) : sameYear;
                  return matchesPeriod && tx.type == _reportType;
                }).toList();

                String filterLabel = 'All Categories';
                if (filterMode == 'category' && selectedCategoryId != null) {
                  filtered = filtered.where((t) => t.categoryId == selectedCategoryId).toList();
                  filterLabel = categories.where((c) => c.id == selectedCategoryId).firstOrNull?.name ?? 'Category';
                } else if (filterMode == 'account' && selectedAccountId != null) {
                  filtered = filtered.where((t) => t.accountId == selectedAccountId).toList();
                  filterLabel = accounts.where((a) => a.id == selectedAccountId).firstOrNull?.name ?? 'Account';
                }

                final double total = filtered.fold(0.0, (sum, t) => sum + t.amount);
                final Map<String, double> catTotals = {};
                for (var tx in filtered) {
                  final cat = categories.where((c) => c.id == tx.categoryId).firstOrNull;
                  final name = cat?.name ?? 'Other';
                  catTotals[name] = (catTotals[name] ?? 0.0) + tx.amount;
                }
                final sorted = catTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

                _generatePdf(context, sorted, total, currency, _isMonthly ? 'Monthly' : 'Yearly', filterLabel);
              },
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Generate PDF'),
              style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generatePdf(BuildContext context, List<MapEntry<String, double>> items, double total, String currency, String period, String filterLabel) async {
    // Load a font that supports currency symbols (₹, $, €, £, ¥)
    final fontData = await PdfGoogleFonts.notoSansRegular();
    final fontBoldData = await PdfGoogleFonts.notoSansBold();
    final fontItalicData = await PdfGoogleFonts.notoSansItalic();
    final baseTheme = pw.ThemeData.withFont(base: fontData, bold: fontBoldData, italic: fontItalicData);

    final pdf = pw.Document(theme: baseTheme);
    final isExpense = _reportType == TransactionType.expense;
    final accentColor = isExpense ? PdfColors.red : PdfColors.green;
    final accentLight = isExpense ? PdfColor.fromHex('#FFF5F5') : PdfColor.fromHex('#F0FFF4');
    final headerGradientStart = isExpense ? PdfColor.fromHex('#DC2626') : PdfColor.fromHex('#16A34A');
    final headerGradientEnd = isExpense ? PdfColor.fromHex('#991B1B') : PdfColor.fromHex('#166534');

    // Load app icon
    pw.MemoryImage? logoImage;
    try {
      final logoData = await rootBundle.load('assets/images/icon.png');
      logoImage = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (_) {}

    final now = DateTime.now();
    final generatedDate = DateFormat('MMM dd, yyyy - hh:mm a').format(now);

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      header: (pw.Context ctx) => pw.Container(
        padding: const pw.EdgeInsets.all(20),
        decoration: pw.BoxDecoration(
          color: headerGradientStart,
          borderRadius: pw.BorderRadius.circular(12),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Row(
              children: [
                if (logoImage != null)
                  pw.Container(
                    width: 36,
                    height: 36,
                    margin: const pw.EdgeInsets.only(right: 12),
                    child: pw.ClipRRect(
                      horizontalRadius: 8,
                      verticalRadius: 8,
                      child: pw.Image(logoImage, fit: pw.BoxFit.cover),
                    ),
                  ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Expense Manager', style: pw.TextStyle(color: PdfColors.white, fontSize: 18, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Financial Report', style: const pw.TextStyle(color: PdfColors.white, fontSize: 10)),
                  ],
                ),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(period, style: pw.TextStyle(color: PdfColors.white, fontSize: 12, fontWeight: pw.FontWeight.bold)),
                pw.Text(isExpense ? 'Expense Report' : 'Income Report', style: const pw.TextStyle(color: PdfColors.white, fontSize: 10)),
                pw.Text('Filter: $filterLabel', style: const pw.TextStyle(color: PdfColors.white, fontSize: 8)),
              ],
            ),
          ],
        ),
      ),
      footer: (pw.Context ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 12),
        decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.5))),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Generated: $generatedDate', style: const pw.TextStyle(color: PdfColors.grey500, fontSize: 8)),
            pw.Text('Created by Vybix Dev Studio', style: pw.TextStyle(color: PdfColors.grey500, fontSize: 8, fontStyle: pw.FontStyle.italic)),
            pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}', style: const pw.TextStyle(color: PdfColors.grey500, fontSize: 8)),
          ],
        ),
      ),
      build: (pw.Context ctx) => [
        pw.SizedBox(height: 20),

        // Summary card
        pw.Container(
          padding: const pw.EdgeInsets.all(20),
          decoration: pw.BoxDecoration(
            color: accentLight,
            borderRadius: pw.BorderRadius.circular(10),
            border: pw.Border.all(color: accentColor, width: 0.5),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Total ${isExpense ? "Expenses" : "Income"}', style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
                  pw.SizedBox(height: 4),
                  pw.Text('$currency${NumberFormat('#,##0.00').format(total)}', style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold, color: accentColor)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Categories', style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
                  pw.SizedBox(height: 4),
                  pw.Text('${items.length}', style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
                ],
              ),
            ],
          ),
        ),

        pw.SizedBox(height: 24),
        pw.Text('Category Breakdown', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 12),

        // Table
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          columnWidths: {
            0: const pw.FixedColumnWidth(30),
            1: const pw.FlexColumnWidth(3),
            2: const pw.FlexColumnWidth(2),
            3: const pw.FlexColumnWidth(1.5),
          },
          children: [
            // Header row
            pw.TableRow(
              decoration: pw.BoxDecoration(color: headerGradientEnd),
              children: [
                _pdfCell('#', isHeader: true),
                _pdfCell('Category', isHeader: true),
                _pdfCell('Amount', isHeader: true, align: pw.TextAlign.right),
                _pdfCell('Share', isHeader: true, align: pw.TextAlign.right),
              ],
            ),
            // Data rows
            ...items.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              final percent = (item.value / total * 100).toStringAsFixed(1);
              final isEven = idx % 2 == 0;
              return pw.TableRow(
                decoration: pw.BoxDecoration(color: isEven ? PdfColors.white : PdfColor.fromHex('#F9FAFB')),
                children: [
                  _pdfCell('${idx + 1}', color: PdfColors.grey600),
                  _pdfCell(item.key),
                  _pdfCell('$currency${NumberFormat('#,##0.00').format(item.value)}', align: pw.TextAlign.right, color: accentColor),
                  _pdfCell('$percent%', align: pw.TextAlign.right, color: PdfColors.grey700),
                ],
              );
            }),
            // Total row
            pw.TableRow(
              decoration: pw.BoxDecoration(color: accentLight),
              children: [
                _pdfCell('', isBold: true),
                _pdfCell('Total', isBold: true),
                _pdfCell('$currency${NumberFormat('#,##0.00').format(total)}', align: pw.TextAlign.right, isBold: true, color: accentColor),
                _pdfCell('100%', align: pw.TextAlign.right, isBold: true),
              ],
            ),
          ],
        ),

        pw.SizedBox(height: 24),

        // Top categories visual bars
        pw.Text('Top Categories', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 10),
        ...items.take(5).map((item) {
          final percent = total > 0 ? item.value / total : 0.0;
          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(item.key, style: const pw.TextStyle(fontSize: 10)),
                    pw.Text('${(percent * 100).toStringAsFixed(1)}%', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                  ],
                ),
                pw.SizedBox(height: 3),
                pw.Stack(
                  children: [
                    pw.Container(
                      height: 8,
                      width: double.infinity,
                      decoration: pw.BoxDecoration(color: PdfColors.grey200, borderRadius: pw.BorderRadius.circular(4)),
                    ),
                    pw.Container(
                      height: 8,
                      width: 400 * percent.clamp(0.02, 1.0),
                      decoration: pw.BoxDecoration(color: accentColor, borderRadius: pw.BorderRadius.circular(4)),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),

        pw.SizedBox(height: 30),
        pw.Divider(color: PdfColors.grey300),
        pw.SizedBox(height: 8),
        pw.Text(
          'This report was auto-generated by Expense Manager app, developed by Vybix Dev Studio. For support, contact vybixcreations@gmail.com.',
          style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500, fontStyle: pw.FontStyle.italic),
        ),
      ],
    ));

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  pw.Widget _pdfCell(String text, {bool isHeader = false, bool isBold = false, pw.TextAlign align = pw.TextAlign.left, PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: isHeader ? 10 : 9,
          fontWeight: (isHeader || isBold) ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: isHeader ? PdfColors.white : (color ?? PdfColors.grey800),
        ),
      ),
    );
  }
}

class _ToggleItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDark;
  const _ToggleItem({required this.label, required this.isSelected, required this.onTap, required this.isDark});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(child: Text(label, style: TextStyle(color: isSelected ? Colors.white : (isDark ? Colors.grey : Colors.black54), fontWeight: FontWeight.bold))),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color color;
  const _TabItem({required this.label, required this.isSelected, required this.onTap, required this.color});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : Colors.transparent),
        ),
        child: Text(label, style: TextStyle(color: isSelected ? color : Colors.grey, fontWeight: FontWeight.bold, fontSize: 13)),
      ),
    );
  }
}
