enum StateEnum {
  loading,
  loadingDialog,
  success,
  error,
  errorSnackBar,
  initial;

  bool get isLoading {
    return this == StateEnum.loading || this == StateEnum.loadingDialog;
  }
}

/// User role enum for authentication — values match the backend's role
/// slugs exactly (see `auth_role` in [StorageKeys]).
enum UserRole {
  superAdmin('super_admin'),
  superCityAdmin('super_city_admin'),
  cityAdmin('city_admin'),
  editor('editor'),
  citizen('citizen'),
  tourist('tourist'),
  employer('employer'),
  applicant('applicant'),
  employee('employee'),
  guest('guest'),
  // Not sent by the backend today — kept so a future generic "user" role
  // slug parses to a real enum value instead of falling back to guest.
  user('user');

  final String value;

  const UserRole(this.value);

  /// Get UserRole from string value
  static UserRole fromValue(String value) {
    return UserRole.values.firstWhere(
      (role) => role.value == value,
      orElse: () => UserRole.guest, // Default to least-privileged role
    );
  }

  /// Super admin, super city admin and city admin are all treated as admin.
  bool get isAdmin =>
      this == UserRole.superAdmin ||
      this == UserRole.superCityAdmin ||
      this == UserRole.cityAdmin;

  /// Convert UserRole to string value
  @override
  String toString() => value;
}
