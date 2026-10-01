import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../../core/security/lock_suspension.dart';
import '../data/face_crop.dart';
import '../data/face_embedder.dart';

/// Why a frame couldn't be used.
enum FaceIssue { noFace, manyFaces, tooFar, turned }

/// What the camera saw in one analysed frame.
class FaceReading {
  const FaceReading({this.issue, this.embedding, this.eyesOpen});

  final FaceIssue? issue;

  /// Face signature, for a usable frame with the eyes open.
  final List<double>? embedding;

  /// How open the eyes look, 0..1 (lower of the two), if a face was seen.
  final double? eyesOpen;

  bool get usable => issue == null && embedding != null;
}

/// The camera wouldn't open.
class FaceCameraUnavailable implements Exception {
  const FaceCameraUnavailable(this.message);

  final String message;
}

/// Front camera + on-device face detection + face model, producing a
/// [FaceReading] for every frame it has time to analyse. Nothing leaves
/// the phone and no frame is stored.
class FaceScanner {
  FaceScanner({this.maxTurn = 15});

  /// How far (degrees) the head may turn or nod and still count.
  final double maxTurn;

  CameraController? _camera;
  FaceDetector? _detector;
  FaceEmbedder? _embedder;
  bool _busy = false;
  DateTime _lastFrame = DateTime.fromMillisecondsSinceEpoch(0);
  bool _disposed = false;

  /// Frames are analysed at most this often; the rest are dropped.
  static const _frameGap = Duration(milliseconds: 120);

  /// Smallest face (share of frame width) worth analysing.
  static const _minFaceShare = 0.28;

  CameraController? get camera => _camera;

  /// Opens the camera and starts calling [onReading]. Throws
  /// [FaceCameraUnavailable] when there is no front camera or no permission.
  Future<void> start(void Function(FaceReading reading) onReading) async {
    final cameras = await availableCameras();
    // Front camera, or whatever there is (tablets, test devices).
    final front =
        cameras
            .where((c) => c.lensDirection == CameraLensDirection.front)
            .firstOrNull ??
        cameras.firstOrNull;
    if (front == null) {
      throw const FaceCameraUnavailable('This phone has no camera.');
    }

    final camera = CameraController(
      front,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );
    try {
      // The permission dialog can background the app; don't relock it.
      await LockSuspension.during(camera.initialize);
    } on CameraException catch (e) {
      await camera.dispose();
      throw FaceCameraUnavailable(
        e.code.contains('Access')
            ? 'Obsidian needs the camera to see your face. Allow it in '
                  'Android settings.'
            : "Couldn't open the camera.",
      );
    }
    if (_disposed) {
      await camera.dispose();
      return;
    }

    _camera = camera;
    _detector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        enableLandmarks: true,
        performanceMode: FaceDetectorMode.fast,
        minFaceSize: 0.2,
      ),
    );
    _embedder = await FaceEmbedder.load();

    await camera.startImageStream((image) async {
      final now = DateTime.now();
      if (_busy || _disposed || now.difference(_lastFrame) < _frameGap) {
        return;
      }
      _busy = true;
      _lastFrame = now;
      try {
        final reading = await _analyse(image, front);
        if (!_disposed && reading != null) onReading(reading);
      } on Object catch (e) {
        // A bad frame is skipped; the next one will do.
        debugPrint('FaceScanner: skipped a frame: $e');
      } finally {
        _busy = false;
      }
    });
  }

  Future<FaceReading?> _analyse(
    CameraImage image,
    CameraDescription description,
  ) async {
    final camera = _camera;
    final detector = _detector;
    final embedder = _embedder;
    if (camera == null || detector == null || embedder == null) return null;

    final rotation = _rotation(description, camera.value.deviceOrientation);
    final bytes = image.planes.first.bytes;
    final input = InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: InputImageRotationValue.fromRawValue(rotation)!,
        format: InputImageFormat.nv21,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );

    final faces = await detector.processImage(input);
    if (faces.isEmpty) return const FaceReading(issue: FaceIssue.noFace);
    if (faces.length > 1) return const FaceReading(issue: FaceIssue.manyFaces);

    final face = faces.single;
    final frame = FrameGeometry(
      width: image.width,
      height: image.height,
      rotation: rotation,
    );
    final left = face.leftEyeOpenProbability;
    final right = face.rightEyeOpenProbability;
    final eyesOpen = left == null || right == null
        ? null
        : math.min(left, right);

    final box = face.boundingBox;
    if (box.width / frame.uprightWidth < _minFaceShare) {
      return FaceReading(issue: FaceIssue.tooFar, eyesOpen: eyesOpen);
    }
    final yaw = face.headEulerAngleY ?? 0;
    final pitch = face.headEulerAngleX ?? 0;
    if (yaw.abs() > maxTurn || pitch.abs() > maxTurn + 5) {
      return FaceReading(issue: FaceIssue.turned, eyesOpen: eyesOpen);
    }
    // Closed eyes change the signature; those frames only count for blinks.
    if (eyesOpen != null && eyesOpen < 0.5) {
      return FaceReading(eyesOpen: eyesOpen);
    }

    final crop = FaceCrop.fromNv21(
      bytes,
      frame,
      centerX: box.center.dx,
      centerY: box.center.dy,
      side: math.max(box.width, box.height) * 1.05,
      angle: _eyeLine(face),
    );
    return FaceReading(embedding: embedder.embed(crop), eyesOpen: eyesOpen);
  }

  /// Tilt of the line between the eyes, so the crop can be levelled.
  static double _eyeLine(Face face) {
    final left = face.landmarks[FaceLandmarkType.leftEye]?.position;
    final right = face.landmarks[FaceLandmarkType.rightEye]?.position;
    if (left == null || right == null) return 0;
    // Order the points left to right on screen, whichever eye is which.
    final (a, b) = left.x <= right.x ? (left, right) : (right, left);
    return math.atan2((b.y - a.y).toDouble(), (b.x - a.x).toDouble());
  }

  /// Degrees the frame must turn clockwise to be upright (ML Kit's rule
  /// for Android cameras).
  static int _rotation(
    CameraDescription camera,
    DeviceOrientation orientation,
  ) {
    final device = switch (orientation) {
      DeviceOrientation.portraitUp => 0,
      DeviceOrientation.landscapeLeft => 90,
      DeviceOrientation.portraitDown => 180,
      DeviceOrientation.landscapeRight => 270,
    };
    final sensor = camera.sensorOrientation;
    return camera.lensDirection == CameraLensDirection.front
        ? (sensor + device) % 360
        : (sensor - device + 360) % 360;
  }

  Future<void> dispose() async {
    _disposed = true;
    final camera = _camera;
    _camera = null;
    if (camera != null) {
      if (camera.value.isStreamingImages) {
        await camera.stopImageStream().catchError((_) {});
      }
      await camera.dispose();
    }
    await _detector?.close();
    _detector = null;
    _embedder?.close();
    _embedder = null;
  }
}
