import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  String? _pesan;
  bool _sibuk = false;

  @override
  void initState() {
    super.initState();
    _siapkan();
  }

  Future<void> _siapkan() async {
    final status = await mintaIzinKamera();
    if (!mounted) return;
    if (status != StatusIzin.diizinkan) {
      setState(
        () => _pesan = 'Izin kamera ditolak. Aktifkan izin kamera untuk memakai pratinjau.',
      );
      return;
    }
    try {
      final daftar = await availableCameras();
      final controller = CameraController(
        daftar.firstWhere(
          (k) => k.lensDirection == CameraLensDirection.back,
          orElse: () => daftar.first,
        ),
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (e) {
      if (mounted) setState(() => _pesan = 'Kamera tidak bisa dibuka.');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _ambilFoto() async {
    if (_sibuk) return;
    _sibuk = true;
    final provider = context.read<DokumentasiProvider>();
    final hasil = await _controller!.takePicture();
    provider.tambahFoto(FotoDokumentasi.dariPath(hasil.path));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pratinjau Kamera')),
      body: Center(
        child: _pesan != null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_pesan!, textAlign: TextAlign.center),
                    const TextButton(
                      onPressed: bukaPengaturanAplikasi,
                      child: Text('Buka Pengaturan'),
                    ),
                  ],
                ),
              )
            : _controller == null
            ? const CircularProgressIndicator()
            : CameraPreview(_controller!),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _controller == null
          ? null
          : FloatingActionButton(
              onPressed: _ambilFoto,
              child: const Icon(Icons.camera),
            ),
    );
  }
}
