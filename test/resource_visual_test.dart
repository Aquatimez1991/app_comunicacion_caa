import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Hojas de inspección generadas por el motor Flutter; los PNG originales no cambian.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'genera hojas de inspección de los símbolos incluidos',
    () async {
      final fontFile = File('C:/Windows/Fonts/arial.ttf');
      final font = FontLoader('QAFont');
      font.addFont(
        Future.value(ByteData.sublistView(await fontFile.readAsBytes())),
      );
      await font.load();
      const review = bool.fromEnvironment('QA_REVIEW');
      final catalog =
          (jsonDecode(
                    review
                        ? await File(
                            '.artifacts/pictogram-candidates/catalog.json',
                          ).readAsString()
                        : await rootBundle.loadString(
                            'assets/pictograms/catalog.json',
                          ),
                  )
                  as Map)
              .entries
              .toList();
      final output = Directory('.artifacts/redesign-qa');
      await output.create(recursive: true);
      for (int start = 0; start < catalog.length; start += 36) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.drawPaint(ui.Paint()..color = const ui.Color(0xFFFFFFFF));
        for (int n = 0; n < 36 && start + n < catalog.length; n++) {
          final entry = catalog[start + n];
          final data = review
              ? ByteData.sublistView(
                  await File(entry.value['asset'] as String).readAsBytes(),
                )
              : await rootBundle.load(entry.value['asset'] as String);
          final codec = await ui.instantiateImageCodec(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          );
          final frame = await codec.getNextFrame();
          final image = frame.image;
          final x = (n % 6) * 180.0;
          final y = (n ~/ 6) * 180.0;
          final ratio = (140 / image.width).clamp(0.0, 135 / image.height);
          final width = image.width * ratio, height = image.height * ratio;
          canvas.drawImageRect(
            image,
            ui.Rect.fromLTWH(
              0,
              0,
              image.width.toDouble(),
              image.height.toDouble(),
            ),
            ui.Rect.fromLTWH(x + (180 - width) / 2, y + 4, width, height),
            ui.Paint(),
          );
          final builder =
              ui.ParagraphBuilder(
                  ui.ParagraphStyle(fontFamily: 'QAFont', fontSize: 16),
                )
                ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF20332F)))
                ..addText('${entry.key}\n${entry.value['id']}');
          final paragraph = builder.build()
            ..layout(const ui.ParagraphConstraints(width: 172));
          canvas.drawParagraph(paragraph, ui.Offset(x + 4, y + 140));
          image.dispose();
          codec.dispose();
        }
        final picture = recorder.endRecording();
        final sheet = await picture.toImage(1080, 1080);
        final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '${output.path}/${review ? 'candidatos' : 'pictogramas'}-${start ~/ 36 + 1}.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        sheet.dispose();
        picture.dispose();
      }
    },
    skip: !Platform.isWindows,
  );
}
