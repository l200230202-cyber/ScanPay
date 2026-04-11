import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/expense.dart';
import '../services/db_service.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  File? image;
  List<String> detectedItems = [];
  double totalAmount = 0;
  String storeName = "";
  bool isScanned = false;
  bool isLoading = false;

  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.camera);
    if (picked != null) {
      setState(() {
        image = File(picked.path);
        isLoading = true;
      });
      await scanText();
    }
  }

  Future<void> scanText() async {
    final inputImage = InputImage.fromFile(image!);
    final textRecognizer = TextRecognizer();
    final recognizedText = await textRecognizer.processImage(inputImage);

    analyzeReceipt(recognizedText.text.split('\n'));

    setState(() {
      isScanned = true;
      isLoading = false;
    });
    textRecognizer.close();
  }

  // 🧠 LOGIKA PERBAIKAN AKURASI (ANTI-NOISE)
  void analyzeReceipt(List<String> lines) {
    detectedItems.clear();
    double foundTotal = 0;

    // Mencari nama toko
    storeName = "Toko";
    for (var l in lines) {
      if (l.length > 3 && !RegExp(r'\d').hasMatch(l)) {
        storeName = l.trim();
        break;
      }
    }

    for (var rawLine in lines) {
      String line = rawLine.toLowerCase().trim();
      if (line.isEmpty) continue;

      // Filter Total
      if ((line.contains('total') || line.contains('jumlah') || line.contains('grand')) &&
          !line.contains('item') && !line.contains('qty') && !line.contains('kembali')) {

        double val = extractSmartNumeric(line);
        if (val > 0) foundTotal = val;
      }

      // Filter Item
      if (RegExp(r'[a-zA-Z]').hasMatch(line) && RegExp(r'\d').hasMatch(line)) {
        if (!line.contains(':') &&
            !line.contains('v.20') &&
            !line.contains('telp') &&
            !line.contains('www') &&
            line.length > 5) {

          String formatted = formatLineItem(rawLine);
          if (formatted.isNotEmpty && formatted.contains(': Rp')) {
            detectedItems.add(formatted);
          }
        }
      }
    }

    if (foundTotal == 0) foundTotal = getFallbackMax(lines);
    setState(() { totalAmount = foundTotal; });
  }

  String formatLineItem(String raw) {
    final RegExp priceRegex = RegExp(r'(\d{3,})');
    final matches = priceRegex.allMatches(raw).toList();

    if (matches.isNotEmpty) {
      String lastPrice = matches.last.group(0)!;
      int pricePos = matches.last.start;

      String name = raw.substring(0, pricePos).trim();

      if (name.length < 3 || name.toLowerCase().contains('total')) return "";

      return "$name : Rp $lastPrice";
    }
    return "";
  }

  double extractSmartNumeric(String text) {
    String cleaned = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return 0;
    double val = double.tryParse(cleaned) ?? 0;
    return val >= 500 ? val : 0;
  }

  double getFallbackMax(List<String> lines) {
    double max = 0;
    for (var line in lines) {
      if (line.toLowerCase().contains('tunai') || line.toLowerCase().contains('cash') || line.contains(':')) continue;
      double val = extractSmartNumeric(line);
      if (val > max && val < 5000000) max = val;
    }
    return max;
  }

  Future<void> saveData() async {
    await DBService.insertExpense(Expense(
      amount: totalAmount,
      date: DateTime.now().toIso8601String(),
      store: storeName,
      category: "Belanja",
      items: detectedItems.join("\n"),
    ));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Text("Scan Struk", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (!isScanned) _buildEmptyState(),
            if (isScanned) _buildResultState(),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.receipt_long_rounded, size: 80, color: Colors.green),
          const SizedBox(height: 20),
          const Text("Foto Struk Anda", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Text("Pastikan struk terlihat jelas dan tidak terlipat.", textAlign: TextAlign.center),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: pickImage,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
              child: const Text("AMBIL FOTO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultState() {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]),
            child: Column(
              children: [
                Text(storeName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const Divider(height: 30),
                const Align(alignment: Alignment.centerLeft, child: Text("Rincian Belanja:", style: TextStyle(color: Colors.grey, fontSize: 12))),
                const SizedBox(height: 8),
                Container(
                  height: 150,
                  decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(10)),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(10),
                    itemCount: detectedItems.length,
                    itemBuilder: (context, i) => Text(detectedItems[i], style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                  ),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: _showEditDialog,
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green.shade200)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("TOTAL", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                        Text("Rp ${totalAmount.toStringAsFixed(0)} ✏️", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.green)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: () => setState(() => isScanned = false), child: const Text("ULANGI"))),
              const SizedBox(width: 10),
              Expanded(child: ElevatedButton(onPressed: saveData, style: ElevatedButton.styleFrom(backgroundColor: Colors.green), child: const Text("SIMPAN DATA", style: TextStyle(color: Colors.white)))),
            ],
          ),
        ],
      ),
    );
  }

  void _showEditDialog() {
    TextEditingController con = TextEditingController(text: totalAmount.toStringAsFixed(0));
    showDialog(context: context, builder: (c) => AlertDialog(
      title: const Text("Koreksi Total"),
      content: TextField(controller: con, keyboardType: TextInputType.number, decoration: const InputDecoration(prefixText: "Rp ")),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text("Batal")),
        TextButton(onPressed: () { setState(() => totalAmount = double.tryParse(con.text) ?? totalAmount); Navigator.pop(c); }, child: const Text("Update")),
      ],
    ));
  }
}