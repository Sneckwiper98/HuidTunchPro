import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import 'local_user_repository.dart';

class AuthState {
  final UserModel? currentUser;
  final bool isLoading;
  final String? errorMessage;

  AuthState({
    this.currentUser,
    this.isLoading = false,
    this.errorMessage,
  });

  bool get isAuthenticated => currentUser != null;
  bool get isDeveloper => currentUser?.isDeveloper ?? false;
  bool get isAdmin => currentUser?.isAdmin ?? false;
  bool get isOperator => currentUser?.isOperator ?? false;

  AuthState copyWith({
    UserModel? currentUser,
    bool? isLoading,
    String? errorMessage,
    bool clearUser = false,
  }) {
    return AuthState(
      currentUser: clearUser ? null : (currentUser ?? this.currentUser),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final LocalUserRepository _userRepo;

  AuthNotifier(this._userRepo) : super(AuthState()) {
    // Default session: initially unauthenticated so user can login,
    // or auto-authenticate if needed.
  }

  /// Logs in a user by username and password / PIN
  Future<bool> login(String username, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final user = await _userRepo.authenticate(username, password);
      if (user != null) {
        state = state.copyWith(currentUser: user, isLoading: false, errorMessage: null);
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Invalid username or password. Please verify credentials.',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Login error: ${e.toString()}',
      );
      return false;
    }
  }

  /// Master Developer login via PIN (9326) or Key
  Future<bool> developerLogin(String pinOrKey) async {
    return await login('isecure', pinOrKey);
  }

  /// Fast login for staff demo/quick access
  Future<bool> quickLoginAs(String role) async {
    if (role == 'admin') {
      return await login('admin', 'admin123');
    } else if (role == 'operator') {
      return await login('operator', '1234');
    } else if (role == 'developer') {
      return await developerLogin('9326');
    }
    return false;
  }

  /// Logs out the current session
  void logout() {
    state = state.copyWith(clearUser: true, errorMessage: null, isLoading: false);
  }

  /// Updates current user profile in state
  void updateCurrentUser(UserModel user) {
    state = state.copyWith(currentUser: user);
  }
}

final userRepoProvider = Provider((ref) => LocalUserRepository());

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repo = ref.watch(userRepoProvider);
  return AuthNotifier(repo);
});

final usersListProvider = FutureProvider<List<UserModel>>((ref) async {
  final repo = ref.watch(userRepoProvider);
  return repo.getAllUsers();
});
