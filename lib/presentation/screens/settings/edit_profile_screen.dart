import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/cloudinary_url_helper.dart';
import '../../../domain/repository/note_repository.dart';
import '../../providers/auth_provider.dart';
import '../../providers/user_profile_provider.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  File? _selectedImage;
  bool _isSaving = false;
  String? _uploadError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profile = ref.read(userProfileProvider).value;
      if (profile != null) {
        _nameController.text = profile.displayName;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        setState(() {
          _selectedImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: $e')),
        );
      }
    }
  }

  void _showImageSourceActionSheet(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: tokens.surface,
      elevation: 0,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: NoteSyncSpacing.xl,
            horizontal: NoteSyncSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Select Profile Photo',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: tokens.inkPrimary,
                ),
              ),
              const SizedBox(height: NoteSyncSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildSourceOption(
                    tokens: tokens,
                    icon: Icons.photo_library_outlined,
                    label: 'Gallery',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _pickImage(ImageSource.gallery);
                    },
                  ),
                  _buildSourceOption(
                    tokens: tokens,
                    icon: Icons.camera_alt_outlined,
                    label: 'Camera',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _pickImage(ImageSource.camera);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSourceOption({
    required NoteSyncTokens tokens,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: tokens.subtleFill,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NoteSyncRadii.card),
        side: BorderSide(
          color: tokens.border,
          width: NoteSyncBorders.hairlineWidth,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NoteSyncRadii.card),
        child: Container(
          width: 110,
          padding: const EdgeInsets.all(NoteSyncSpacing.lg),
          child: Column(
            children: [
              Icon(icon, size: 28, color: tokens.accent),
              const SizedBox(height: NoteSyncSpacing.sm),
              Text(
                label,
                style: TextStyle(
                  color: tokens.inkPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final uid = ref.read(userIdProvider);
    if (uid == null) return;

    setState(() {
      _isSaving = true;
      _uploadError = null;
    });

    try {
      String? photoUrl = ref.read(userProfileProvider).value?.photoUrl;

      if (_selectedImage != null) {
        final repository = sl<NoteRepository>();
        final uploadResult = await repository.uploadMedia(_selectedImage!.path);

        uploadResult.fold(
          (url) {
            photoUrl = url;
          },
          (failure) {
            throw Exception(failure.message);
          },
        );
      }

      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'displayName': _nameController.text.trim(),
        'photoUrl': photoUrl,
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() {
        _uploadError = e.toString().replaceAll('Exception:', '').trim();
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);
    final profileAsync = ref.watch(userProfileProvider);

    return Scaffold(
      backgroundColor: tokens.canvas,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: tokens.canvas,
        title: const Text('Edit Profile'),
        actions: [
          if (!_isSaving)
            IconButton(
              icon: Icon(Icons.check_rounded, color: tokens.inkPrimary),
              tooltip: 'Save',
              onPressed: _saveProfile,
            ),
        ],
      ),
      body: profileAsync.when(
        data: (profile) {
          if (profile == null) {
            return Center(
              child: Text(
                'Please log in to manage your profile.',
                style: TextStyle(color: tokens.inkMuted),
              ),
            );
          }

          final email = profile.email;
          final initialSource =
              profile.displayName.isNotEmpty ? profile.displayName : email;
          final fallbackInitials = initialSource.isNotEmpty
              ? initialSource.substring(0, 1).toUpperCase()
              : 'N';

          return Stack(
            children: [
              Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: NoteSyncSpacing.xl,
                    vertical: NoteSyncSpacing.xxl,
                  ),
                  children: [
                    Center(
                      child: Stack(
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: tokens.border,
                                width: NoteSyncBorders.hairlineWidth,
                              ),
                            ),
                            child: ClipOval(
                              child: _selectedImage != null
                                  ? Image.file(
                                      _selectedImage!,
                                      width: 120,
                                      height: 120,
                                      fit: BoxFit.cover,
                                    )
                                  : (profile.photoUrl != null
                                      ? Image.network(
                                          optimizeCloudinaryUrl(
                                            profile.photoUrl!,
                                            width: 400,
                                          ),
                                          width: 120,
                                          height: 120,
                                          fit: BoxFit.cover,
                                          loadingBuilder: (
                                            context,
                                            child,
                                            loadingProgress,
                                          ) {
                                            if (loadingProgress == null) {
                                              return child;
                                            }
                                            return _buildFallbackInitialsAvatar(
                                              tokens,
                                              fallbackInitials,
                                            );
                                          },
                                          errorBuilder: (
                                            context,
                                            error,
                                            stackTrace,
                                          ) =>
                                              _buildFallbackInitialsAvatar(
                                            tokens,
                                            fallbackInitials,
                                          ),
                                        )
                                      : _buildFallbackInitialsAvatar(
                                          tokens,
                                          fallbackInitials,
                                        )),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Material(
                              elevation: 0,
                              shape: CircleBorder(
                                side: BorderSide(
                                  color: tokens.canvas,
                                  width: 2,
                                ),
                              ),
                              color: tokens.accent,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => _showImageSourceActionSheet(context),
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Icon(
                                    Icons.camera_alt_outlined,
                                    size: 18,
                                    color: tokens.onAccent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (_uploadError != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 14,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.danger.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(NoteSyncRadii.input),
                          border: Border.all(
                            color: tokens.danger.withValues(alpha: 0.4),
                            width: NoteSyncBorders.hairlineWidth,
                          ),
                        ),
                        child: Text(
                          _uploadError!,
                          style: TextStyle(color: tokens.danger, fontSize: 13),
                        ),
                      ),
                      const SizedBox(height: NoteSyncSpacing.xl),
                    ],
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Display Name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Name cannot be empty';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: NoteSyncSpacing.xl),
                    TextFormField(
                      initialValue: email,
                      enabled: false,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email_outlined),
                        helperText: 'Email address cannot be changed.',
                      ),
                    ),
                  ],
                ),
              ),
              if (_isSaving)
                Container(
                  color: Colors.black.withValues(alpha: 0.35),
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(NoteSyncRadii.card),
                        border: Border.all(
                          color: tokens.border,
                          width: NoteSyncBorders.hairlineWidth,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Text(
                              _selectedImage != null
                                  ? 'Uploading picture & saving profile...'
                                  : 'Saving profile updates...',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: tokens.inkPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Text(
            'Error loading profile: $err',
            style: TextStyle(color: tokens.danger),
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackInitialsAvatar(NoteSyncTokens tokens, String initials) {
    return Container(
      width: 120,
      height: 120,
      color: tokens.subtleFill,
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 42,
          fontWeight: FontWeight.w600,
          color: tokens.inkPrimary,
        ),
      ),
    );
  }
}
