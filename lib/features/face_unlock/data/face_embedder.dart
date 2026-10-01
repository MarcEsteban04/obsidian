import 'dart:typed_data';

import 'package:tflite_flutter/tflite_flutter.dart';

import 'face_crop.dart';

/// MobileFaceNet, on-device: turns a 112×112 face crop into a signature
/// that is close for the same person and far apart for different people.
class FaceEmbedder {
  FaceEmbedder._(this._interpreter, this._length);

  final Interpreter _interpreter;
  final int _length;

  static const _model = 'assets/models/mobilefacenet.tflite';

  static Future<FaceEmbedder> load() async {
    final interpreter = await Interpreter.fromAsset(
      _model,
      options: InterpreterOptions()..threads = 2,
    );
    final shape = interpreter.getOutputTensor(0).shape;
    return FaceEmbedder._(interpreter, shape.last);
  }

  /// [crop] comes from [FaceCrop.fromNv21].
  List<double> embed(Float32List crop) {
    final output = [List<double>.filled(_length, 0)];
    _interpreter.run(
      crop.reshape([1, FaceCrop.size, FaceCrop.size, 3]),
      output,
    );
    return output.first;
  }

  void close() => _interpreter.close();
}
