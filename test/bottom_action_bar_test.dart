import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koperasi/app/core/components/bottom_action_bar.dart';

void main() {
  const childKey = Key('isi-bilah');

  Future<void> pumpBar(WidgetTester tester, {required EdgeInsets padding}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(padding: padding),
            child: const Align(
              alignment: Alignment.bottomCenter,
              child: BottomActionBar(
                child: SizedBox(
                  key: childKey,
                  width: double.infinity,
                  height: 48,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('isi diberi jarak 20 di sisi dan 12 di bawah', (tester) async {
    await pumpBar(tester, padding: EdgeInsets.zero);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final rect = tester.getRect(find.byKey(childKey));

    expect(rect.left, 20);
    expect(rect.right, screen.width - 20);
    expect(rect.bottom, screen.height - 12);
    expect(rect.height, 48);
  });

  testWidgets('menghormati area gestur sistem di bawah (home indicator)', (
    tester,
  ) async {
    await pumpBar(tester, padding: const EdgeInsets.only(bottom: 34));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;

    expect(
      tester.getRect(find.byKey(childKey)).bottom,
      screen.height - 34 - 12,
    );
  });

  testWidgets('tidak menambah jarak atas dari area status bar', (tester) async {
    await pumpBar(tester, padding: const EdgeInsets.only(top: 44));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final rect = tester.getRect(find.byKey(childKey));

    // Bilah ada di bawah; padding atas tidak boleh mendorongnya.
    expect(rect.bottom, screen.height - 12);
    expect(rect.top, screen.height - 12 - 48);
  });
}
