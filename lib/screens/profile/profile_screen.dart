import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:insafehands/config/app_layout.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/models/user.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/widgets/app_form_field.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _api = ApiService();
  final _formKey = GlobalKey<FormState>();

  final _firstName = TextEditingController();
  final _middleName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _userName = TextEditingController();
  final _role = TextEditingController();
  final _reportingUser = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _isEdit = false;
  User? _profile;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfile());
  }

  @override
  void dispose() {
    _firstName.dispose();
    _middleName.dispose();
    _lastName.dispose();
    _email.dispose();
    _mobile.dispose();
    _userName.dispose();
    _role.dispose();
    _reportingUser.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final sessionUser = context.read<AuthProvider>().user;
    if (sessionUser == null) {
      setState(() {
        _loading = false;
        _error = 'Not signed in';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await _api.getUserById(sessionUser.id);
      if (!mounted) return;

      if (result.isSuccess && result.data != null) {
        _applyUser(result.data!);
        context.read<AuthProvider>().setUser(result.data!);
        setState(() => _loading = false);
        return;
      }

      _applyUser(sessionUser);
      setState(() {
        _loading = false;
        _error = result.message;
      });
    } catch (_) {
      if (!mounted) return;
      _applyUser(sessionUser);
      setState(() {
        _loading = false;
        _error = 'Unable to load profile';
      });
    }
  }

  void _applyUser(User user) {
    _profile = user;
    _firstName.text = user.firstName;
    _middleName.text = user.middleName;
    _lastName.text = user.lastName;
    _email.text = user.emailId;
    _mobile.text = user.contactNo;
    _userName.text = user.userName;
    _role.text = user.displayRole;
    _reportingUser.text = user.reportingUserName;
  }

  void _cancelEdit() {
    if (_profile != null) _applyUser(_profile!);
    setState(() => _isEdit = false);
  }

  Future<void> _save() async {
    if (_profile == null) return;
    if (!_formKey.currentState!.validate()) return;

    final updated = _profile!.copyWith(
      firstName: _firstName.text.trim(),
      middleName: _middleName.text.trim(),
      lastName: _lastName.text.trim(),
      emailId: _email.text.trim().toLowerCase(),
    );

    setState(() => _saving = true);
    final ok = await context.read<AuthProvider>().updateProfile(updated);
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      _profile = context.read<AuthProvider>().user;
      if (_profile != null) _applyUser(_profile!);
      setState(() => _isEdit = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved successfully')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.read<AuthProvider>().error ?? 'Unable to save profile',
        ),
      ),
    );
  }

  String? _nameValidator(String? value, {required bool requiredField}) {
    final text = value?.trim() ?? '';
    if (requiredField && text.isEmpty) return 'This field is required';
    if (text.isEmpty) return null;
    if (text.length < 2) return 'Enter at least 2 characters';
    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(text)) {
      return 'Allow only letters';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = _profile ?? context.watch<AuthProvider>().user;

    return ColoredBox(
      color: AppColors.cream,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: AppLayout.page,
                children: [
                  _ProfileHeader(
                    user: user,
                    isEdit: _isEdit,
                    onEdit: () => setState(() => _isEdit = true),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Colors.orange.shade800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.brandBlue.withValues(alpha: 0.08),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.brandBlue.withValues(alpha: 0.05),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        AppFormField(
                          label: 'First Name',
                          controller: _firstName,
                          required: true,
                          readOnly: !_isEdit,
                          validator: (v) =>
                              _nameValidator(v, requiredField: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-Z\s]'),
                            ),
                          ],
                          maxLength: 20,
                        ),
                        const SizedBox(height: 16),
                        AppFormField(
                          label: 'Middle Name',
                          controller: _middleName,
                          readOnly: !_isEdit,
                          validator: (v) =>
                              _nameValidator(v, requiredField: false),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-Z\s]'),
                            ),
                          ],
                          maxLength: 20,
                        ),
                        const SizedBox(height: 16),
                        AppFormField(
                          label: 'Last Name',
                          controller: _lastName,
                          required: true,
                          readOnly: !_isEdit,
                          validator: (v) =>
                              _nameValidator(v, requiredField: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-Z\s]'),
                            ),
                          ],
                          maxLength: 20,
                        ),
                        const SizedBox(height: 16),
                        AppFormField(
                          label: 'Email',
                          controller: _email,
                          required: true,
                          readOnly: true,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),
                        AppFormField(
                          label: 'Mobile No.',
                          controller: _mobile,
                          required: true,
                          readOnly: true,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 16),
                        AppFormField(
                          label: 'User Name',
                          controller: _userName,
                          required: true,
                          readOnly: true,
                        ),
                        const SizedBox(height: 16),
                        AppFormField(
                          label: 'Role',
                          controller: _role,
                          required: true,
                          readOnly: true,
                        ),
                        const SizedBox(height: 16),
                        AppFormField(
                          label: 'Reporting User',
                          controller: _reportingUser,
                          required: true,
                          readOnly: true,
                        ),
                      ],
                    ),
                  ),
                  if (_isEdit) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _saving ? null : _cancelEdit,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.brandBlue,
                              side: const BorderSide(color: AppColors.brandBlue),
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.brandBlue,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _saving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Save'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.user,
    required this.isEdit,
    required this.onEdit,
  });

  final User? user;
  final bool isEdit;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final initials = (user?.firstName.isNotEmpty == true
            ? user!.firstName[0]
            : user?.userName.isNotEmpty == true
                ? user!.userName[0]
                : 'U')
        .toUpperCase();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.softYellow,
            border: Border.all(
              color: AppColors.brandBlue.withValues(alpha: 0.15),
              width: 2,
            ),
            image: user?.profilePic.isNotEmpty == true
                ? DecorationImage(
                    image: NetworkImage(user!.profilePic),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          alignment: Alignment.center,
          child: user?.profilePic.isNotEmpty == true
              ? null
              : Text(
                  initials,
                  style: AppTypography.cardTitleStyle(
                    color: AppColors.brandBlue,
                  ).copyWith(fontSize: 28),
                ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user?.fullName ?? 'My Profile',
                style: AppTypography.cardTitleStyle(color: AppColors.brandBlue),
              ),
              const SizedBox(height: 4),
              Text(
                user?.displayRole.isNotEmpty == true
                    ? user!.displayRole
                    : 'Profile details',
                style: AppTypography.bodyStyle(
                  color: AppColors.brandBlue.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
        if (!isEdit)
          Material(
            color: AppColors.brandYellow,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Text(
                  'Edit',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandBlack,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
