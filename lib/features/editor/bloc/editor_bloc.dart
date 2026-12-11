import 'package:flutter_bloc/flutter_bloc.dart';

// ======================= ПОДІЇ =======================

/// події форми створення / редагування запису типу [T]
sealed class EditorEvent<T> {}

/// створити новий запис
final class EditorCreateRequested<T> extends EditorEvent<T> {
  EditorCreateRequested(this.item);
  final T item;
}

/// зберегти зміни наявного запису
final class EditorUpdateRequested<T> extends EditorEvent<T> {
  EditorUpdateRequested(this.item);
  final T item;
}

// ======================= СТАНИ =======================

sealed class EditorState<T> {
  const EditorState();
}

/// форма відкрита, нічого не зберігається
final class EditorInitial<T> extends EditorState<T> {
  const EditorInitial();
}

/// йде створення запису в Firestore
final class EditorCreating<T> extends EditorState<T> {
  const EditorCreating();
}

/// йде оновлення запису в Firestore
final class EditorUpdating<T> extends EditorState<T> {
  const EditorUpdating();
}

/// запис створено, [item] — уже з id, який видав Firestore
final class EditorCreateSuccess<T> extends EditorState<T> {
  const EditorCreateSuccess(this.item);
  final T item;
}

/// зміни збережено
final class EditorUpdateSuccess<T> extends EditorState<T> {
  const EditorUpdateSuccess(this.item);
  final T item;
}

/// помилка збереження, форма лишається відкритою
final class EditorFailure<T> extends EditorState<T> {
  const EditorFailure(this.message);
  final String message;
}

extension EditorStateX<T> on EditorState<T> {
  bool get isSaving => this is EditorCreating<T> || this is EditorUpdating<T>;
}

// ======================= BLoC =======================

/// спільна логіка створення / редагування для ділянок, рослин і робіт:
/// подія -> стан «зберігається» -> виклик репозиторію -> успіх або помилка
/// конкретні BLoC-и лише передають методи свого репозиторію
abstract class EditorBloc<T> extends Bloc<EditorEvent<T>, EditorState<T>> {
  EditorBloc() : super(const EditorInitial()) {
    on<EditorCreateRequested<T>>(_onCreate);
    on<EditorUpdateRequested<T>>(_onUpdate);
  }

  /// створення в репозиторії, повертає запис з новим id
  Future<T> create(T item);

  /// оновлення в репозиторії
  Future<void> update(T item);

  Future<void> _onCreate(
    EditorCreateRequested<T> event,
    Emitter<EditorState<T>> emit,
  ) async {
    if (state.isSaving) return; // захист від подвійного натискання
    emit(EditorCreating<T>());
    try {
      final created = await create(event.item);
      emit(EditorCreateSuccess<T>(created));
    } catch (_) {
      emit(EditorFailure<T>('Не вдалося створити запис. Спробуйте ще раз'));
    }
  }

  Future<void> _onUpdate(
    EditorUpdateRequested<T> event,
    Emitter<EditorState<T>> emit,
  ) async {
    if (state.isSaving) return;
    emit(EditorUpdating<T>());
    try {
      await update(event.item);
      emit(EditorUpdateSuccess<T>(event.item));
    } catch (_) {
      emit(EditorFailure<T>('Не вдалося зберегти зміни. Спробуйте ще раз'));
    }
  }
}
