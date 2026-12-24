import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart'; // DITAMBAH L4

enum Urutan { terbaru, terlama, az, za }

class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final Set<String> _terpilih = {};
  final TextEditingController _cari = TextEditingController();
  Urutan _urutan = Urutan.terbaru;

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  void _toggle(String id) => setState(() {
    if (!_terpilih.remove(id)) _terpilih.add(id);
  });

  List<FotoDokumentasi> _saring(List<FotoDokumentasi> asli) {
    final kata = _cari.text.toLowerCase();
    final hasil = asli
        .where((f) => f.judul.toLowerCase().contains(kata))
        .toList();
    hasil.sort(
      (a, b) => switch (_urutan) {
        Urutan.terbaru => b.waktuAmbil.compareTo(a.waktuAmbil),
        Urutan.terlama => a.waktuAmbil.compareTo(b.waktuAmbil),
        Urutan.az => a.judul.toLowerCase().compareTo(b.judul.toLowerCase()),
        Urutan.za => b.judul.toLowerCase().compareTo(a.judul.toLowerCase()),
      },
    );
    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DokumentasiProvider>();
    final daftar = _saring(provider.daftarFoto);

    return Scaffold(
      appBar: _terpilih.isEmpty ? _appBarBiasa() : _appBarSeleksi(provider),
      body: provider.kosong
          ? const EmptyState()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: TextField(
                    controller: _cari,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Cari judul foto',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                Expanded(
                  child: daftar.isEmpty
                      ? const Center(child: Text('Foto tidak ditemukan'))
                      : GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 0.85,
                              ),
                          itemCount: daftar.length,
                          itemBuilder: (context, i) =>
                              _itemGaleri(provider, daftar[i]),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: provider.sedangMemuat ? null : _tampilkanPilihanSumber,
        tooltip: 'Tambah foto',
        child: provider.sedangMemuat
            ? const CircularProgressIndicator()
            : const Icon(Icons.add_a_photo),
      ),
    );
  }

  AppBar _appBarBiasa() {
    return AppBar(
      title: const Text('Dokumentasi Lapangan'),
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      actions: [
        PopupMenuButton<Urutan>(
          icon: const Icon(Icons.sort),
          initialValue: _urutan,
          onSelected: (u) => setState(() => _urutan = u),
          itemBuilder: (_) => const [
            PopupMenuItem(value: Urutan.terbaru, child: Text('Terbaru')),
            PopupMenuItem(value: Urutan.terlama, child: Text('Terlama')),
            PopupMenuItem(value: Urutan.az, child: Text('Judul A-Z')),
            PopupMenuItem(value: Urutan.za, child: Text('Judul Z-A')),
          ],
        ),
      ],
    );
  }

  AppBar _appBarSeleksi(DokumentasiProvider provider) {
    return AppBar(
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: () => setState(_terpilih.clear),
      ),
      title: Text('${_terpilih.length} dipilih'),
      actions: [
        IconButton(
          icon: const Icon(Icons.delete),
          onPressed: () async {
            final yakin = await _konfirmasiHapus(
              'Hapus ${_terpilih.length} foto terpilih?',
            );
            if (!yakin || !mounted) return;
            provider.hapusBanyak(_terpilih);
            setState(_terpilih.clear);
          },
        ),
        if (_terpilih.length == 1)
          PopupMenuButton<String>(
            onSelected: (pilihan) {
              final foto = provider.daftarFoto.firstWhere(
                (f) => f.id == _terpilih.first,
              );
              setState(_terpilih.clear);
              if (pilihan == 'ubah') {
                _ubahJudul(foto);
              } else {
                _bukaDetail(foto);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'ubah', child: Text('Ubah Judul')),
              PopupMenuItem(value: 'detail', child: Text('Lihat Detail')),
            ],
          ),
      ],
    );
  }

  Widget _itemGaleri(DokumentasiProvider provider, FotoDokumentasi foto) {
    return Dismissible(
      key: ValueKey(foto.id),
      direction: _terpilih.isEmpty
          ? DismissDirection.endToStart
          : DismissDirection.none,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) =>
          _konfirmasiHapus('Hapus foto "${foto.judul}" dari galeri?'),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Foto "${foto.judul}" dihapus')));
      },
      child: FotoCard(
        foto: foto,
        terpilih: _terpilih.contains(foto.id),
        onTap: () => _terpilih.isEmpty ? _bukaDetail(foto) : _toggle(foto.id),
        onLongPress: () => _toggle(foto.id),
      ),
    );
  }

  void _bukaDetail(FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }

  Future<void> _ubahJudul(FotoDokumentasi foto) async {
    final provider = context.read<DokumentasiProvider>();
    final judulBaru = await showDialog<String>(
      context: context,
      builder: (_) => DialogUbahJudul(judulAwal: foto.judul),
    );
    if (judulBaru != null) provider.ubahJudul(foto.id, judulBaru);
  }

  Future<bool> _konfirmasiHapus(String pesan) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text(pesan),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  void _tampilkanPilihanSumber() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(dariKamera: false);
              },
            ),
            // DITAMBAH L4: menu pratinjau kamera langsung
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Pratinjau Kamera Langsung'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const KameraPreviewScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahFoto({required bool dariKamera}) async {
    final status = dariKamera ? await mintaIzinKamera() : StatusIzin.diizinkan;
    if (!mounted) return;

    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan();
      return;
    }

    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan() async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }
}

class DialogUbahJudul extends StatefulWidget {
  const DialogUbahJudul({super.key, required this.judulAwal});
  final String judulAwal;

  @override
  State<DialogUbahJudul> createState() => _DialogUbahJudulState();
}

class _DialogUbahJudulState extends State<DialogUbahJudul> {
  late final _controller = TextEditingController(text: widget.judulAwal);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Judul'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(errorText: _error),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () {
            final judul = _controller.text.trim();
            if (judul.isEmpty) {
              setState(() => _error = 'Judul tidak boleh kosong');
            } else {
              Navigator.pop(context, judul);
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
