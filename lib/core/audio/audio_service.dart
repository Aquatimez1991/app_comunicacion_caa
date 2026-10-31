import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../database/models/perfil_nino.dart';
import '../utils/logger.dart';

/// Servicio Singleton Global para manejar la reproducción de audio y TTS.
class AudioService {
  static final AudioService _instance = AudioService._internal();
  
  factory AudioService() {
    return _instance;
  }
  
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();
  bool _isSentencePlaying = false;
  
  PerfilNino? _perfil;

  AudioService._internal() {
    _audioPlayer.setPlayerMode(PlayerMode.mediaPlayer);
    _initTts();
  }
  
  Future<void> _initTts() async {
    await _flutterTts.setLanguage("es-ES");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }
  
  /// Configura el motor de voz (Masculina/Femenina)
  void setConfig(PerfilNino perfil) {
    _perfil = perfil;
    if (perfil.vozFemenina) {
      _flutterTts.setPitch(1.2); // Más agudo (Niña/Mujer)
    } else {
      _flutterTts.setPitch(0.7); // Más grave (Niño/Hombre)
    }
  }

  Future<void> playAudioFisico(String path, {String? textoTTS}) async {
    detenerOracion(); 
    // Pequeña pausa para asegurar que el motor de audio/TTS se detenga antes de iniciar uno nuevo
    // Esto evita el bug de "a veces no suena al presionar rápido"
    await Future.delayed(const Duration(milliseconds: 50));
    
    // SIEMPRE usamos TTS si hay texto disponible.
    // Esto asegura que la voz SIEMPRE coincida con la configuración del perfil (Niño/Niña)
    // y evita mezclar voces pregrabadas de ARASAAC (que suelen ser de adulto) con las del TTS.
    if (textoTTS != null && textoTTS.isNotEmpty) {
      await _flutterTts.speak(textoTTS);
      return;
    }

    // Fallback: Si por alguna razón no hay texto, intentamos usar el audio físico
    if (path.isNotEmpty) {
      try {
        if (await File(path).exists()) {
          await _audioPlayer.play(DeviceFileSource(path));
        }
      } catch (e) {
        AppLogger.error('Error al reproducir audio desde $path', e);
      }
    }
  }

  /// Reproduce una lista de textos de forma secuencial usando TTS
  Future<void> reproducirOracion(List<String> palabras) async {
    if (_isSentencePlaying) {
      detenerOracion();
      await Future.delayed(const Duration(milliseconds: 100)); 
    }
    
    if (palabras.isEmpty) return;
    
    _isSentencePlaying = true;
    
    // Con TTS podemos hacer que lea la oración completa de forma natural!
    final oracionCompleta = palabras.join(" ");
    
    await _flutterTts.awaitSpeakCompletion(true);
    await _flutterTts.speak(oracionCompleta);
    
    _isSentencePlaying = false;
  }

  /// Detiene cualquier reproducción en curso
  void detenerOracion() {
    _isSentencePlaying = false;
    _audioPlayer.stop();
    _flutterTts.stop();
  }

  void dispose() {
    _audioPlayer.dispose();
    _flutterTts.stop();
  }
}
