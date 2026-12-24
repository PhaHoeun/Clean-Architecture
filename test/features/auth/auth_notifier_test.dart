import 'package:clean_architecture/core/error/app_failure.dart';
import 'package:clean_architecture/features/auth/domain/entities/auth_user.dart';
import 'package:clean_architecture/features/auth/domain/repositories/auth_repository.dart';
import 'package:clean_architecture/features/auth/presentation/notifiers/auth_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  const testUser = AuthUser(
    id: 1,
    username: 'emilys',
    email: 'emily.johnson@x.dummyjson.com',
    firstName: 'Emily',
    lastName: 'Johnson',
    gender: 'female',
    image: 'https://dummyjson.com/icon/emilys/128',
  );

  late MockAuthRepository mockRepo;

  setUp(() {
    mockRepo = MockAuthRepository();
  });

  ProviderContainer createContainer() {
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(mockRepo)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('build restores existing user session', () async {
    when(() => mockRepo.restoreSession()).thenAnswer((_) async => testUser);

    final container = createContainer();
    final user = await container.read(authNotifierProvider.future);

    expect(user, testUser);
    verify(() => mockRepo.restoreSession()).called(1);
  });

  test('login updates state with authenticated user', () async {
    when(() => mockRepo.restoreSession()).thenAnswer((_) async => null);
    when(() => mockRepo.login(username: 'emilys', password: 'emilyspass'))
        .thenAnswer((_) async => testUser);

    final container = createContainer();
    await container.read(authNotifierProvider.future);

    await container
        .read(authNotifierProvider.notifier)
        .login(username: 'emilys', password: 'emilyspass');

    expect(container.read(authNotifierProvider).value, testUser);
  });

  test('login exposes AuthFailure on invalid credentials', () async {
    when(() => mockRepo.restoreSession()).thenAnswer((_) async => null);
    when(() => mockRepo.login(username: 'bad', password: 'wrong'))
        .thenThrow(const AuthFailure('Invalid credentials'));

    final container = createContainer();
    await container.read(authNotifierProvider.future);

    await container
        .read(authNotifierProvider.notifier)
        .login(username: 'bad', password: 'wrong');

    final state = container.read(authNotifierProvider);
    expect(state.hasError, isTrue);
    expect(state.error, isA<AuthFailure>());
  });

  test('logout clears user state', () async {
    when(() => mockRepo.restoreSession()).thenAnswer((_) async => testUser);
    when(() => mockRepo.logout()).thenAnswer((_) async {});

    final container = createContainer();
    await container.read(authNotifierProvider.future);

    await container.read(authNotifierProvider.notifier).logout();

    expect(container.read(authNotifierProvider).value, isNull);
    verify(() => mockRepo.logout()).called(1);
  });
}
