import 'package:flutter_bloc/flutter_bloc.dart';

import '../../repositories/auth_repository.dart';
import '../../repositories/supabase_configuration_exception.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({this.repository}) : super(const AuthInitial());

  final AuthRepository? repository;

  Future<void> login(String email, String password) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      emit(const AuthError('Please enter your email and password'));
      return;
    }

    emit(const AuthLoading());

    try {
      final user = await _requireRepository().signIn(trimmedEmail, password);
      emit(_success(user));
    } on AuthProfileLoadException catch (error) {
      emit(AuthProfileError('Could not load your profile: ${error.message}'));
    } catch (error) {
      emit(AuthError(_readableError(error)));
    }
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    emit(const AuthLoading());
    try {
      final user = await _requireRepository().signUp(
        fullName: fullName.trim(),
        email: email.trim(),
        password: password,
      );
      if (user == null) {
        emit(AuthConfirmationRequired(email.trim()));
      } else {
        emit(_success(user));
      }
    } on AuthProfileLoadException catch (error) {
      emit(AuthProfileError('Could not load your profile: ${error.message}'));
    } catch (error) {
      emit(AuthError(_readableError(error)));
    }
  }

  Future<void> restoreSession() async {
    final authRepository = repository;
    if (authRepository == null) return;
    emit(const AuthProfileLoading());
    try {
      final user = await authRepository.restoreSession();
      emit(user == null ? const AuthInitial() : _success(user));
    } on AuthProfileLoadException catch (error) {
      emit(AuthProfileError('Could not load your profile: ${error.message}'));
    } catch (error) {
      emit(
        AuthProfileError(
          'Could not restore your session: ${_readableError(error)}',
        ),
      );
    }
  }

  Future<void> retryProfileLoad() => restoreSession();

  Future<void> signOut() async {
    emit(const AuthProfileLoading());
    try {
      await _requireRepository().signOut();
      emit(const AuthInitial());
    } catch (error) {
      emit(AuthProfileError('Could not sign out: ${_readableError(error)}'));
    }
  }

  AuthRepository _requireRepository() {
    final authRepository = repository;
    if (authRepository == null) {
      throw const SupabaseConfigurationException();
    }
    return authRepository;
  }

  AuthSuccess _success(AuthenticatedUser user) => AuthSuccess(
    userId: user.id,
    username: user.fullName,
    email: user.email,
    role: user.role,
  );

  String _readableError(Object error) => error is SupabaseConfigurationException
      ? 'Supabase is not configured. Add SUPABASE_URL and '
            'SUPABASE_PUBLISHABLE_KEY to supabase_config.json.'
      : error.toString();
}
