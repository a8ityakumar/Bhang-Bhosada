import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/app_profile.dart';

/// ViewModel managing the signed-in user's profile editing and sign-out flow.
class ProfileViewModel extends ChangeNotifier {
  /// Creates a [ProfileViewModel].
  ProfileViewModel({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
  })  : _authRepository = authRepository,
        _profileRepository = profileRepository;

  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;
  final ImagePicker _imagePicker = ImagePicker();

  AppProfile? _profile;
  Uint8List? _pendingAvatarBytes;
  String? _pendingAvatarFileName;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  String? _successMessage;

  /// Loaded user profile.
  AppProfile? get profile => _profile;

  /// Newly selected avatar bytes awaiting upload.
  Uint8List? get pendingAvatarBytes => _pendingAvatarBytes;

  /// Whether the initial profile fetch is running.
  bool get isLoading => _isLoading;

  /// Whether profile updates are currently saving.
  bool get isSaving => _isSaving;

  /// Latest error message, if any.
  String? get errorMessage => _errorMessage;

  /// Latest confirmation message, if any.
  String? get successMessage => _successMessage;

  /// Signed-in user email address, if available.
  String? get email => _authRepository.currentUser?.email;

  /// Loads the current user's profile from Supabase.
  Future<void> load() async {
    final user = _authRepository.currentUser;
    if (user == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _profileRepository.getProfile(user.id) ??
          AppProfile(
            id: user.id,
            displayName: user.email?.split('@').first ?? 'Member',
          );
    } catch (_) {
      _errorMessage = 'Could not load profile.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Picks a new avatar image from the gallery.
  Future<void> pickAvatar() async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (picked == null) return;

    _pendingAvatarBytes = await picked.readAsBytes();
    _pendingAvatarFileName = p.basename(picked.name);
    _successMessage = null;
    notifyListeners();
  }

  /// Persists updated profile fields to Supabase.
  Future<void> save({
    required String displayName,
    required String campusTag,
    required String username,
  }) async {
    final user = _authRepository.currentUser;
    if (user == null) return;

    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      _profile = await _profileRepository.saveProfile(
        userId: user.id,
        displayName: displayName,
        campusTag: campusTag,
        username: username,
        avatarBytes: _pendingAvatarBytes,
        avatarFileName: _pendingAvatarFileName,
      );
      _pendingAvatarBytes = null;
      _pendingAvatarFileName = null;
      _successMessage = 'Profile saved.';
    } on PostgrestException catch (error) {
      _errorMessage = error.message;
    } on StorageException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Failed to save profile.';
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Signs out the current user.
  Future<void> signOut() => _authRepository.signOut();
}
