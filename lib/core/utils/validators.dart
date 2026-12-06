String? passwordRequirementError(String password) {
  if (password.length < 8) {
    return 'Password must be at least 8 characters';
  }
  if (!RegExp(r'[A-Z]').hasMatch(password)) {
    return 'Password must contain a capital letter';
  }
  if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\/;`~]').hasMatch(password)) {
    return 'Password must contain a special character';
  }
  return null;
}
