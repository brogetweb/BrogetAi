import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:broget_book/features/profile/data/profile_store.dart';

/// True while a traveller is signed in. Rebuilds every listener on login and logout,
/// so screens such as My trips reload by themselves.
final signedInProvider = Provider<bool>((ref) {
  final store = ProfileStore.instance;
  void changed() => ref.invalidateSelf();
  store.addListener(changed);
  ref.onDispose(() => store.removeListener(changed));
  return store.hasToken;
});
