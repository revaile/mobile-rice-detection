import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

void main() => runApp(const RiceApp());

class RiceApp extends StatelessWidget {
  const RiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF356B42);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Deteksi Kematangan Padi',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        scaffoldBackgroundColor: const Color(0xFFF7F8F3),
        useMaterial3: true,
      ),
      home: const DetectionPage(),
    );
  }
}

class DetectionPage extends StatefulWidget {
  const DetectionPage({super.key});

  @override
  State<DetectionPage> createState() => _DetectionPageState();
}

class _DetectionPageState extends State<DetectionPage> {
  static const _apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://192.168.1.8:8000');
  XFile? _photo;
  Uint8List? _photoBytes;
  String? _result;
  String? _recommendation;
  double? _confidence;
  bool _loading = false;

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final photo = await ImagePicker().pickImage(source: source);
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      setState(() { _photo = photo; _photoBytes = bytes; _result = null; _confidence = null; _recommendation = null; });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal membuka kamera atau galeri. Periksa izin aplikasi.')));
    }
  }

  Future<void> _detect() async {
    if (_photo == null || _photoBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih foto terlebih dahulu.')));
      return;
    }
    setState(() { _loading = true; _result = null; _recommendation = null; });
    try {
      final request = http.MultipartRequest('POST', Uri.parse('$_apiUrl/predict'));
      request.files.add(http.MultipartFile.fromBytes('file', _photoBytes!, filename: _photo!.name));
      final response = await http.Response.fromStream(await request.send()).timeout(const Duration(seconds: 60));
      if (response.statusCode != 200) throw Exception('Server: ${response.statusCode}');
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() { _result = data['label'] as String; _confidence = (data['confidence'] as num).toDouble(); _recommendation = data['recommendation'] as String?; });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghubungi server: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF356B42);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F8F3),
        title: const Row(
          children: [
            Icon(Icons.grass_rounded, color: green),
            SizedBox(width: 9),
            Text('CekPadi', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 32),
              children: [
                const Text(
                  'Deteksi Kematangan Padi',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Color(0xFF203526)),
                ),
                const SizedBox(height: 8),
                Text(
                  'Unggah foto tanaman padi untuk mengetahui tingkat kematangannya.',
                  style: TextStyle(fontSize: 15, height: 1.5, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 24),
                Container(
                  height: 230,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF0E7),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFD9E3D6)),
                  ),
                  child: _photoBytes != null ? ClipRRect(borderRadius: BorderRadius.circular(22), child: Image.memory(_photoBytes!, fit: BoxFit.cover)) : const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.image_outlined, size: 54, color: green),
                      SizedBox(height: 12),
                      Text('Foto padi akan tampil di sini', style: TextStyle(color: Color(0xFF596B5B))),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _loading ? null : () => _pickPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Pilih Foto'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: green,
                    minimumSize: const Size.fromHeight(50),
                    side: const BorderSide(color: green),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _loading ? null : () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Ambil Foto dengan Kamera'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: green,
                    minimumSize: const Size.fromHeight(50),
                    side: const BorderSide(color: green),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _loading ? null : _detect,
                  icon: const Icon(Icons.search_rounded),
                  label: Text(_loading ? 'Memproses...' : 'Deteksi Kematangan'),
                  style: FilledButton.styleFrom(
                    backgroundColor: green,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                if (_result != null) ...[
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F2E5),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: green,
                          child: Icon(Icons.check, color: Colors.white),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Hasil deteksi', style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                              Text(_result!, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: green)),
                              if (_confidence != null) Text('Keyakinan: ${(_confidence! * 100).toStringAsFixed(1)}%'),
                              if (_recommendation != null && _recommendation!.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                const Text('Rekomendasi', style: TextStyle(fontWeight: FontWeight.w600)),
                                Text(_recommendation!),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                const Text('Kategori kematangan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 10),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _CategoryChip(label: 'Tidak matang', color: Color(0xFF6C9A5B)),
                    _CategoryChip(label: 'Matang', color: Color(0xFFB97B32)),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Gunakan foto padi. Model selalu memilih salah satu dari dua kategori.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Chip(
        avatar: CircleAvatar(backgroundColor: color, radius: 5),
        label: Text(label),
        backgroundColor: Colors.white,
        side: BorderSide(color: Colors.grey.shade200),
        labelStyle: const TextStyle(fontSize: 12),
      );
}
