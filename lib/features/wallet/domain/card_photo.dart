import 'dart:typed_data';

/// One side of a card in the editor: a photo already in the vault, or one
/// just taken that gets encrypted when the card is saved.
sealed class CardPhoto {
  const CardPhoto();
}

class SavedCardPhoto extends CardPhoto {
  const SavedCardPhoto(this.fileId);

  final String fileId;
}

class PickedCardPhoto extends CardPhoto {
  const PickedCardPhoto(this.bytes);

  /// JPEG bytes, held in memory only until saved.
  final Uint8List bytes;
}
