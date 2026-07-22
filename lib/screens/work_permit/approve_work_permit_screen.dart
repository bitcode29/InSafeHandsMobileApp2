import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/models/work_permit_form_state.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/image_upload.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/work_permit_history.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';
import 'package:insafehands/widgets/work_permit_basic_data_card.dart';
import 'package:provider/provider.dart';

/// Area In-charge (SI) approval — mirrors MobileWeb `status-action-work-permit`.
/// Approve / Reject stay disabled until [siteVerify] is turned on.
class ApproveWorkPermitScreen extends StatefulWidget {
  const ApproveWorkPermitScreen({
    super.key,
    required this.recordId,
    this.initialItem,
  });

  final int recordId;
  final Map<String, dynamic>? initialItem;

  @override
  State<ApproveWorkPermitScreen> createState() =>
      _ApproveWorkPermitScreenState();
}

class _ApproveWorkPermitScreenState extends State<ApproveWorkPermitScreen> {
  final _api = ApiService();
  final _commentController = TextEditingController();

  Map<String, dynamic>? _permit;
  int _phase = 1;
  bool _loading = true;
  bool _submitting = false;

  bool _siteVerify = false;
  String _userImage = '';
  String _userSignature = '';
  List<PrecautionGroup> _precautionGroups = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _mapsFrom(Map<String, dynamic> record) {
    final existingMaps = record['precautionsMaps'];
    if (existingMaps is! List) return const [];
    return existingMaps
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> _bootstrap() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      final fetched = await _api.getModuleById(
        ModuleKind.workPermit.getByIdPath(widget.recordId),
      );
      final precautions = await _api.getPrecautions();
      final record = fetched.isSuccess && fetched.data != null
          ? fetched.data!
          : widget.initialItem;

      if (!mounted) return;

      if (record == null) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(fetched.message ?? 'Unable to load work permit'),
            backgroundColor: AppColors.danger,
          ),
        );
        return;
      }

      final maps = _mapsFrom(record);
      var groups = WorkPermitFormState.groupsFromApi(
        precautions.data ?? const [],
        ProjectUsers.asInt(record['permitId']),
        existingMaps: maps,
      );
      if (groups.isEmpty && maps.isNotEmpty) {
        groups = WorkPermitFormState.groupsFromExistingMaps(maps);
      }

      if (!WorkPermitHistory.isSiApprovalPending(record, user.id)) {
        setState(() {
          _permit = record;
          _precautionGroups = groups;
          _loading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This permit is not pending your approval'),
          ),
        );
        return;
      }

      setState(() {
        _permit = record;
        _precautionGroups = groups;
        _phase = WorkPermitHistory.approvalPhase(record, user.id);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load work permit'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _pickAttachment() async {
    try {
      final dataUrl = await pickCompressedImageDataUrl();
      if (dataUrl == null) return;
      setState(() => _userImage = dataUrl);
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    }
  }

  bool get _canSubmit => !_submitting && _siteVerify;

  Future<void> _submit({required int status}) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    if (!_siteVerify) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please activate Site Verified first')),
      );
      return;
    }
    if (_userSignature.trim().isEmpty || _userSignature == 'abcd') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Initials are required')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final result = await _api.changeWorkPermitStatus(
        payload: {
          'id': widget.recordId,
          'userId': user.id,
          'userSignature': _userSignature,
          'userImage': _userImage,
          'comment': _commentController.text.trim(),
          'siteVerify': _siteVerify,
          'status': status,
          'phase': _phase,
        },
      );
      if (!mounted) return;

      if (result.isSuccess) {
        final msg = status == 2
            ? 'Work Permit Approved Successfully'
            : 'Work Permit Rejected Successfully';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColors.brandBlue),
        );
        context.go(ModuleKind.workPermit.postSaveRoute);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message ?? 'Unable to update work permit'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Network error. Please try again.'),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final actionBy = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName
        : (user?.userName ?? '-');
    final permit = _permit;
    final title = permit == null
        ? 'Work Permit Approval'
        : WorkPermitHistory.permitTitle(permit);

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          PageSubHeader(
            title: 'Approve Work Permit',
            onBack: () => context.go(ModuleKind.workPermit.postSaveRoute),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                if (permit != null) ...[
                  WorkPermitBasicDataCard(
                    permit: permit,
                    precautionGroups: _precautionGroups,
                    title: title,
                    recordId: widget.recordId,
                  ),
                  const SizedBox(height: 16),
                ],
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.brandBlue.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Initials of Area Incharge',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.brandBlue,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Action taken by',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandBlue,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        initialValue: actionBy,
                        readOnly: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.inputFill,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Site Verified? ',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.brandBlue,
                                    ),
                                  ),
                                  TextSpan(
                                    text: '*',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Switch.adaptive(
                            value: _siteVerify,
                            activeTrackColor: AppColors.brandBlue,
                            onChanged: _submitting
                                ? null
                                : (value) => setState(() => _siteVerify = value),
                          ),
                          Text(
                            _siteVerify ? 'Yes' : 'No',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Attachment ',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.brandBlue,
                              ),
                            ),
                            TextSpan(
                              text: '*',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Colors.red,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _submitting ? null : _pickAttachment,
                        icon: const Icon(Icons.attach_file),
                        label: Text(
                          _userImage.isEmpty ? 'Add attachment' : 'Change attachment',
                        ),
                      ),
                      if (_userImage.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Attachment added',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      const Text(
                        'Comment',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandBlue,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _commentController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'Comment',
                          filled: true,
                          fillColor: AppColors.inputFill,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Initials *',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandBlue,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SignaturePadField(
                        initialData:
                            _userSignature.isEmpty ? null : _userSignature,
                        onSignatureChanged: (value) {
                          setState(() => _userSignature = value);
                        },
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _canSubmit
                                  ? () => _submit(status: 3)
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    AppColors.danger.withValues(alpha: 0.35),
                                minimumSize: const Size(0, 52),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _submitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _canSubmit
                                  ? () => _submit(status: 2)
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade600,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    Colors.green.withValues(alpha: 0.35),
                                minimumSize: const Size(0, 52),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Approve'),
                            ),
                          ),
                        ],
                      ),
                      if (!_siteVerify) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Activate Site Verified to enable Approve / Reject.',
                          style: TextStyle(
                            color: Colors.orange.shade800,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
