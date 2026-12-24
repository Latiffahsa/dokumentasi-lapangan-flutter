import 'package:flutter/foundation.dart';

import '../models/foto_dokumentasi.dart';
import '../services/kamera_service.dart';

class DokumentasiProvider extends ChangeNotifier {
  DokumentasiProvider({KameraService? kameraService})
    : _kameraService = kameraService ?? KameraService();

  final KameraService _kameraService;
  final List<FotoDokumentasi> _daftarFoto = [];
  bool _sedangMemuat = false;

  List<FotoDokumentasi> get daftarFoto => List.unmodifiable(_daftarFoto);
  bool get sedangMemuat => _sedangMemuat;
  bool get kosong => _daftarFoto.isEmpty;

  Future<bool> tambahDariKamera() async {
    return _tambahFoto(_kameraService.ambilDariKamera);
  }

  Future<bool> tambahDariGaleri() async {
    return _tambahFoto(_kameraService.pilihDariGaleri);
  }

  Future<bool> _tambahFoto(Future<String?> Function() ambilFoto) async {
    _sedangMemuat = true;
    notifyListeners();
    try {
      final pathFoto = await ambilFoto();
      if (pathFoto == null) return false;
      _daftarFoto.insert(0, FotoDokumentasi.dariPath(pathFoto));
      return true;
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  void hapusFoto(String id) {
    _daftarFoto.removeWhere((foto) => foto.id == id);
    notifyListeners();
  }

  void ubahJudul(String id, String judulBaru) {
    final indeks = _daftarFoto.indexWhere((foto) => foto.id == id);
    if (indeks == -1) return;
    _daftarFoto[indeks] = _daftarFoto[indeks].copyWith(judul: judulBaru);
    notifyListeners();
  }

  void hapusBanyak(Set<String> ids) {
    _daftarFoto.removeWhere((foto) => ids.contains(foto.id));
    notifyListeners();
  }

  // DITAMBAH L4: simpan foto dari pratinjau kamera
  void tambahFoto(FotoDokumentasi foto) {
    _daftarFoto.insert(0, foto);
    notifyListeners();
  }
}
