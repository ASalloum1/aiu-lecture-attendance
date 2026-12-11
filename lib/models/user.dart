enum UserRole { admin, registrar, instructor, supervisor }

class PasswordChangeException implements Exception {
  const PasswordChangeException(this.message);
  final String message;
}

class AccountCreationException implements Exception {
  const AccountCreationException(this.message);
  final String message;
}

class User {
  const User({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
  });
  final int id;
  final String username;
  final String fullName;
  final UserRole role;
}

extension UserRoleLabel on UserRole {
  String get label => switch (this) {
    UserRole.admin => 'المدير',
    UserRole.registrar => 'موظف شؤون الطلاب',
    UserRole.instructor => 'المدرس',
    UserRole.supervisor => 'المشرف',
  };
}
