import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dealer/features/dashboard/dashboard_screen.dart';
import 'dashboard_test.dart' show preview;

void main() {
  final out = Platform.environment['SHOTS']!, fonts = Platform.environment['FONTS']!;
  for (final dark in [false, true]) {
    testWidgets('shots $dark', (tester) async {
      await tester.runAsync(() async {
        for (final (f, files) in [('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']), ('MaterialIcons', ['MaterialIcons-Regular.otf'])]) {
          final l = FontLoader(f);
          for (final x in files) {
            l.addFont(Future.value(ByteData.sublistView(File('$fonts/$x').readAsBytesSync())));
          }
          await l.load();
        }
      });
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      final images = <ui.Image>[];
      Future<void> shot() async => images.add((await tester.runAsync(() => (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1.5)))!);
      await tester.pumpWidget(ProviderScope(child: RepaintBoundary(key: key, child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00695C), brightness: dark ? Brightness.dark : Brightness.light),
          filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52))),
        ),
        home: const DashboardScreen()))));
      await tester.pumpAndSettle();
      await shot();
      for (final s in ['Empty', 'No internet']) {
        await preview(tester, s);
        await shot();
      }
      await preview(tester, 'Normal');
      await preview(tester, 'No internet, saved data');
      await shot();
      await preview(tester, 'Normal');
      await tester.tap(find.text('Place order'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add one Sample product A'));
      await tester.pumpAndSettle();
      await shot();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await preview(tester, 'Loading');
      await shot();
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      for (final (i, im) in images.indexed) {
        c.drawImage(im, Offset(i % 3 * 555, i ~/ 3 * 1125), Paint());
      }
      await tester.runAsync(() async {
        final im = await rec.endRecording().toImage(1650, 2235);
        final b = await im.toByteData(format: ui.ImageByteFormat.png);
        File('$out/dashboard_${dark ? 'dark' : 'light'}.png').writeAsBytesSync(b!.buffer.asUint8List());
      });
    });
  }
}
