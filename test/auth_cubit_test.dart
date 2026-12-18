import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hello_yer/bloc/auth/auth_cubit.dart';
import 'package:flutter_hello_yer/bloc/auth/auth_state.dart';
import 'package:flutter_hello_yer/repositories/auth_repository.dart';

void main() {
  test('registration without a session requires email confirmation', () async {
    final cubit = AuthCubit(repository: _FakeAuthRepository());
    await cubit.register(
      fullName: 'New customer',
      email: 'customer@example.com',
      password: 'secure-password',
    );

    expect(cubit.state, const AuthConfirmationRequired('customer@example.com'));
    await cubit.close();
  });

  test('authentication success carries the profile role', () async {
    final cubit = AuthCubit(
      repository: _FakeAuthRepository(
        user: const AuthenticatedUser(
          id: 'user-id',
          email: 'admin@example.com',
          fullName: 'Store admin',
          role: 'admin',
        ),
      ),
    );
    await cubit.login('admin@example.com', 'password');

    expect(
      cubit.state,
      const AuthSuccess(
        userId: 'user-id',
        username: 'Store admin',
        email: 'admin@example.com',
        role: 'admin',
      ),
    );
    await cubit.close();
  });

  test(
    'restored sessions load and confirm the server profile before success',
    () async {
      final cubit = AuthCubit(
        repository: _FakeAuthRepository(
          user: const AuthenticatedUser(
            id: 'user-id',
            email: 'admin@example.com',
            fullName: 'Store admin',
            role: 'admin',
          ),
        ),
      );
      final states = <AuthState>[];
      final subscription = cubit.stream.listen(states.add);

      await cubit.restoreSession();
      await Future<void>.delayed(Duration.zero);

      expect(states.first, isA<AuthProfileLoading>());
      expect(cubit.state, isA<AuthSuccess>());
      expect((cubit.state as AuthSuccess).role, 'admin');
      await subscription.cancel();
      await cubit.close();
    },
  );

  test('profile restore failures leave no authenticated role', () async {
    final cubit = AuthCubit(
      repository: _FakeAuthRepository(
        restoreError: const AuthProfileLoadException('profile unavailable'),
      ),
    );

    await cubit.restoreSession();

    expect(cubit.state, isA<AuthProfileError>());
    expect(cubit.state, isNot(isA<AuthSuccess>()));
    await cubit.close();
  });

  test(
    'unconfigured authentication reports setup instead of succeeding',
    () async {
      final cubit = AuthCubit();
      await cubit.login('person@example.com', 'password');

      expect(cubit.state, isA<AuthError>());
      expect(
        (cubit.state as AuthError).message,
        contains('SUPABASE_PUBLISHABLE_KEY'),
      );
      await cubit.close();
    },
  );
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.user, this.restoreError});

  final AuthenticatedUser? user;
  final Object? restoreError;

  @override
  Future<AuthenticatedUser> signIn(String email, String password) async {
    final result = user;
    if (result == null) throw StateError('No test user configured.');
    return result;
  }

  @override
  Future<AuthenticatedUser?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async => user;

  @override
  Future<AuthenticatedUser?> restoreSession() async {
    if (restoreError case final error?) throw error;
    return user;
  }

  @override
  Future<void> signOut() async {}
}
