/// Model representing register request body
class RegisterRequestModel {
  final String email;
  final String username;
  final String password;
  final String firstName;
  final String lastName;
  final String? tenantId;

  RegisterRequestModel({
    required this.email,
    required this.username,
    required this.password,
    required this.firstName,
    required this.lastName,
    this.tenantId,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{'email': email, 'password': password};

    // Optional on the backend (and optional or hidden per tenant in the
    // CMS). Leave them out when empty: the backend validates an empty
    // string, e.g. "" fails the username's 3-character minimum.
    if (username.isNotEmpty) json['username'] = username;
    if (firstName.isNotEmpty) json['firstName'] = firstName;
    if (lastName.isNotEmpty) json['lastName'] = lastName;

    // Only include tenantId if provided
    if (tenantId != null && tenantId!.isNotEmpty) {
      json['tenantId'] = tenantId;
    }

    return json;
  }
}
