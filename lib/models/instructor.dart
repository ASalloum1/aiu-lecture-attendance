/// The instructor record and its linked account have different IDs.
class Instructor {
  const Instructor({
    required this.id,
    required this.fullName,
    required this.username,
  });

  final int id;
  final String fullName;
  final String username;

  String get label => '$fullName ($username)';

  factory Instructor.fromRow(Map<String, Object?> row) => Instructor(
    id: row['instructor_id'] as int,
    fullName: row['full_name'] as String,
    username: row['username'] as String,
  );
}
