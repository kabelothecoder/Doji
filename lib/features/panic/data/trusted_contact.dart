import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../onboarding/data/onboarding_repository.dart';

const _key = 'doji.panic.v1.contact';

/// Someone the trader picked to call when it gets heavy. Device-only.
typedef TrustedContact = ({String name, String number});

/// The panic flow's trusted contact row. A broken record reads as none.
// TODO(backend): sync with the account once sync exists.
class TrustedContactStore extends Notifier<TrustedContact?> {
  @override
  TrustedContact? build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return (name: m['name'] as String, number: m['number'] as String);
    } catch (_) {
      return null;
    }
  }

  Future<void> set(String name, String number) async {
    final c = (name: name.trim(), number: number.trim());
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode({'name': c.name, 'number': c.number}));
    state = c;
  }

  Future<void> clear() async {
    await ref.read(sharedPreferencesProvider).remove(_key);
    state = null;
  }
}

final trustedContactProvider = NotifierProvider<TrustedContactStore, TrustedContact?>(
  TrustedContactStore.new,
);

/// A number fit for a `tel:` link: digits and a leading +.
String telPath(String number) => number.replaceAll(RegExp(r'[^\d+]'), '');
