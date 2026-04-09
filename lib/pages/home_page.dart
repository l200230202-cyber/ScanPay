import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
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
  double total = 0;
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

    double currentTotal = 0;
    String message = "Mulai scan struk untuk pantau keuanganmu!";
    Color msgColor = Colors.white70;

    if (data.isNotEmpty) {
      currentTotal = data.fold(0, (sum, item) => sum + item.amount);
      if (data.length >= 2) {
        double latest = data[0].amount;
        double previous = data[1].amount;
        if (latest > previous) {
          message = "⚠️ Pengeluaran naik dari transaksi terakhir!";
          msgColor = Colors.orangeAccent;
        } else if (latest < previous) {
          message = "🎉 Mantap! Anda lebih hemat hari ini.";
          msgColor = Colors.lightBlueAccent;
        } else {
          message = "Pengeluaran stabil dibanding sebelumnya.";
          msgColor = Colors.white70;
        }
      }
    }

    setState(() {
      allData = data;
      total = currentTotal;
      analysisMessage = message;
      analysisColor = msgColor;
    });
  }

  String formatRupiah(double amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  List<FlSpot> getSpots() {
    // Balik urutan agar data lama di kiri dan data baru di kanan
    List<Expense> sorted = allData.reversed.toList();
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
                onPressed: () async {
                  await DBService.deleteAll();
                  load();
                },
                icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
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
                  // --- CARD TOTAL ---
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
                        const Text("Total Pengeluaran", style: TextStyle(color: Colors.white70)),
                        const SizedBox(height: 8),
                        Text(formatRupiah(total), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        Text(analysisMessage, style: TextStyle(color: analysisColor, fontSize: 13, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // --- SECTION GRAFIK (YANG DIPERBAIKI) ---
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
                    child: allData.isEmpty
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
                            curveSmoothness: 0.3,
                            color: const Color(0xFF2E7D32),
                            barWidth: 4,
                            isStrokeCapRound: true,
                            dotData: FlDotData(
                              show: true,
                              getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                                radius: 4, color: Colors.white, strokeWidth: 3, strokeColor: const Color(0xFF2E7D32),
                              ),
                            ),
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
                  const Text("Riwayat Transaksi", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          allData.isEmpty
              ? const SliverToBoxAdapter(child: Center(child: Text("\nKosong")))
              : SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  final e = allData[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      children: [
                        CircleAvatar(backgroundColor: Colors.green.shade50, child: const Icon(Icons.receipt_long, color: Colors.green, size: 20)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.store ?? "Toko", style: const TextStyle(fontWeight: FontWeight.bold)),
                              Text(e.date.split('T').first, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                            ],
                          ),
                        ),
                        Text(formatRupiah(e.amount), style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  );
                },
                childCount: allData.length,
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