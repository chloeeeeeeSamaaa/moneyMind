import 'package:cloud_firestore/cloud_firestore.dart';

class JournalModel {
  final String id;
  final String uid;
  final String title;
  final String content;
  final String mood;
  final DateTime createdAt;

  const JournalModel({
    required this.id,
    required this.uid,
    required this.title,
    required this.content,
    required this.mood,
    required this.createdAt,
  });

  // Extract emoji from mood string e.g. '😄 Happy' → '😄'
  String get moodEmoji => mood.isNotEmpty ? mood.split(' ').first : '😐';

  // Extract label from mood string e.g. '😄 Happy' → 'Happy'
  String get moodLabel {
    final parts = mood.split(' ');
    return parts.length > 1 ? parts.sublist(1).join(' ') : mood;
  }

  // Content preview (first 100 chars)
  String get preview {
    if (content.length <= 100) return content;
    return '${content.substring(0, 100)}...';
  }

  factory JournalModel.fromMap(Map<String, dynamic> map, String docId) {
    return JournalModel(
      id: docId,
      uid: map['uid'] as String? ?? '',
      title: map['title'] as String? ?? '',
      content: map['content'] as String? ?? '',
      mood: map['mood'] as String? ?? '😐 Neutral',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'title': title,
      'content': content,
      'mood': mood,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  JournalModel copyWith({
    String? id,
    String? uid,
    String? title,
    String? content,
    String? mood,
    DateTime? createdAt,
  }) {
    return JournalModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      title: title ?? this.title,
      content: content ?? this.content,
      mood: mood ?? this.mood,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() => 'JournalModel(id: $id, title: $title, mood: $mood)';
}