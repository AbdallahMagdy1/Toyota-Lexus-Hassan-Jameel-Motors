import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/platform/haptics.dart';
import '../../../core/storage/local_store.dart';

/// Favorited car slugs — the website's heart button, persisted locally.
final class FavoritesCubit extends Cubit<Set<String>> {
  FavoritesCubit(this._store) : super(_store.favorites.toSet());

  final LocalStore _store;

  void toggle(String slug) {
    final next = Set<String>.from(state);
    if (next.contains(slug)) {
      next.remove(slug);
    } else {
      next.add(slug);
      Haptics.light();
    }
    _store.setFavorites(next.toList());
    emit(next);
  }

  /// Sign-out: LocalStore already dropped the saved slugs.
  void resetLocal() => emit(const <String>{});
}
