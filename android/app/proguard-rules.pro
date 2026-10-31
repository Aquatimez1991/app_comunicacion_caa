# Reglas básicas para Flutter
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Audioplayers
-keep class xyz.luan.audioplayers.** { *; }

# Flutter Secure Storage
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# Isar Database (Prevenir que se eliminen bindings NDK/JNI)
-keep class dev.isar.** { *; }

# Google Play Core Split Install (Evitar fallos de compilación por ofuscación)
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }
