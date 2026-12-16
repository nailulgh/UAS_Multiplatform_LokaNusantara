import 'package:intl/intl.dart';

class ItineraryNoteModel {
  static const String unspecifiedDateLabel = 'Belum ditentukan';
  static const int maxNoteLength = 1000;

  final String destinationId;
  final String destinationName;
  final String plannedDate;
  final String noteText;
  final String updatedAt;
  final Map<String, dynamic> extraFields;

  const ItineraryNoteModel({
    required this.destinationId,
    required this.destinationName,
    required this.plannedDate,
    required this.noteText,
    required this.updatedAt,
    this.extraFields = const <String, dynamic>{},
  });

  static const Set<String> _knownKeys = <String>{
    'destination_id',
    'destination_name',
    'planned_date',
    'note_text',
    'updated_at',
  };

  factory ItineraryNoteModel.fromJson(
    Map<String, dynamic> json, {
    String? fallbackDestinationId,
  }) {
    final Map<String, dynamic> extras = <String, dynamic>{};
    json.forEach((key, value) {
      if (!_knownKeys.contains(key)) {
        extras[key] = value;
      }
    });

    final String rawPlanned = (json['planned_date'] as String? ?? '').trim();
    final String normalizedPlanned = rawPlanned.isEmpty || rawPlanned == '-'
        ? unspecifiedDateLabel
        : rawPlanned;

    final String rawId = (json['destination_id'] as String? ?? '').trim();

    return ItineraryNoteModel(
      destinationId: rawId.isNotEmpty ? rawId : (fallbackDestinationId ?? ''),
      destinationName: (json['destination_name'] as String? ?? '').trim(),
      plannedDate: normalizedPlanned,
      noteText: json['note_text'] as String? ?? '',
      updatedAt: (json['updated_at'] as String? ?? '').trim(),
      extraFields: Map<String, dynamic>.unmodifiable(extras),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      ...extraFields,
      'destination_id': destinationId,
      'destination_name': destinationName,
      'planned_date': plannedDate.trim().isEmpty
          ? unspecifiedDateLabel
          : plannedDate.trim(),
      'note_text': noteText,
      'updated_at': updatedAt,
    };
  }

  /// Menampilkan `updatedAt` dalam format lokal jika ISO-8601 valid,
  /// atau mengembalikan string legacy apa adanya.
  String formatUpdatedAtDisplay() {
    final String raw = updatedAt.trim();
    if (raw.isEmpty) return '-';
    final DateTime? parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    final DateTime local = parsed.toLocal();
    return DateFormat('dd MMM yyyy, HH:mm').format(local);
  }

  /// Menampilkan `plannedDate` dalam format ramah pengguna jika ISO YYYY-MM-DD,
  /// atau mempertahankan string legacy apa adanya.
  String formatPlannedDateDisplay() {
    final String raw = plannedDate.trim();
    if (raw.isEmpty || raw == '-') return unspecifiedDateLabel;
    final RegExp isoDateOnly = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    if (isoDateOnly.hasMatch(raw)) {
      final DateTime? parsed = DateTime.tryParse(raw);
      if (parsed != null) {
        return DateFormat('dd MMM yyyy').format(parsed);
      }
    }
    return raw;
  }

  ItineraryNoteModel copyWith({
    String? destinationId,
    String? destinationName,
    String? plannedDate,
    String? noteText,
    String? updatedAt,
    Map<String, dynamic>? extraFields,
  }) {
    return ItineraryNoteModel(
      destinationId: destinationId ?? this.destinationId,
      destinationName: destinationName ?? this.destinationName,
      plannedDate: plannedDate ?? this.plannedDate,
      noteText: noteText ?? this.noteText,
      updatedAt: updatedAt ?? this.updatedAt,
      extraFields: extraFields ?? this.extraFields,
    );
  }
}
