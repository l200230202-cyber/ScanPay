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
      setState(() { image = File(picked.path); isLoading = true; });
      await scanText();
    }
  }

  Future<void> scanText() async {
    final inputImage = InputImage.fromFile(image!);
    final textRecognizer = TextRecognizer();
    final recognizedText = await textRecognizer.processImage(inputImage);
    analyzeReceipt(recognizedText.text.split('\n'));
    setState(() { isScanned = true; isLoading = false; });
    textRecognizer.close();
  }

  void analyzeReceipt(List<String> lines) {
    detectedItems.clear();
    double foundTotal = 0;
    storeName = lines.isNotEmpty ? lines.first.trim() : "Toko";

    for (var rawLine in lines) {
      String line = rawLine.toLowerCase().trim();
      if (line.isEmpty) continue;

      if ((line.contains('total') || line.contains('netto') || line.contains('bayar')) &&
          !line.contains('tunai') && !line.contains('cash') && !line.contains('kembali')) {
        double val = extractSmartNumeric(line);
        if (val > 0) foundTotal = val;
      }

      if (line.length > 3 && !line.contains('alamat') && !line.contains('telp') && !line.contains('tgl')) {
        detectedItems.add(rawLine.trim());
      }
    }
    if (foundTotal == 0) foundTotal = getFallbackMax(lines);
    totalAmount = foundTotal;
  }

  double extractSmartNumeric(String text) {
    final regex = RegExp(r'(\d+[.,]?\d*[.,]?\d*)');
    final matches = regex.allMatches(text);
    if (matches.isNotEmpty) {
      List<double> candidates = [];
      for (var m in matches) {
        String numericOnly = m.group(0)!.replaceAll('.', '').replaceAll(',', '');
        double val = double.tryParse(numericOnly) ?? 0;
        if (val >= 100) candidates.add(val);
      }
      if (candidates.isNotEmpty) {
        candidates.sort();
        return candidates.last;
      }
    }
    return 0;
  }

  double getFallbackMax(List<String> lines) {
    double max = 0;
    for (var line in lines) {
      if (line.toLowerCase().contains('tunai')) continue;
      double val = extractSmartNumeric(line);
      if (val > max && val < 2000000) max = val;
    }
    return max;
  }

  Future<void> saveData() async {
    await DBService.insertExpense(Expense(
      amount: totalAmount,
      date: DateTime.now().toIso8601String(),
      store: storeName,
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
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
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
          Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20)],
            ),
            child: const Icon(Icons.receipt_long_rounded, size: 80, color: Colors.green),
          ),
          const SizedBox(height: 24),
          const Text("Belum Ada Struk", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text("Ambil foto struk belanja Anda untuk mencatat pengeluaran otomatis.",
              textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              onPressed: pickImage,
              icon: const Icon(Icons.camera_alt_rounded),
              label: const Text("AMBIL FOTO", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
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
          // KARTU HASIL
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
            ),
            child: Column(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 40),
                const SizedBox(height: 12),
                Text(storeName, textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                const Divider(height: 30),

                // DAFTAR ITEM (SCROLLABLE BOX)
                Container(
                  height: 150,
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Color(0xFFF4F6F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListView.builder(
                    itemCount: detectedItems.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text("• ${detectedItems[i]}", style: const TextStyle(fontSize: 12, color: Colors.black87)),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // TOTAL BOX
                GestureDetector(
                  onTap: _showEditDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.green.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("TOTAL", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                        Text("Rp ${totalAmount.toStringAsFixed(0)} ✏️",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.green)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // TOMBOL AKSI
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => isScanned = false),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text("ULANGI", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: saveData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: const Text("SIMPAN", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEditDialog() {
    TextEditingController con = TextEditingController(text: totalAmount.toStringAsFixed(0));
    showDialog(context: context, builder: (c) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text("Koreksi Total"),
      content: TextField(
        controller: con,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(prefixText: "Rp ", border: OutlineInputBorder()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text("Batal")),
        ElevatedButton(
            onPressed: () {
              setState(() => totalAmount = double.tryParse(con.text) ?? totalAmount);
              Navigator.pop(c);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            child: const Text("Update")
        ),
      ],
    ));
  }
}