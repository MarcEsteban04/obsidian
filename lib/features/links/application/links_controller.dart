import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/url_utils.dart';
import '../../trash/application/trash_controller.dart';
import '../data/links_repository.dart';
import '../domain/link_item.dart';

final linksControllerProvider =
    AsyncNotifierProvider<LinksController, List<LinkItem>>(LinksController.new);

/// All saved links, newest first. Writes go to SQLite, then update the
/// in-memory list so the UI never waits on a full reload.
class LinksController extends AsyncNotifier<List<LinkItem>> {
  LinksRepository get _repo => ref.read(linksRepositoryProvider);

  List<LinkItem> get _links => state.value ?? const [];

  @override
  Future<List<LinkItem>> build() => _repo.fetchAll();

  LinkItem? byId(int id) {
    for (final link in _links) {
      if (link.id == id) return link;
    }
    return null;
  }

  /// Creates a link, or updates it when [existing] is given.
  /// A blank [title] falls back to the link's domain.
  Future<LinkItem> save({
    LinkItem? existing,
    required String url,
    required String title,
    required String note,
    required bool isFavorite,
  }) async {
    final now = DateTime.now();
    final normalized = UrlUtils.normalize(url);
    final cleanTitle = title.trim().isEmpty
        ? UrlUtils.hostOf(normalized)
        : title.trim();

    if (existing == null) {
      final created = await _repo.insert(
        LinkItem(
          url: normalized,
          title: cleanTitle,
          note: note.trim(),
          isFavorite: isFavorite,
          createdAt: now,
          updatedAt: now,
        ),
      );
      _set([created, ..._links]);
      return created;
    }

    final updated = existing.copyWith(
      url: normalized,
      title: cleanTitle,
      note: note.trim(),
      isFavorite: isFavorite,
      updatedAt: now,
    );
    await _repo.update(updated);
    _replace(updated);
    return updated;
  }

  Future<void> toggleFavorite(LinkItem link) async {
    final updated = link.copyWith(isFavorite: !link.isFavorite);
    await _repo.update(updated);
    _replace(updated);
  }

  Future<void> delete(LinkItem link) async {
    // Drop it from the list first so a swipe-dismissed card vanishes at once.
    _set(_links.where((l) => l.id != link.id).toList());
    await _repo.trash(link.id!);
    ref.invalidate(trashControllerProvider);
  }

  /// Brings a link back from Recently deleted (also the Undo).
  Future<void> restore(LinkItem link) async {
    await _repo.untrash(link.id!);
    _set([..._links.where((l) => l.id != link.id), link]);
    ref.invalidate(trashControllerProvider);
  }

  void _replace(LinkItem link) {
    _set([for (final l in _links) l.id == link.id ? link : l]);
  }

  void _set(List<LinkItem> links) {
    links.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = AsyncData(links);
  }
}
