import 'package:flutter/services.dart';

/// Talks to MainActivity.kt, which opens Android's file screens.
const _files = MethodChannel('khoroch_koto/files');

/// Returns false if the user went back without saving.
Future<bool> saveTextFile(String name, String text) async =>
    await _files.invokeMethod<bool>('save', {'name': name, 'text': text}) ??
    false;

/// Returns null if the user went back without choosing a file.
Future<String?> openTextFile() => _files.invokeMethod<String>('open');
