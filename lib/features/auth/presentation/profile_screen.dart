import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:student_task_manager/features/auth/controller.dart';
import 'package:student_task_manager/features/auth/data/models/user_model.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _controller = AuthController();
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _studentIdController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isLoading = true;
  bool _isSaving = false;
  User? _user;
  String? _photoPath;
  String? _gender;
  int? _level;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _studentIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _user == null
            ? const Center(child: Text('No active profile found.'))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Card(
                      elevation: 6,
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildAvatar(),
                              const SizedBox(height: 24),
                              TextFormField(
                                controller: _fullNameController,
                                decoration: const InputDecoration(
                                  labelText: 'Full Name',
                                  border: OutlineInputBorder(),
                                ),
                                validator: _controller.validateFullName,
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _emailController,
                                readOnly: true,
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _studentIdController,
                                readOnly: true,
                                decoration: const InputDecoration(
                                  labelText: 'Student ID',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Gender',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              RadioListTile<String>(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Male'),
                                value: 'Male',
                                groupValue: _gender,
                                onChanged: (value) {
                                  setState(() {
                                    _gender = value;
                                  });
                                },
                              ),
                              RadioListTile<String>(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Female'),
                                value: 'Female',
                                groupValue: _gender,
                                onChanged: (value) {
                                  setState(() {
                                    _gender = value;
                                  });
                                },
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<int>(
                                value: _level,
                                decoration: const InputDecoration(
                                  labelText: 'Academic Level',
                                  border: OutlineInputBorder(),
                                ),
                                items: const [1, 2, 3, 4]
                                    .map(
                                      (level) => DropdownMenuItem(
                                        value: level,
                                        child: Text(level.toString()),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _level = value;
                                  });
                                },
                              ),
                              const SizedBox(height: 24),
                              FilledButton(
                                onPressed: _isSaving ? null : _saveProfile,
                                child: _isSaving
                                    ? const SizedBox(
                                        height: 18,
                                        width: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Save changes'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildAvatar() {
    final imagePath = _photoPath;
    final image = imagePath == null || imagePath.isEmpty
        ? null
        : File(imagePath);

    return Column(
      children: [
        CircleAvatar(
          radius: 52,
          backgroundColor: Colors.deepPurple.shade100,
          backgroundImage: image == null ? null : FileImage(image),
          child: image == null ? const Icon(Icons.person, size: 52) : null,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _pickFromCamera,
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Camera'),
            ),
            OutlinedButton.icon(
              onPressed: _pickFromGallery,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Gallery'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _loadProfile() async {
    final user = await _controller.getCurrentUser();
    if (!mounted) {
      return;
    }

    setState(() {
      _user = user;
      _isLoading = false;
      _fullNameController.text = user?.fullName ?? '';
      _emailController.text = user?.email ?? '';
      _studentIdController.text = user?.studentId ?? '';
      _gender = user?.gender;
      _level = user?.level;
      _photoPath = user?.photoPath;
    });
  }

  Future<void> _pickFromCamera() async {
    final image = await _imagePicker.pickImage(source: ImageSource.camera);
    if (image == null) {
      return;
    }

    setState(() {
      _photoPath = image.path;
    });
  }

  Future<void> _pickFromGallery() async {
    final image = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (image == null) {
      return;
    }

    setState(() {
      _photoPath = image.path;
    });
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final error = await _controller.updateProfile(
      fullName: _fullNameController.text,
      gender: _gender,
      level: _level,
      photoPath: _photoPath,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaving = false;
    });

    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated successfully.')),
    );
  }
}
