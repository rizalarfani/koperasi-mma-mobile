import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/utils/app_utils.dart';
import '../../../services/user_service.dart';
import '../models/member_card.dart';

/// Menyimpan gambar PNG ke galeri dengan nama [name] (tanpa ekstensi).
typedef ImageSaver = Future<void> Function(Uint8List png, String name);

class MemberCardController extends GetxController {
  /// [captureImage] dan [saveImage] bisa diganti di tes.
  MemberCardController({
    required this.service,
    Future<Uint8List?> Function()? captureImage,
    ImageSaver? saveImage,
  }) : _saveImage = saveImage ?? saveToGallery {
    _captureImage = captureImage ?? capturePng;
  }

  final UserService service;
  late final Future<Uint8List?> Function() _captureImage;
  final ImageSaver _saveImage;

  /// Menandai [RepaintBoundary] kartu yang disimpan sebagai gambar.
  final cardKey = GlobalKey();

  /// Ketajaman gambar: kartu selebar 360 menjadi sekitar 1080 piksel.
  static const _pixelRatio = 3.0;

  final card = Rxn<MemberCard>();

  /// true sejak awal agar shimmer langsung tampil (tanpa kedipan konten kosong).
  final isLoading = true.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    error.value = null;
    try {
      card.value = await service.getKartuAnggota();
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = 'Terjadi kesalahan tak terduga. Silakan coba lagi.';
    } finally {
      isLoading.value = false;
    }
  }

  /// Gambar PNG kartu seperti yang tampil; `null` bila kartu belum digambar.
  Future<Uint8List?> capturePng() async {
    final boundary = cardKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  static Future<void> saveToGallery(Uint8List png, String name) async {
    // Meminta izin bila perlu; ditolak → putImageBytes melempar GalException.
    if (!await Gal.hasAccess()) await Gal.requestAccess();
    await Gal.putImageBytes(png, name: name);
  }

  /// Menyimpan kartu ke galeri sebagai gambar.
  Future<void> downloadCard() async {
    final current = card.value;
    if (current == null) return;
    final number = (current.nomorAnggota ?? '').replaceAll(
      RegExp(r'[^A-Za-z0-9_-]'),
      '-',
    );
    final name = number.isEmpty ? 'kartu-anggota' : 'kartu-anggota-$number';

    // Hasil: teks kosong = tersimpan; selain itu alasan yang bisa dipahami.
    final problem = await AppUtils.runWithLoading<String>(
      () async {
        try {
          final png = await _captureImage();
          if (png == null) return 'Gambar kartu belum siap. Coba lagi.';
          await _saveImage(png, name);
          return '';
        } on GalException catch (e) {
          return switch (e.type) {
            GalExceptionType.accessDenied =>
              'Izin galeri ditolak. Aktifkan lewat pengaturan ponsel.',
            GalExceptionType.notEnoughSpace => 'Penyimpanan ponsel penuh.',
            _ => 'Gambar gagal disimpan.',
          };
        }
      },
      message: 'Menyiapkan kartu...',
      errorTitle: 'Gagal menyimpan kartu',
    );
    if (problem == null) return; // galat tak terduga sudah ditampilkan
    if (problem.isEmpty) {
      AppUtils.showSuccess('Kartu disimpan ke galeri');
    } else {
      AppUtils.showWarning('Kartu belum disimpan', problem);
    }
  }
}
