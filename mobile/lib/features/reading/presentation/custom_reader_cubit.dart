import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/reading/domain/custom_reading_models.dart';
import 'package:yazykoved_mobile/features/reading/presentation/custom_reader_state.dart';

final class CustomReaderCubit(
  final CustomReadingStore _store,
  final UuidV7 _uuidV7, {
  final String? initialText,
  DateTime Function()? nowUtcProvider,
}) extends Cubit<CustomReaderState> {
  this : super(const CustomReaderState()) {
    _initialLoadFuture = _initialize();
  }

  final DateTime Function() _nowUtc = nowUtcProvider ?? _defaultNowUtc;
  Future<void>? _initialLoadFuture;
  int _epoch = 0;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  Future<void> load({bool forceRefresh = false}) {
    if (!forceRefresh) {
      final existing = _initialLoadFuture;
      if (existing != null) {
        return existing;
      }
    }
    return _reloadRecent();
  }

  Future<void> _initialize() async {
    final epoch = _epoch;
    final trimmedInitial = initialText?.trim() ?? '';
    if (trimmedInitial.isNotEmpty) {
      final doc = CustomReadingDocument(
        id: _uuidV7.generate(),
        title: '',
        bodyText: trimmedInitial,
        updatedAtUtc: _nowUtc(),
      );
      await _store.save(doc);
      final recent = await _store.loadAll();
      if (isClosed || epoch != _epoch) {
        return;
      }
      emit(
        CustomReaderState(
          isLoading: false,
          isEditing: false,
          activeDocument: doc,
          recentDocuments: recent,
        ),
      );
      return;
    }

    final recent = await _store.loadAll();
    if (isClosed || epoch != _epoch) {
      return;
    }
    emit(CustomReaderState(isLoading: false, recentDocuments: recent));
  }

  Future<void> _reloadRecent() async {
    final epoch = ++_epoch;
    final recent = await _store.loadAll();
    if (isClosed || epoch != _epoch) {
      return;
    }
    emit(state.copyWith(isLoading: false, recentDocuments: recent));
  }

  Future<bool> openText({
    required String title,
    required String bodyText,
  }) async {
    final trimmedBody = bodyText.trim();
    if (trimmedBody.isEmpty) {
      emit(state.copyWith(showEmptyTextError: true));
      return false;
    }

    final epoch = ++_epoch;
    final existingId = state.activeDocument?.id;
    final doc = CustomReadingDocument(
      id: existingId ?? _uuidV7.generate(),
      title: title.trim(),
      bodyText: trimmedBody,
      updatedAtUtc: _nowUtc(),
    );
    await _store.save(doc);
    final recent = await _store.loadAll();
    if (isClosed || epoch != _epoch) {
      return false;
    }
    emit(
      CustomReaderState(
        isLoading: false,
        isEditing: false,
        activeDocument: doc,
        recentDocuments: recent,
      ),
    );
    return true;
  }

  void openDocument(CustomReadingDocument doc) {
    _epoch++;
    emit(
      state.copyWith(
        isLoading: false,
        isEditing: false,
        activeDocument: doc,
        showEmptyTextError: false,
      ),
    );
  }

  void enterEditMode() {
    emit(state.copyWith(isEditing: true, showEmptyTextError: false));
  }

  void startNewDraft() {
    emit(
      state.copyWith(
        isEditing: true,
        clearActiveDocument: true,
        showEmptyTextError: false,
      ),
    );
  }

  void clearEmptyTextError() {
    if (state.showEmptyTextError) {
      emit(state.copyWith(showEmptyTextError: false));
    }
  }

  Future<void> deleteDocument(String id) async {
    final epoch = ++_epoch;
    await _store.deleteById(id);
    final recent = await _store.loadAll();
    if (isClosed || epoch != _epoch) {
      return;
    }
    final deletedActive = state.activeDocument?.id == id;
    emit(
      state.copyWith(
        isLoading: false,
        isEditing: deletedActive || state.isEditing,
        clearActiveDocument: deletedActive,
        recentDocuments: recent,
      ),
    );
  }
}
