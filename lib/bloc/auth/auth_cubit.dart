import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(const AuthInitial());

  Future<void> login(String email, String password) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      emit(const AuthError('Please enter your email and password'));
      return;
    }

    emit(const AuthLoading());

    try {
      await Future<void>.delayed(const Duration(seconds: 1));
      final valid =
          trimmedEmail == 'student@narxoz.kz' && password == '123456';

      if (valid) {
        final username = trimmedEmail.split('@').first;
        emit(AuthSuccess(username: username, email: trimmedEmail));
      } else {
        emit(const AuthError('Invalid email or password'));
      }
    } catch (error) {
      emit(AuthError(error.toString()));
    }
  }
}
