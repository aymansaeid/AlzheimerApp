class VerifyResetCodeDto {
  final String email;
  final String code;

  VerifyResetCodeDto({required this.email, required this.code});

  Map<String, dynamic> toJson() {
    return {'email': email, 'code': code};
  }
}
