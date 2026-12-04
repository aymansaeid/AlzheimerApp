class RegisterDto {
  final String email;
  final String password;
  final String fullName;
  final String? phone;
  final int role;
  final String? profilePhotoUrl;

  RegisterDto({
    required this.email,
    required this.password,
    required this.fullName,
    required this.phone,
    required this.role,
    this.profilePhotoUrl,
  });

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'password': password,
      'fullName': fullName,
      'phone': phone,
      'role': role,
      if (profilePhotoUrl != null && profilePhotoUrl!.isNotEmpty)
        'profilePhotoUrl': profilePhotoUrl,
    };
  }
}
