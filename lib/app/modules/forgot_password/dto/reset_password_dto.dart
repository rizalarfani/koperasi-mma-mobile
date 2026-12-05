/// Langkah terakhir lupa password (`POST /auth/reset-password`).
class ResetPasswordDto {
  const ResetPasswordDto({
    required this.resetToken,
    required this.password,
    required this.confirmPassword,
  });

  final String resetToken;
  final String password;
  final String confirmPassword;

  Map<String, dynamic> toJson() => {
    'reset_token': resetToken,
    'password': password,
    'confirm_password': confirmPassword,
  };
}
