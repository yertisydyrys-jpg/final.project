import 'package:equatable/equatable.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthProfileLoading extends AuthState {
  const AuthProfileLoading();
}

class AuthProfileError extends AuthState {
  const AuthProfileError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class AuthSuccess extends AuthState {
  const AuthSuccess({
    required this.userId,
    required this.username,
    required this.email,
    required this.role,
  });

  final String userId;
  final String username;
  final String email;
  final String role;

  @override
  List<Object?> get props => [userId, username, email, role];
}

class AuthConfirmationRequired extends AuthState {
  const AuthConfirmationRequired(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

class AuthError extends AuthState {
  const AuthError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
