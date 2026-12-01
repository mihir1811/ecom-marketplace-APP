import '../router/route_names.dart';
import 'auth_validators.dart';

/// Recover-account route, email pre-filled when [identifier] is an email.
String recoverAccountLocation(String identifier) {
  final email = identifier.trim();
  if (!isValidEmail(email)) return AppRouteNames.recoverAccount;
  return '${AppRouteNames.recoverAccount}?email=${Uri.encodeComponent(email)}';
}

/// Matches server messages from the account-deletion flow
/// (`/account-deletion/*`, plus login/register refusals while scheduled).
abstract final class AccountDeletionErrors {
  /// Exact 401 body for a wrong password on `/account-deletion/request`.
  /// Not a dead session — must never sign the user out.
  static const invalidPassword = 'Invalid password.';

  static bool _has(String? message, String needle) =>
      message != null && message.toLowerCase().contains(needle);

  /// Login / register refused: account is inside the 7-day recovery window.
  static bool isScheduledForDeletion(String? message) =>
      _has(message, 'scheduled for deletion');

  /// Request refused: the account is gone server-side; sign out locally.
  static bool isAlreadyDeleted(String? message) =>
      _has(message, 'account not found or already deleted');

  /// Recover refused: the 7 days are over, only a new account is possible.
  static bool isRecoveryWindowEnded(String? message) =>
      _has(message, 'recovery window has ended') ||
      _has(message, 'can no longer be restored');
}
