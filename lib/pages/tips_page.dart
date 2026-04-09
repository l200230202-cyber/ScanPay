import 'package:flutter/material.dart';

class TipsPage extends StatelessWidget {
  const TipsPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Data tips yang lebih lengkap dengan deskripsi dan ikon
    final List<Map<String, dynamic>> tips = [
      {
        "title": "Metode 50/30/20",
        "desc": "Sediakan 50% untuk kebutuhan, 30% keinginan, dan 20% tabungan/investasi.",
        "icon": Icons.pie_chart,
        "color": Colors.blue,
      },
      {
        "title": "Evaluasi Jajan",
        "desc": "Cek riwayat ScanPay kamu. Kurangi jajan kecil yang jika ditotal ternyata besar.",
        "icon": Icons.fastfood,
        "color": Colors.orange,
      },
      {
        "title": "Catat Real-Time",
        "desc": "Langsung scan struk setelah belanja agar tidak ada pengeluaran yang terlewat.",
        "icon": Icons.qr_code_scanner,
        "color": Colors.green,
      },
      {
        "title": "Masak di Rumah",
        "desc": "Membawa bekal ke kampus/kantor bisa menghemat pengeluaran makan hingga 40%.",
        "icon": Icons.restaurant,
        "color": Colors.redAccent,
      },
      {
        "title": "Dana Darurat",
        "desc": "Sisihkan sedikit uang setiap hari untuk pengeluaran tak terduga.",
        "icon": Icons.savings,
        "color": Colors.purple,
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: const Text("Tips Keuangan", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: tips.length,
        itemBuilder: (context, i) {
          final item = tips[i];
          return Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Ikon dengan background lingkaran warna-warni
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: item['color'].withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(item['icon'], color: item['color'], size: 28),
                  ),
                  const SizedBox(width: 16),

                  // Teks Judul dan Deskripsi
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['title'],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item['desc'],
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}