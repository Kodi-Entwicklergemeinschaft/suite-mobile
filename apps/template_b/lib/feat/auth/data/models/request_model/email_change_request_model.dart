/// Request model for requesting an email change (step 1: send OTP to new email)
class EmailChangeRequestModel {
  final String newEmail;

  EmailChangeRequestModel({required this.newEmail});

  Map<String, dynamic> toJson() {
    return {'newEmail': newEmail};
  }
}
