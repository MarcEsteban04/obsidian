import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian/features/links/application/links_controller.dart';
import 'package:obsidian/features/links/domain/link_item.dart';
import 'package:obsidian/features/memories/application/memories_controller.dart';
import 'package:obsidian/features/memories/application/memory_folders_controller.dart';
import 'package:obsidian/features/memories/domain/memory_folder.dart';
import 'package:obsidian/features/memories/domain/memory_item.dart';
import 'package:obsidian/features/notes/application/notes_controller.dart';
import 'package:obsidian/features/notes/domain/note_item.dart';
import 'package:obsidian/features/passwords/application/passwords_controller.dart';
import 'package:obsidian/features/passwords/domain/password_entry.dart';
import 'package:obsidian/features/search/application/vault_search.dart';
import 'package:obsidian/features/wallet/application/wallet_controller.dart';
import 'package:obsidian/features/wallet/domain/wallet_card.dart';

final _when = DateTime(2026, 10, 1);

class _Links extends LinksController {
  @override
  Future<List<LinkItem>> build() async => [
    LinkItem(
      id: 1,
      url: 'https://docs.flutter.dev',
      title: 'Flutter docs',
      createdAt: _when,
      updatedAt: _when,
    ),
  ];
}

class _Logins extends PasswordsController {
  @override
  Future<List<PasswordEntry>> build() async => [
    PasswordEntry(
      id: 1,
      title: 'Netflix',
      username: 'me@example.com',
      password: 'flutter-secret',
      createdAt: _when,
      updatedAt: _when,
      passwordChangedAt: _when,
    ),
  ];
}

class _Notes extends NotesController {
  @override
  Future<List<NoteItem>> build() async => [
    NoteItem(
      id: 1,
      title: 'Wi-Fi',
      body: 'flutter-home / hunter2',
      createdAt: _when,
      updatedAt: _when,
    ),
    NoteItem(
      id: 2,
      title: 'Recovery codes',
      body: 'flutter 1234-5678',
      isSensitive: true,
      createdAt: _when,
      updatedAt: _when,
    ),
  ];
}

class _Folders extends MemoryFoldersController {
  @override
  Future<List<MemoryFolder>> build() async => [];
}

class _Photos extends MemoriesController {
  @override
  Future<List<MemoryItem>> build() async => [];
}

class _Cards extends WalletController {
  @override
  Future<List<WalletCard>> build() async => [
    WalletCard(
      id: 1,
      kind: CardKind.passport,
      title: 'Philippine passport',
      holder: 'Juan Dela Cruz',
      number: 'P1234567A',
      createdAt: _when,
      updatedAt: _when,
    ),
  ];
}

void main() {
  late ProviderContainer container;

  setUp(() async {
    container = ProviderContainer(
      overrides: [
        linksControllerProvider.overrideWith(_Links.new),
        passwordsControllerProvider.overrideWith(_Logins.new),
        notesControllerProvider.overrideWith(_Notes.new),
        memoryFoldersControllerProvider.overrideWith(_Folders.new),
        memoriesControllerProvider.overrideWith(_Photos.new),
        walletControllerProvider.overrideWith(_Cards.new),
      ],
    );
    await Future.wait([
      container.read(linksControllerProvider.future),
      container.read(passwordsControllerProvider.future),
      container.read(notesControllerProvider.future),
      container.read(memoryFoldersControllerProvider.future),
      container.read(memoriesControllerProvider.future),
      container.read(walletControllerProvider.future),
    ]);
  });

  tearDown(() => container.dispose());

  test('finds matches across sections', () {
    final results = container.read(vaultSearchProvider('flutter'));
    expect(results.links.map((l) => l.id), [1]);
    expect(results.notes.map((n) => n.id), [1]);
  });

  test('never matches on a password', () {
    final results = container.read(vaultSearchProvider('flutter'));
    expect(results.logins, isEmpty);
  });

  test('never matches inside a sensitive note, only its title', () {
    expect(container.read(vaultSearchProvider('1234')).notes, isEmpty);
    expect(
      container.read(vaultSearchProvider('recovery')).notes.map((n) => n.id),
      [2],
    );
  });

  test('matches logins on title and username', () {
    expect(container.read(vaultSearchProvider('netflix')).logins, hasLength(1));
    expect(container.read(vaultSearchProvider('example')).logins, hasLength(1));
  });

  test('finds cards by name and kind, never by number or holder', () {
    expect(container.read(vaultSearchProvider('passport')).cards, hasLength(1));
    expect(container.read(vaultSearchProvider('1234567')).cards, isEmpty);
    expect(container.read(vaultSearchProvider('dela cruz')).cards, isEmpty);
  });

  test('a blank query finds nothing', () {
    expect(container.read(vaultSearchProvider('  ')).isEmpty, isTrue);
  });
}
