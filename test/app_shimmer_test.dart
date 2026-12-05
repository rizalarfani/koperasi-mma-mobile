import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koperasi/app/core/components/app_shimmer.dart';

void main() {
  testWidgets('ShimmerList menampilkan jumlah item yang diminta', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ShimmerList(itemCount: 4)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500)); // animasi shimmer berjalan

    expect(find.byType(ShimmerListItem), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ShimmerCard & ShimmerLines dirender tanpa error', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(children: [ShimmerCard(), ShimmerLines(lines: 3)]),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(ShimmerBox), findsNWidgets(4)); // 1 kartu + 3 garis
    expect(tester.takeException(), isNull);
  });
}
