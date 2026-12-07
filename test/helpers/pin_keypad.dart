import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:koperasi/app/modules/pin_entry/bindings/pin_entry_binding.dart';
import 'package:koperasi/app/modules/pin_entry/views/pin_entry_view.dart';
import 'package:koperasi/app/routes/app_pages.dart';

/// Layar PIN asli (dengan binding) untuk didaftarkan di `getPages` tes.
GetPage<dynamic> pinEntryPage() => GetPage(
  name: AppRoutes.pinEntry,
  page: () => const PinEntryView(),
  binding: PinEntryBinding(),
);

/// Mengetik [pin] lewat keypad layar PIN, lalu menunggu pengiriman (overlay
/// loading) selesai.
Future<void> enterPin(WidgetTester tester, String pin) async {
  for (final d in pin.split('')) {
    await tester.tap(
      find.descendant(of: find.byType(PinEntryView), matching: find.text(d)),
    );
    await tester.pump();
  }
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

/// Tombol aksi di lembar konfirmasi (teks yang sama bisa ada di halaman di
/// belakangnya; lembar selalu paling atas).
Finder sheetButton(String text) => find.text(text).last;

/// Penanda layar PIN sedang terbuka.
Finder get pinScreen => find.text('Masukkan PIN Transaksi');

/// Menekan "Batal" di layar PIN.
Future<void> cancelPin(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Batal'));
  await tester.pumpAndSettle();
}
