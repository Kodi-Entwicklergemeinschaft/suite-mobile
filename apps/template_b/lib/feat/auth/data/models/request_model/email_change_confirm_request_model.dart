/// Request model for confirming an email change (step 2: submit OTP)
class EmailChangeConfirmRequestModel {
  final String otp;

  EmailChangeConfirmRequestModel({required this.otp});

  Map<String, dynamic> toJson() {
    return {'otp': otp};
  }
}
