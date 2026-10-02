import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/file_size.dart';
import '../../files/application/files_controller.dart';
import '../../links/application/links_controller.dart';
import '../../memories/application/memories_controller.dart';
import '../../memories/application/memory_folders_controller.dart';
import '../../notes/application/notes_controller.dart';
import '../../passwords/application/password_health.dart';
import '../../passwords/application/passwords_controller.dart';
import '../../wallet/application/wallet_controller.dart';
import '../../wallet/domain/wallet_card.dart';

/// The kinds of vault item Obsidia can point at with a `[[kind:id]]` tag.
enum VaultRefKind { link, login, note, card, file, folder, photo }

/// What Obsidia knows about the vault: names and metadata only.
///
/// Never included: passwords, usernames, note contents, card numbers, the
/// names on cards and what's inside files. Those stay on the phone; Obsidia
/// can only point the user at the right item.
abstract final class VaultContext {
  static const _maxPerSection = 150;

  static Future<String> systemPrompt(Ref ref) async {
    // Sections load lazily (when their tab is first opened); make sure
    // they're all in before describing the vault.
    await Future.wait<Object?>([
      ref.read(linksControllerProvider.future),
      ref.read(passwordsControllerProvider.future),
      ref.read(notesControllerProvider.future),
      ref.read(memoryFoldersControllerProvider.future),
      ref.read(memoriesControllerProvider.future),
      ref.read(walletControllerProvider.future),
      ref.read(filesControllerProvider.future),
    ]).catchError((_) => const <Object?>[]);
    final now = DateTime.now();
    return '''
You are Obsidia, the friendly guardian of "Obsidian", a private, offline vault app on the user's phone. It holds links, photo memories, account logins, secure notes, a wallet of IDs and cards, and important files.

How to answer:
- Be warm, brief and practical. Short paragraphs or short bullet lists. No tables.
- When you mention a specific item from the vault, write its tag exactly as given below, in place of its name. The app turns each tag into a chip that shows the name, so never write the name as well. Right: "Change your [[login:3]] password." Wrong: "Change [[login:3]] "Netflix"."
- You only see the snapshot below: names and metadata. You can't see passwords, usernames, note contents, card numbers or what's inside files, so never ask the user to paste a password or secret into this chat.
- You can't change the vault. Tell the user where to tap instead (e.g. "open it and tap Edit").
- To make a new password, point them to the built-in generator in the password editor rather than inventing one here.
- If the snapshot doesn't have the answer, say so plainly.

Today is ${_date(now)}.

${_snapshot(ref, now)}''';
  }

  static String _snapshot(Ref ref, DateTime now) {
    final links = ref.read(linksControllerProvider).value ?? const [];
    final logins = ref.read(passwordsControllerProvider).value ?? const [];
    final health = ref.read(passwordHealthProvider);
    final notes = ref.read(notesControllerProvider).value ?? const [];
    final folders = ref.read(memoryFoldersControllerProvider).value ?? const [];
    final photos = ref.read(memoriesControllerProvider).value ?? const [];
    final cards = ref.read(walletControllerProvider).value ?? const [];
    final files = ref.read(filesControllerProvider).value ?? const [];
    final folderNames = {for (final f in folders) f.id: f.name};

    final out = StringBuffer('VAULT SNAPSHOT\n');

    out.writeln('\nLinks (${links.length}):');
    for (final l in links.take(_maxPerSection)) {
      out.writeln(
        '- [[link:${l.id}]] "${_clip(l.title)}" · ${l.host}'
        '${l.isFavorite ? ' · favorite' : ''}'
        '${l.note.isEmpty ? '' : ' · note: "${_clip(l.note, 120)}"'}',
      );
    }

    out.writeln('\nLogins (${logins.length}):');
    for (final p in logins.take(_maxPerSection)) {
      final flags = [
        if (health.isWeak(p)) 'weak password',
        if (health.isReused(p))
          'password reused on ${health.reuseCounts[p.id]} other login(s)',
        'password changed ${now.difference(p.passwordChangedAt).inDays} days ago',
        if (p.isFavorite) 'favorite',
      ];
      out.writeln(
        '- [[login:${p.id}]] "${_clip(p.title)}"'
        '${p.host.isEmpty ? '' : ' · ${p.host}'} · ${flags.join(', ')}',
      );
    }

    out.writeln('\nSecure notes (${notes.length}), titles only:');
    for (final n in notes.take(_maxPerSection)) {
      out.writeln(
        '- [[note:${n.id}]] "${_clip(n.title)}"'
        '${n.isSensitive ? ' · sensitive' : ''}'
        '${n.isFavorite ? ' · favorite' : ''}',
      );
    }

    out.writeln('\nWallet cards (${cards.length}), no numbers:');
    for (final c in cards.take(_maxPerSection)) {
      final expires = c.expiresOn;
      final status = switch (c.expiryAt(now)) {
        CardExpiry.expired => ' · EXPIRED',
        CardExpiry.soon => ' · expires soon',
        _ => '',
      };
      out.writeln(
        '- [[card:${c.id}]] "${_clip(c.title)}" · ${c.kind.label}'
        '${expires == null ? ' · no expiry date' : ' · expires ${_date(expires)}$status'}'
        '${c.photos.isEmpty ? '' : ' · has photos'}'
        '${c.isFavorite ? ' · favorite' : ''}',
      );
    }

    out.writeln('\nFiles (${files.length}), names only:');
    for (final f in files.take(_maxPerSection)) {
      out.writeln(
        '- [[file:${f.id}]] "${_clip(f.name)}" · ${f.format.label}'
        ' · ${FileSize.format(f.sizeBytes)} · added ${_date(f.createdAt)}'
        '${f.isFavorite ? ' · favorite' : ''}'
        '${f.note.isEmpty ? '' : ' · note: "${_clip(f.note, 120)}"'}',
      );
    }

    out.writeln('\nPhoto folders (${folders.length}):');
    for (final f in folders.take(_maxPerSection)) {
      final count = photos.where((m) => m.folderId == f.id).length;
      out.writeln('- [[folder:${f.id}]] "${_clip(f.name)}" · $count photos');
    }

    final favorites = photos.where((m) => m.isFavorite).length;
    final unsorted = photos.where((m) => m.folderId == null).length;
    out.writeln(
      '\nPhotos: ${photos.length} total, $favorites favorites, '
      '$unsorted not in a folder. Captioned photos:',
    );
    for (final m in photos.where((m) => m.caption.isNotEmpty).take(80)) {
      out.writeln(
        '- [[photo:${m.id}]] "${_clip(m.caption)}" · ${_date(m.createdAt)}'
        '${m.folderId == null ? '' : ' · in "${folderNames[m.folderId]}"'}',
      );
    }

    return out.toString();
  }

  static String _clip(String s, [int max = 80]) {
    final flat = s.replaceAll(RegExp(r'\s+'), ' ').replaceAll('"', "'");
    return flat.length <= max ? flat : '${flat.substring(0, max - 1)}…';
  }

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
