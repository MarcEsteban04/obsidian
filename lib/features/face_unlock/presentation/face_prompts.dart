import '../application/face_scanner.dart';

/// What to tell the user when a frame can't be used.
abstract final class FacePrompts {
  static String? issue(FaceIssue? issue, {bool allowTurn = false}) =>
      switch (issue) {
        FaceIssue.noFace => 'Bring your face into the circle.',
        FaceIssue.manyFaces => 'Just you in the frame, please.',
        FaceIssue.tooFar => 'Move a little closer.',
        FaceIssue.turned =>
          allowTurn ? 'Not that far. Turn back a bit.' : 'Face the screen.',
        null => null,
      };
}
