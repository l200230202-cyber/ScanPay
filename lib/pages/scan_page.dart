import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/expense.dart';
import '../services/db_service.dart';

// ─── DESIGN TOKENS (Sesuai dengan UI referensi Orange & Light Theme) ─────────
const _bgLight    = Color(0xFFFFF5F1); // Krem/Peach sangat muda khas referensi
const _bgCard     = Colors.white;      // Kartu & kontainer putih bersih
const _bgItem     = Color(0xFFF9FAFB); // Abu-abu sangat muda untuk item list
const _borderCol  = Color(0xFFF0F0F2); // Batas tipis lembut
const _accent     = Color(0xFFFF451A); // Oranye terang menyala khas referensi
const _textPri    = Color(0xFF1A1A1C); // Teks utama gelap/hitam
const _textSec    = Color(0xFF7D7E84); // Teks sekunder abu-abu
const _textMuted  = Color(0xFFC1C2C7); // Teks pudar

// ─── Data Models ─────────────────────────────────────────────────────────────
class ReceiptItem {
  final String name;
  final double price;
  ReceiptItem(this.name, this.price);
}

class ScanResult {
  final String storeName;
  final List<ReceiptItem> items;
  final double total;
  final double confidence; // 0.0 – 1.0
  ScanResult({
    required this.storeName,
    required this.items,
    required this.total,
    required this.confidence,
  });
}

// ─── Scan Page ───────────────────────────────────────────────────────────────
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _picker = ImagePicker();
  File? _image;
  bool _isLoading = false;
  ScanResult? _result;

  // Controllers untuk form review data hasil scan
  final _storeCtrl = TextEditingController();
  final _totalCtrl = TextEditingController();
  String _selectedCategory = 'Makanan';

  final List<String> _categories = ['Makanan', 'Transport', 'Belanja', 'Kesehatan', 'Lainnya'];

  @override
  void dispose() {
    _storeCtrl.dispose();
    _totalCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 85);
      if (picked == null) return;

      setState(() {
        _image = File(picked.path);
        _isLoading = true;
        _result = null;
      });

      final scanRes = await _processReceipt(_image!);

      setState(() {
        _result = scanRes;
        _storeCtrl.text = scanRes.storeName;
        _totalCtrl.text = scanRes.total.toStringAsFixed(0);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses gambar: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _saveExpense() async {
    if (_storeCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama toko tidak boleh kosong'), backgroundColor: Colors.orange),
      );
      return;
    }
    final amt = double.tryParse(_totalCtrl.text) ?? 0.0;
    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Total nominal harus valid'), backgroundColor: Colors.orange),
      );
      return;
    }

    // Susun string rincian item belanjaan
    String itemsBuffer = '';
    if (_result != null && _result!.items.isNotEmpty) {
      itemsBuffer = _result!.items.map((i) => '• ${i.name} : Rp ${i.price.toStringAsFixed(0)}').join('\n'); //
    }

    final exp = Expense(
      store: _storeCtrl.text.trim(),
      amount: amt,
      date: DateTime.now().toIso8601String(),
      category: _selectedCategory,
      items: itemsBuffer.isNotEmpty ? itemsBuffer : 'Struk dipindai secara instan.',
    );

    await DBService.insertExpense(exp);
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaksi berhasil disimpan!'), backgroundColor: Colors.green),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _textPri, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pindai Struk',
          style: TextStyle(color: _textPri, fontWeight: FontWeight.w800, fontSize: 16),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(_accent)))
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSourceSelectors(),
                  const SizedBox(height: 20),
                  if (_image != null) _buildImagePreview(),
                  if (_result != null) ...[
                    const SizedBox(height: 24),
                    _buildResultFormCard(),
                  ],
                  const SizedBox(height: 100),
                ],
              ),
            ),
    );
  }

  Widget _buildSourceSelectors() {
    return Row(
      children: [
        Expanded(
          child: _SourceButton(
            icon: Icons.camera_alt_rounded,
            label: 'Ambil Kamera',
            onTap: () => _pickImage(ImageSource.camera),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _SourceButton(
            icon: Icons.photo_library_rounded,
            label: 'Dari Galeri',
            onTap: () => _pickImage(ImageSource.gallery),
          ),
        ),
      ],
    );
  }

  Widget _buildImagePreview() {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderCol),
        boxShadow: [
          BoxShadow(color: _accent.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(_image!, fit: BoxFit.cover),
          // PERBAIKAN: Properti gradient sudah dipindahkan dengan benar ke dalam BoxDecoration
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.black.withOpacity(0.4), Colors.transparent],
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
              ),
            ),
          ),
          const Positioned(
            bottom: 12, left: 16,
            child: Row(
              children: [
                Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 16),
                SizedBox(width: 6),
                Text('Gambar Berhasil Dimuat', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildResultFormCard() {
    final pct = ((_result?.confidence ?? 0.0) * 100).toStringAsFixed(0);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _borderCol),
        boxShadow: [
          BoxShadow(color: _accent.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('HASIL ANALISIS STRUK',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.0, color: _textSec)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: _accent.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                child: Text('Akurasi $pct%', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _accent)),
              )
            ],
          ),
          const SizedBox(height: 18),
          _buildField(controller: _storeCtrl, label: 'Nama Toko / Merchant', icon: Icons.storefront_outlined),
          const SizedBox(height: 14),
          _buildField(controller: _totalCtrl, label: 'Total Pembayaran (Nominal)', icon: Icons.payments_outlined, isNumber: true),
          const SizedBox(height: 18),
          const Text('Pilih Kategori Pengeluaran', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _textSec)),
          const SizedBox(height: 8),
          _buildCategoryDropdown(),
          const SizedBox(height: 20),
          if (_result!.items.isNotEmpty) ...[
            const Divider(color: _borderCol, height: 1),
            const SizedBox(height: 16),
            const Text('Item Belanja Terdeteksi', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _textSec)),
            const SizedBox(height: 10),
            ..._result!.items.map((i) => _buildItemRow(i)),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _saveExpense,
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Text('Simpan ke Riwayat', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isNumber = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: _textPri, fontSize: 14, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _textSec, fontSize: 12, fontWeight: FontWeight.w500),
        prefixIcon: Icon(icon, color: _textSec, size: 18),
        filled: true,
        fillColor: _bgLight,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _accent, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: _bgLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCategory,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _textSec),
          dropdownColor: _bgCard,
          items: _categories.map((String val) {
            return DropdownMenuItem<String>(
              value: val,
              child: Text(val, style: const TextStyle(color: _textPri, fontSize: 13, fontWeight: FontWeight.w600)),
            );
          }).toList(),
          onChanged: (newVal) {
            if (newVal != null) setState(() => _selectedCategory = newVal);
          },
        ),
      ),
    );
  }

  Widget _buildItemRow(ReceiptItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: _bgItem, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(item.name,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _textPri, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 10),
          Text('Rp ${item.price.toStringAsFixed(0)}',
              style: const TextStyle(color: _accent, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  // ─── ALGORITMA PARSING STRUK (TETAP UTUH & TIDAK DIUBAH) ────────────────────
  Future<ScanResult> _processReceipt(File imgFile) async {
    final inputImage = InputImage.fromFile(imgFile);
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
    await textRecognizer.close();

    String storeName = "Outlet Tidak Diketahui";
    List<ReceiptItem> items = [];
    double calculatedTotal = 0.0;
    double maxNumericFound = 0.0;

    List<String> lines = [];
    for (TextBlock block in recognizedText.blocks) {
      for (TextLine line in block.lines) {
        lines.add(line.text);
      }
    }

    if (lines.isNotEmpty) {
      for (int i = 0; i < lines.length && i < 4; i++) {
        final txt = lines[i].trim();
        if (txt.length > 3 &&
            !txt.toLowerCase().contains('tgl') &&
            !txt.toLowerCase().contains('202') &&
            !txt.contains('/') &&
            !txt.contains(':')) {
          storeName = txt;
          break;
        }
      }
    }

    maxNumericFound = _fallbackMaxNumeric(lines);

    final lineItemReg = RegExp(r'(.*?)\s+(\d[\d.,]*\d|\d)$');

    for (final line in lines) {
      final clean = line.trim();
      final lower = clean.toLowerCase();

      if (lower.contains('total') ||
          lower.contains('grand') ||
          lower.contains('jumlah') ||
          lower.contains('subtotal') ||
          lower.contains('bayar') ||
          lower.contains('cash') ||
          lower.contains('tunai') ||
          lower.contains('kembali') ||
          lower.contains('pajak') ||
          lower.contains('tax') ||
          lower.contains('items')) {
        
        if (lower.startsWith('total') || lower.startsWith('grand total') || lower.startsWith('jumlah h')) {
          final nums = _extractAllNumbers(clean);
          if (nums.isNotEmpty) {
            final possibleTotal = nums.last;
            if (possibleTotal > calculatedTotal && possibleTotal <= maxNumericFound) {
              calculatedTotal = possibleTotal;
            }
          }
        }
        continue;
      }

      final match = lineItemReg.firstMatch(clean);
      if (match != null) {
        final namePart = match.group(1)!.trim();
        final priceStr = match.group(2)!;

        final normPrice = priceStr.replaceAll(RegExp(r'[.,](?=\\d{3})'), '').replaceAll(',', '.');
        final priceVal = double.tryParse(normPrice);

        if (priceVal != null && priceVal > 100 && priceVal < maxNumericFound && namePart.length > 2) {
          items.add(ReceiptItem(namePart, priceVal)); //
        }
      }
    }

    if (calculatedTotal == 0) {
      calculatedTotal = maxNumericFound;
    }

    double conf = _calcConfidence(items, calculatedTotal);

    return ScanResult(
      storeName: storeName,
      items: items,
      total: calculatedTotal,
      confidence: conf,
    );
  }

  static List<double> _extractAllNumbers(String text) {
    List<double> result = [];
    final matches = RegExp(r'\d[\d.,]*\d|\d').allMatches(text);
    for (final m in matches) {
      final raw = m.group(0)!;
      final norm = raw.replaceAll(RegExp(r'[.,](?=\d{3})'), '').replaceAll(',', '.');
      final val = double.tryParse(norm);
      if (val != null && val >= 1) result.add(val);
    }
    return result;
  }

  static double _fallbackMaxNumeric(List<String> lines) {
    double max = 0;
    for (final line in lines) {
      final lower = line.toLowerCase();
      if (lower.contains('tunai') || lower.contains('cash') || lower.contains('kembali')) continue;
      final nums = _extractAllNumbers(line);
      for (final v in nums) {
        if (v > max && v < 5000000) max = v;
      }
    }
    return max;
  }

  static double _calcConfidence(List<ReceiptItem> items, double total) {
    if (total == 0) return 0.2;
    if (items.isEmpty) return 0.4;
    final sumItems = items.fold(0.0, (s, i) => s + i.price);
    if ((sumItems - total).abs() < 1000) return 0.95;
    if (sumItems <= total && sumItems > 0) return 0.80;
    return 0.65;
  }
}

// ─── SOURCE SELECTION BUTTON WIDGET ──────────────────────────────────────────
class _SourceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SourceButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _bgCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borderCol),
          ),
          child: Column(
            children: [
              Icon(icon, color: _accent, size: 24),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(color: _textPri, fontSize: 12, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}