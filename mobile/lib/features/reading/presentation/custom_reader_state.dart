import 'package:yazykoved_mobile/features/reading/domain/custom_reading_models.dart';

final class const CustomReaderState({
  final bool isLoading = true,
  final bool isEditing = true,
  final CustomReadingDocument? activeDocument,
  final List<CustomReadingDocument> recentDocuments =
      const <CustomReadingDocument>[],
  final bool showEmptyTextError = false,
}) {
  CustomReaderState copyWith({
    bool? isLoading,
    bool? isEditing,
    CustomReadingDocument? activeDocument,
    bool clearActiveDocument = false,
    List<CustomReadingDocument>? recentDocuments,
    bool? showEmptyTextError,
  }) => CustomReaderState(
    isLoading: isLoading ?? this.isLoading,
    isEditing: isEditing ?? this.isEditing,
    activeDocument: clearActiveDocument
        ? null
        : (activeDocument ?? this.activeDocument),
    recentDocuments: recentDocuments ?? this.recentDocuments,
    showEmptyTextError: showEmptyTextError ?? this.showEmptyTextError,
  );
}
