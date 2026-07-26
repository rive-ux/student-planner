import 'dart:convert';



import 'package:file_picker/file_picker.dart';

import 'package:flutter/material.dart';

import 'package:provider/provider.dart';



import '../controllers/auth_controller.dart';
import '../utils/app_theme.dart';
import '../widgets/app_page_layout.dart';
import '../widgets/profile_avatar.dart';



class ProfileScreen extends StatefulWidget {

  const ProfileScreen({super.key});



  @override

  State<ProfileScreen> createState() => _ProfileScreenState();

}



class _ProfileScreenState extends State<ProfileScreen> {

  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;

  late TextEditingController _emailController;

  late TextEditingController _fieldOfStudyController;

  bool _isLoading = false;

  String? _profilePhotoBase64;



  @override

  void initState() {

    super.initState();

    _nameController = TextEditingController();

    _emailController = TextEditingController();

    _fieldOfStudyController = TextEditingController();

    WidgetsBinding.instance.addPostFrameCallback((_) {

      _loadProfileData();

    });

  }



  Future<void> _loadProfileData() async {
    final authController = Provider.of<AuthController>(context, listen: false);
    final user = authController.currentUser;
    if (user == null) return;

    await authController.loadProfile();
    final profile = authController.profile;

    if (!mounted) return;
    setState(() {
      _nameController.text = profile?.name ?? user.name;
      _emailController.text = profile?.email ?? user.email;
      _fieldOfStudyController.text = profile?.fieldOfStudy ?? '';
      _profilePhotoBase64 = profile?.profilePhoto;
    });
  }

  Future<void> _pickProfilePhoto() async {

    final authController = Provider.of<AuthController>(context, listen: false);

    final user = authController.currentUser;

    if (user == null) return;



    final result = await FilePicker.platform.pickFiles(

      type: FileType.image,

      withData: true,

      allowMultiple: false,

    );



    if (result == null || result.files.isEmpty) return;



    final file = result.files.single;

    final bytes = file.bytes;



    if (bytes == null) {

      if (mounted) {

        ScaffoldMessenger.of(context).showSnackBar(

          const SnackBar(

            content: Text('Could not read the selected image.'),

            backgroundColor: Colors.red,

          ),

        );

      }

      return;

    }



    final base64Image = base64Encode(bytes);

    if (!mounted) return;
    setState(() {
      _profilePhotoBase64 = base64Image;
    });
  }

  Future<void> _removeProfilePhoto() async {
    final authController = Provider.of<AuthController>(context, listen: false);
    final user = authController.currentUser;
    if (user == null) return;

    await authController.updateProfile(
      name: _nameController.text,
      fieldOfStudy: _fieldOfStudyController.text,
      profilePhoto: '',
    );

    if (!mounted) return;
    setState(() {
      _profilePhotoBase64 = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Photo removed successfully.'),
        backgroundColor: AppTheme.accentOrange,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authController =
          Provider.of<AuthController>(context, listen: false);
      final user = authController.currentUser;

      if (user != null) {
        await authController.updateProfile(
          name: _nameController.text,
          fieldOfStudy: _fieldOfStudyController.text,
          profilePhoto: _profilePhotoBase64,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User updated successfully.'),
            backgroundColor: AppTheme.accentOrange,
            duration: Duration(seconds: 2),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating profile: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }



  @override

  void dispose() {

    _nameController.dispose();

    _emailController.dispose();

    _fieldOfStudyController.dispose();

    super.dispose();

  }



  @override

  Widget build(BuildContext context) {

    final theme = Theme.of(context);



    return AppPageLayout(

      title: 'Profile',

      onBack: () => Navigator.of(context).pop(),

      body: Padding(

        padding: const EdgeInsets.all(24),

        child: Form(

          key: _formKey,

          child: SingleChildScrollView(

            child: Column(

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                Center(

                  child: Column(

                    children: [

                      ProfileAvatar(

                        photoBase64: _profilePhotoBase64,

                        size: 120,

                        onTap: _pickProfilePhoto,

                        showAddBadge: true,

                      ),

                      const SizedBox(height: 12),

                      TextButton.icon(

                        onPressed: _pickProfilePhoto,

                        icon: const Icon(Icons.add_a_photo),

                        label: const Text('Add photo'),

                        style: TextButton.styleFrom(

                          foregroundColor: AppTheme.accentOrange,

                        ),

                      ),

                      if (_profilePhotoBase64 != null &&

                          _profilePhotoBase64!.isNotEmpty) ...[

                        const SizedBox(height: 4),

                        TextButton.icon(

                          onPressed: _removeProfilePhoto,

                          icon: const Icon(Icons.delete_outline),

                          label: const Text('Remove photo'),

                          style: TextButton.styleFrom(

                            foregroundColor: Colors.red,

                          ),

                        ),

                      ],

                    ],

                  ),

                ),

                const SizedBox(height: 24),

                Text(

                  'Hello ${_nameController.text.isNotEmpty ? _nameController.text : 'there'}',

                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 28),

                ),

                const SizedBox(height: 8),

                Text(

                  'Update your profile information',

                  style: theme.textTheme.bodyMedium,

                ),

                const SizedBox(height: 32),

                _buildLabel(context, 'Name'),

                const SizedBox(height: 8),

                TextFormField(

                  controller: _nameController,

                  style: TextStyle(color: theme.colorScheme.onSurface),

                  validator: (value) {

                    if (value == null || value.trim().isEmpty) {

                      return 'Name is required';

                    }

                    return null;

                  },

                ),

                const SizedBox(height: 24),

                _buildLabel(context, 'Email'),

                const SizedBox(height: 8),

                TextFormField(

                  controller: _emailController,

                  readOnly: true,

                  keyboardType: TextInputType.emailAddress,

                  style: TextStyle(color: theme.colorScheme.onSurface),

                ),

                const SizedBox(height: 24),

                _buildLabel(context, 'Field of study'),

                const SizedBox(height: 8),

                TextFormField(

                  controller: _fieldOfStudyController,

                  style: TextStyle(color: theme.colorScheme.onSurface),

                ),

                const SizedBox(height: 32),

                SizedBox(

                  width: double.infinity,

                  child: ElevatedButton(

                    onPressed: _isLoading ? null : _saveProfile,

                    style: ElevatedButton.styleFrom(

                      padding: const EdgeInsets.symmetric(vertical: 16),

                      backgroundColor: AppTheme.accentOrange,

                      foregroundColor: Colors.white,

                      shape: RoundedRectangleBorder(

                        borderRadius: BorderRadius.circular(12),

                      ),

                    ),

                    child: _isLoading

                        ? const SizedBox(

                            height: 20,

                            width: 20,

                            child: CircularProgressIndicator(

                              strokeWidth: 2,

                              color: Colors.white,

                            ),

                          )

                        : const Text(

                            'Save',

                            style: TextStyle(

                              fontSize: 18,

                              fontWeight: FontWeight.bold,

                            ),

                          ),

                  ),

                ),

              ],

            ),

          ),

        ),

      ),

    );

  }



  Widget _buildLabel(BuildContext context, String text) {

    return Text(

      text,

      style: Theme.of(context).textTheme.bodyLarge?.copyWith(

            fontWeight: FontWeight.w500,

          ),

    );

  }

}


