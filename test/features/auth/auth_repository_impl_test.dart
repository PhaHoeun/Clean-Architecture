import 'package:clean_architecture/core/storage/secure_storage.dart';
import 'package:clean_architecture/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:clean_architecture/features/auth/data/models/auth_user_dto.dart';
import 'package:clean_architecture/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class MockSecureStorage extends Mock implements SecureStorage {}

void main() {
  late MockAuthRemoteDataSource mockRemote;
  late MockSecureStorage mockSecureStorage;
  late AuthRepositoryImpl repository;

  const dtoWithTokens = AuthUserDto(
    id: 1,
    username: 'emilys',
    email: 'emily.johnson@x.dummyjson.com',
    firstName: 'Emily',
    lastName: 'Johnson',
    gender: 'female',
    image: '',
    accessToken: 'access_123',
    refreshToken: 'refresh_456',
  );

  setUp(() {
    mockRemote = MockAuthRemoteDataSource();
    mockSecureStorage = MockSecureStorage();
    repository = AuthRepositoryImpl(
      remoteDataSource: mockRemote,
      secureStorage: mockSecureStorage,
    );
  });

  test('login saves tokens in SecureStorage', () async {
    when(() => mockRemote.login(username: 'emilys', password: 'emilyspass'))
        .thenAnswer((_) async => dtoWithTokens);
    when(
      () => mockSecureStorage.saveTokens(
        accessToken: 'access_123',
        refreshToken: 'refresh_456',
      ),
    ).thenAnswer((_) async {});

    final user = await repository.login(
      username: 'emilys',
      password: 'emilyspass',
    );

    expect(user.username, 'emilys');
    verify(
      () => mockSecureStorage.saveTokens(
        accessToken: 'access_123',
        refreshToken: 'refresh_456',
      ),
    ).called(1);
  });

  test(
    'restoreSession returns null without calling API when no token exists',
    () async {
      when(() => mockSecureStorage.getAccessToken())
          .thenAnswer((_) async => null);

      final user = await repository.restoreSession();

      expect(user, isNull);
      verifyNever(() => mockRemote.getCurrentUser());
    },
  );

  test('logout clears SecureStorage tokens', () async {
    when(() => mockSecureStorage.clearTokens()).thenAnswer((_) async {});

    await repository.logout();

    verify(() => mockSecureStorage.clearTokens()).called(1);
  });
}
