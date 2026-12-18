import 'package:supabase_flutter/supabase_flutter.dart';

class AuthenticatedUser {
  const AuthenticatedUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
  });

  final String id;
  final String email;
  final String fullName;
  final String role;
}

class AuthRepository {
  const AuthRepository(this._client);

  final SupabaseClient _client;

  Future<AuthenticatedUser> signIn(String email, String password) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Sign in did not return a user.');
    }
    return _loadProfile(user.id, user.email ?? email);
  }

  Future<AuthenticatedUser?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Registration did not return a user.');
    }
    if (response.session == null) return null;
    return _loadProfile(user.id, user.email ?? email);
  }

  Future<AuthenticatedUser?> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _loadProfile(user.id, user.email ?? '');
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<AuthenticatedUser> _loadProfile(String userId, String email) async {
    try {
      final profile = await _client
          .from('profiles')
          .select('email, full_name, role')
          .eq('id', userId)
          .single();
      return AuthenticatedUser(
        id: userId,
        email: profile['email'] as String? ?? email,
        fullName: profile['full_name'] as String? ?? '',
        role: profile['role'] as String,
      );
    } catch (error) {
      throw AuthProfileLoadException(error.toString());
    }
  }
}

class AuthProfileLoadException implements Exception {
  const AuthProfileLoadException(this.message);

  final String message;

  @override
  String toString() => message;
}
