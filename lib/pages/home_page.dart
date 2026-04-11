import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../services/db_service.dart';
import '../models/expense.dart';
import 'scan_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Expense> allData = [];
  List<Expense> filteredData = [];
  double total = 0;
  String currentFilter = "Semua";
  String analysisMessage = "Belum ada transaksi";
  Color analysisColor = Colors.white70;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final data = await DBService.getExpenses();
    if (!mounted) return;

    setState(() {
      allData = data;
      _applyFilter(currentFilter);
      _updateAnalysis(data);
    });
  }

  void _applyFilter(String filter) {
    currentFilter = filter;
    DateTime now = DateTime.now();
    String today = DateFormat('yyyy-MM-dd').format(now);
    String thisMonth = DateFormat('yyyy-MM').format(now);

    setState(() {
      if (filter == "Hari Ini") {
        filteredData = allData.where((e) => e.date.startsWith(today)).toList();
      } else if (filter == "Bulan Ini") {
        filteredData = allData.where((e) => e.date.contains(thisMonth)).toList();
      } else {
        filteredData = allData;
      }
      total = filteredData.fold(0, (sum, item) => sum + item.amount);
    });
  }

  void _updateAnalysis(List<Expense> data) {
    if (data.isEmpty) return;
    if (data.length >= 2) {
      double latest = data[0].amount;
      double previous = data[1].amount;
      if (latest > previous) {
        analysisMessage = "⚠️ Pengeluaran naik dari transaksi terakhir!";
        analysisColor = Colors.orangeAccent;
      } else if (latest < previous) {
        analysisMessage = "🎉 Mantap! Anda lebih hemat hari ini.";
        analysisColor = Colors.lightBlueAccent;
      } else {
        analysisMessage = "Pengeluaran stabil dibanding sebelumnya.";
        analysisColor = Colors.white70;
      }
    } else {
      analysisMessage = "Mulai scan struk untuk pantau keuanganmu!";
      analysisColor = Colors.white70;
    }
  }

  Future<void> _generatePdf() async {
    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text("LAPORAN PENGELUARAN SCANPAY", style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          pw.Text("Periode: $currentFilter"),
          pw.Text("Dicetak pada: ${DateFormat('dd MMM yyyy').format(DateTime.now())}"),
          pw.Divider(),
          pw.TableHelper.fromTextArray(
            headers: ['Tanggal', 'Toko', 'Total'],
            data: filteredData.map((e) => [
              e.date.split('T')[0],
              e.store ?? "-",
              formatRupiah(e.amount)
            ]).toList(),
          ),
          pw.SizedBox(height: 20),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text("Total: ${formatRupiah(total)}", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ),
        ],
      ),
    ));
    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  void _showDetailDialog(Expense expense) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(expense.store ?? "Toko", style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(expense.date.split('T')[0], style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(),
            const Text("Detail Item:", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Container(
              constraints: const BoxConstraints(maxHeight: 200),
              child: SingleChildScrollView(
                child: Text(expense.items == null || expense.items!.isEmpty
                    ? "Tidak ada detail barang."
                    : expense.items!),
              ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("TOTAL", style: TextStyle(fontWeight: FontWeight.bold)),
                Text(formatRupiah(expense.amount),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 18)),
              ],
            ),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Tutup"))],
      ),
    );
  }

  void _showActionDialog(Expense expense) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          ListTile(
            leading: const Icon(Icons.edit, color: Colors.blue),
            title: const Text("Edit Transaksi"),
            onTap: () {
              Navigator.pop(context);
              _showEditDialog(expense);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text("Hapus Transaksi"),
            onTap: () async {
              await DBService.deleteExpense(expense.id!);
              if (mounted) Navigator.pop(context);
              load();
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  void _showEditDialog(Expense expense) {
    TextEditingController storeCon = TextEditingController(text: expense.store);
    TextEditingController amountCon = TextEditingController(text: expense.amount.toStringAsFixed(0));

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Update Data"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: storeCon, decoration: const InputDecoration(labelText: "Nama Toko")),
            TextField(controller: amountCon, decoration: const InputDecoration(labelText: "Nominal"), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            onPressed: () async {
              final updated = Expense(
                id: expense.id,
                store: storeCon.text,
                amount: double.tryParse(amountCon.text) ?? expense.amount,
                date: expense.date,
                category: expense.category,
                items: expense.items,
              );
              await DBService.updateExpense(updated);
              if (mounted) Navigator.pop(context);
              load();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text("Simpan", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String formatRupiah(double amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  List<FlSpot> getSpots() {
    List<Expense> sorted = filteredData.reversed.toList();
    return List.generate(sorted.length, (i) => FlSpot(i.toDouble(), sorted[i].amount));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 80,
            floating: true,
            pinned: true,
            backgroundColor: Colors.white,
            elevation: 0,
            flexibleSpace: const FlexibleSpaceBar(
              title: Text("ScanPay", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 20)),
              titlePadding: EdgeInsets.only(left: 20, bottom: 16),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
                onPressed: filteredData.isEmpty ? null : _generatePdf,
              ),
              IconButton(
                onPressed: () async {
                  await DBService.deleteAll();
                  load();
                },
                icon: const Icon(Icons.delete_sweep_outlined, color: Colors.grey),
              ),
              const SizedBox(width: 10),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF43A047)]),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Total Pengeluaran ($currentFilter)", style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 8),
                        Text(formatRupiah(total), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        Text(analysisMessage, style: TextStyle(color: analysisColor, fontSize: 13, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: ["Semua", "Hari Ini", "Bulan Ini"].map((f) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(f),
                        selected: currentFilter == f,
                        selectedColor: Colors.green,
                        labelStyle: TextStyle(color: currentFilter == f ? Colors.white : Colors.black),
                        onSelected: (selected) { if (selected) _applyFilter(f); },
                      ),
                    )).toList(),
                  ),
                  const SizedBox(height: 20),
                  const Text("Tren Pengeluaran", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Container(
                    height: 240,
                    width: double.infinity,
                    padding: const EdgeInsets.only(top: 24, right: 20, left: 0, bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
                    ),
                    child: filteredData.isEmpty
                        ? const Center(child: Text("Belum ada data"))
                        : LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 45,
                              getTitlesWidget: (value, meta) {
                                if (value == meta.max || value == meta.min) return const SizedBox();
                                return Text(
                                  value >= 1000 ? '${(value / 1000).toStringAsFixed(0)}k' : value.toStringAsFixed(0),
                                  style: TextStyle(color: Colors.grey.shade400, fontSize: 10),
                                );
                              },
                            ),
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: getSpots(),
                            isCurved: true,
                            color: const Color(0xFF2E7D32),
                            barWidth: 4,
                            dotData: const FlDotData(show: true),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                colors: [const Color(0xFF2E7D32).withOpacity(0.2), Colors.transparent],
                                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  const Text("Riwayat Transaksi", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          // LIST TRANSAKSI (MODIFIED TO SHOW ITEMS PREVIEW)
          filteredData.isEmpty
              ? const SliverToBoxAdapter(child: Center(child: Text("\nKosong")))
              : SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  final e = filteredData[index];
                  return GestureDetector(
                    onTap: () => _showDetailDialog(e),
                    onLongPress: () => _showActionDialog(e),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)]
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start, // Align to top
                        children: [
                          CircleAvatar(
                              backgroundColor: Colors.green.shade50,
                              child: const Icon(Icons.receipt_long, color: Colors.green, size: 20)
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // STORE NAME
                                Text(e.store ?? "Toko", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                const SizedBox(height: 4),

                                // ITEM PREVIEW (FITUR BARU)
                                Text(
                                  e.items == null || e.items!.isEmpty
                                      ? "Tidak ada rincian barang"
                                      : e.items!.replaceAll('\n', ', '),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                ),
                                const SizedBox(height: 6),

                                // DATE
                                Text(e.date.split('T').first, style: const TextStyle(color: Colors.grey, fontSize: 10)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          // AMOUNT
                          Text(formatRupiah(e.amount), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                        ],
                      ),
                    ),
                  );
                },
                childCount: filteredData.length,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (context) => const ScanPage()));
          load();
        },
        backgroundColor: Colors.black,
        label: const Text("SCAN STRUK", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1)),
        icon: const Icon(Icons.add_a_photo_rounded),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}