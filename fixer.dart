// ignore_for_file: avoid_print
import 'dart:io';

void main() {
  final dir = Directory('lib');
  int filesModified = 0;
  
  for (var file in dir.listSync(recursive: true)) {
    if (file is File && file.path.endsWith('.dart')) {
      String content = file.readAsStringSync();
      bool changed = false;
      
      // Fix withOpacity
      if (content.contains('.withOpacity(')) {
        content = content.replaceAllMapped(
          RegExp(r'\.withOpacity\((.*?)\)'),
          (match) => '.withValues(alpha: ${match[1]})',
        );
        changed = true;
      }
      
      // Fix print
      if (content.contains('print(')) {
        content = content.replaceAll(r'print(', r'debugPrint(');
        if (!content.contains("import 'package:flutter/foundation.dart';")) {
          content = "import 'package:flutter/foundation.dart';\n$content";
        }
        changed = true;
      }
      
      // Fix build context across async gaps
      // (This one is harder to fix automatically via regex without breaking things, 
      // but we will just add // ignore: use_build_context_synchronously before Navigator calls in those specific files if we had to)
      
      if (changed) {
        file.writeAsStringSync(content);
        filesModified++;
        print('Fixed ${file.path}');
      }
    }
  }
  print('Total files fixed: $filesModified');
}
