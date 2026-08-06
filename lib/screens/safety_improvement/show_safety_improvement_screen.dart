import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/models/sis_form_state.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/image_upload.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/submission_history_refresh.dart';
import 'package:insafehands/widgets/app_snack.dart';
import 'package:insafehands/widgets/attachment_preview.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Assignee Take Action / View — MobileWeb `show-safety-improvement-slip`.
class ShowSafetyImprovementScreen extends StatefulWidget {
  const ShowSafetyImprovementScreen({
    super.key,
    required this.recordId,
    this.initialItem,
  });

  final int recordId;
  final Map<String, dynamic>? initialItem;

  @override
  State<ShowSafetyImprovementScreen> createState() =>
      _ShowSafetyImprovementScreenState();
}

class _ShowSafetyImprovementScreenState
    extends State<ShowSafetyImprovementScreen> {
  static final _dateFmt = DateFormat('MM/dd/yyyy');
  static final _timeFmt = DateFormat('hh:mm a');

  final _api = ApiService();
  final _commentController = TextEditingController();
  final _approveCommentController = TextEditingController();
  final _hazardHelper = SisFormState();

  Map<String, dynamic>? _item;
  List<Map<String, dynamic>> _hazards = [];
  bool _loading = true;
  bool _submitting = false;
  String _actionAttach = '';
  String _actionSignature = '';
  String _approveAttach = '';
  String _approveSignature = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _commentController.dispose();
    _approveCommentController.dispose();
    super.dispose();
  }

  bool get _canTakeAction {
    final user = context.read<AuthProvider>().user;
    if (user == null || _item == null) return false;
    final status = _item!['status']?.toString().trim() ?? '';
    final assignUserId = ProjectUsers.asInt(_item!['assignUserId']);
    return (status == 'New' || status == 'Rejected') &&
        assignUserId == user.id;
  }

  /// Issuer approval — MobileWeb `isEditApproval` (Pending + assuedUserId).
  bool get _canApprove {
    final user = context.read<AuthProvider>().user;
    if (user == null || _item == null) return false;
    final status = _item!['status']?.toString().trim() ?? '';
    final assuedUserId = ProjectUsers.asInt(_item!['assuedUserId']);
    return status == 'Pending' && assuedUserId == user.id;
  }

  bool get _showApprovalSection {
    if (_item == null) return false;
    final status = _item!['status']?.toString().trim() ?? '';
    return status == 'Pending' ||
        status == 'Approved' ||
        status == 'Rejected';
  }

  String _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty || text == '0' ? '-' : text;
  }

  String _dateLabel(dynamic raw) {
    if (raw == null || raw.toString().trim().isEmpty) return '-';
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) return raw.toString();
    return _dateFmt.format(parsed);
  }

  String _timeLabel(dynamic raw) {
    final text = raw?.toString().trim() ?? '';
    if (text.isEmpty) return '-';
    // Prefer HH:mm parse then format like web mobile (hh:mm a).
    final parts = text.split(':');
    if (parts.length >= 2) {
      final hour = int.tryParse(parts[0]) ?? 0;
      final minute = int.tryParse(parts[1].split(RegExp(r'\D')).first) ?? 0;
      final dt = DateTime(2000, 1, 1, hour, minute);
      return _timeFmt.format(dt);
    }
    return text;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      Map<String, dynamic>? record;
      final fetched = await _api.getModuleById(
        ModuleKind.safetyImprovement.getByIdPath(widget.recordId),
      );
      if (fetched.isSuccess && fetched.data != null) {
        record = _merge(fetched.data!, widget.initialItem);
      } else {
        record = widget.initialItem;
      }

      List<Map<String, dynamic>> master = const [];
      try {
        final hazards = await _api.getSafetyConditions();
        master = hazards.data ?? const [];
      } catch (_) {}

      if (!mounted) return;
      if (record == null) {
        setState(() => _loading = false);
        AppSnack.error(context, 'Unable to load record', title: 'Load failed');
        return;
      }

      _hazardHelper.loadFrom(record);
      _hazardHelper.applyHazardMaster(
        master,
        saved: _hazardHelper.safetyImprovmentMaps.isEmpty
            ? null
            : _hazardHelper.safetyImprovmentMaps,
      );

      final user = context.read<AuthProvider>().user;
      final actionName = _text(record['assignUserName']);
      final displayActionName = actionName != '-'
          ? actionName
          : (user?.fullName.trim().isNotEmpty == true ? user!.fullName : '-');

      setState(() {
        _item = record;
        _hazards = _hazardHelper.safetyImprovmentMaps
            .where((e) => ProjectUsers.asBool(e['isCheck']))
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _commentController.text =
            record!['assignDescription']?.toString() ?? '';
        _actionAttach = record['assignImages']?.toString() ?? '';
        _actionSignature = record['assignSignature']?.toString() ?? '';
        _approveCommentController.text =
            record['approveComment']?.toString() ?? '';
        _approveAttach = record['approverdImage']?.toString() ??
            record['approvedImage']?.toString() ??
            '';
        _approveSignature = record['approvedSignature']?.toString() ?? '';
        // Prefill action-taken-by name for assignee.
        if ((record['assignUserName']?.toString().trim().isEmpty ?? true) &&
            user != null) {
          _item = Map<String, dynamic>.from(record)
            ..['assignUserName'] = displayActionName;
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      if (widget.initialItem != null) {
        setState(() {
          _item = widget.initialItem;
          _loading = false;
        });
        return;
      }
      setState(() => _loading = false);
      AppSnack.error(context, 'Unable to load record', title: 'Load failed');
    }
  }

  Map<String, dynamic> _merge(
    Map<String, dynamic> api,
    Map<String, dynamic>? initial,
  ) {
    if (initial == null) return Map<String, dynamic>.from(api);
    final merged = Map<String, dynamic>.from(api);
    bool blank(dynamic v) {
      if (v == null) return true;
      if (v is String) return v.trim().isEmpty;
      if (v is List) return v.isEmpty;
      if (v is num) return v == 0;
      return false;
    }

    for (final key in const [
      'projectName',
      'projectId',
      'segment',
      'date',
      'time',
      'location',
      'assignDesignation',
      'assignUserName',
      'assignUserId',
      'assuedUserName',
      'assuedImages',
      'assuedSignature',
      'assignImages',
      'assignSignature',
      'assignDescription',
      'safetyImprovmentMaps',
      'status',
    ]) {
      if (blank(merged[key]) && !blank(initial[key])) {
        merged[key] = initial[key];
      }
    }
    return merged;
  }

  Future<void> _pickActionAttach() async {
    try {
      final dataUrl = await pickCompressedImageDataUrl();
      if (dataUrl == null) return;
      setState(() => _actionAttach = dataUrl);
    } on FormatException catch (e) {
      if (!mounted) return;
      AppSnack.error(context, e.message, title: 'Attachment');
    }
  }

  Future<void> _pickApproveAttach() async {
    try {
      final dataUrl = await pickCompressedImageDataUrl();
      if (dataUrl == null) return;
      setState(() => _approveAttach = dataUrl);
    } on FormatException catch (e) {
      if (!mounted) return;
      AppSnack.error(context, e.message, title: 'Attachment');
    }
  }

  Future<void> _submit() async {
    final user = context.read<AuthProvider>().user;
    final item = _item;
    if (user == null || item == null) return;

    if (_actionAttach.trim().isEmpty) {
      AppSnack.error(context, 'Attachment is required', title: 'Required');
      return;
    }
    if (_actionSignature.trim().isEmpty || _actionSignature == 'abcd') {
      AppSnack.error(context, 'Initials are required', title: 'Required');
      return;
    }

    setState(() => _submitting = true);
    try {
      final payload = Map<String, dynamic>.from(item);
      final now = DateTime.now().toIso8601String();
      final existingCreatedBy = payload['createdBy']?.toString().trim() ?? '';
      final existingApprovedDate =
          payload['approvedDate']?.toString().trim() ?? '';
      final assignUserId = ProjectUsers.asInt(payload['assignUserId']);

      payload
        ..['assignImages'] = _actionAttach
        ..['assignSignature'] = _actionSignature
        ..['assignDescription'] = _commentController.text.trim()
        ..['assignSignDate'] = now
        ..['safetyImprovmentMaps'] = _hazards
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        // MobileWeb show submit — keep required audit fields for Update.
        ..['createdBy'] = existingCreatedBy.isNotEmpty
            ? existingCreatedBy
            : (assignUserId > 0 ? assignUserId.toString() : user.id.toString())
        ..['updatedBy'] = user.id.toString()
        ..['approvedDate'] =
            existingApprovedDate.isNotEmpty ? existingApprovedDate : now
        ..['status'] = 'Pending';

      // Drop UI-only / null noise that can fail model binding.
      payload.removeWhere(
        (key, value) => value == null || key.startsWith('_'),
      );

      final result = await _api.updateModule(
        apiBase: ModuleKind.safetyImprovement.apiBase,
        payload: payload,
      );
      if (!mounted) return;
      if (result.isSuccess) {
        AppSnack.success(
          context,
          'Safety Improvement Slip submitted successfully',
        );
        SubmissionHistoryRefresh.go(
          context,
          ModuleKind.safetyImprovement.postSaveRoute,
        );
      } else {
        AppSnack.error(
          context,
          result.message ?? 'Unable to submit',
          title: 'Submit failed',
        );
      }
    } catch (_) {
      if (!mounted) return;
      AppSnack.error(
        context,
        'Network error. Please try again.',
        title: 'Connection',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _changeStatus({required bool approve}) async {
    final user = context.read<AuthProvider>().user;
    final item = _item;
    if (user == null || item == null) return;

    if (_approveAttach.trim().isEmpty) {
      AppSnack.error(context, 'Attachment is required', title: 'Required');
      return;
    }
    if (_approveSignature.trim().isEmpty || _approveSignature == 'abcd') {
      AppSnack.error(context, 'Initials are required', title: 'Required');
      return;
    }

    setState(() => _submitting = true);
    final payload = <String, dynamic>{
      'id': ProjectUsers.asInt(item['id']),
      'approveComment': _approveCommentController.text.trim(),
      'approvedBy': user.id,
      'approvedName': user.fullName.trim().isNotEmpty
          ? user.fullName
          : user.userName,
      'approvedSignature': _approveSignature,
      // MobileWeb model typo: `approverdImage`
      'approverdImage': _approveAttach,
      'status': approve ? 'Approved' : 'Rejected',
    };

    try {
      final result = await _api.changeSafetyImprovementStatus(payload: payload);
      if (!mounted) return;
      if (result.isSuccess) {
        AppSnack.success(
          context,
          approve
              ? 'Safety Improvement slip Approved Successfully'
              : 'Safety Improvement slip Rejected Successfully',
        );
        SubmissionHistoryRefresh.go(
          context,
          ModuleKind.safetyImprovement.postSaveRoute,
        );
      } else {
        AppSnack.error(
          context,
          result.message ?? 'Unable to update status',
          title: 'Submit failed',
        );
      }
    } catch (_) {
      if (!mounted) return;
      AppSnack.error(
        context,
        'Network error. Please try again.',
        title: 'Connection',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _label(String text, {bool required = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 4),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: text,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandBlack,
                ),
              ),
              if (required)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.red,
                  ),
                ),
            ],
          ),
        ),
      );

  Widget _roBox(String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        value,
        style: const TextStyle(
          color: AppColors.brandBlack,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _roField(String label, String value, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label(label, required: required),
          _roBox(value),
        ],
      ),
    );
  }

  Widget _detailsCard(Map<String, dynamic> item) {
    final date = _dateLabel(item['date']);
    final time = _timeLabel(item['time']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Safety Improvement Slip',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: AppColors.brandBlack,
          ),
        ),
        const SizedBox(height: 16),
        _roField('Project Name', _text(item['projectName']), required: true),
        _roField('Segment', _text(item['segment']), required: true),
        _label('Date & Time', required: true),
        Row(
          children: [
            Expanded(child: _roBox(date)),
            const SizedBox(width: 8),
            Expanded(child: _roBox(time)),
          ],
        ),
        const SizedBox(height: 12),
        _roField(
          'Issued To',
          _text(item['assignDesignation']),
          required: true,
        ),
        _roField(
          'Chosen User',
          _text(item['assignUserName']),
          required: true,
        ),
        _roField('Location', _text(item['location']), required: true),
        if (AttachmentPreview.hasData(item['assuedImages']?.toString())) ...[
          const SizedBox(height: 8),
          AttachmentPreview(
            label: 'Attachment',
            data: item['assuedImages']?.toString(),
            height: 160,
          ),
        ],
        const SizedBox(height: 12),
        _label('Initial Of'),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.brandBlue.withValues(alpha: 0.12),
            ),
          ),
          child: Column(
            children: [
              Text(
                _text(item['assuedUserName']),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandBlack,
                ),
              ),
              if (AttachmentPreview.hasData(
                item['assuedSignature']?.toString(),
              )) ...[
                const SizedBox(height: 8),
                AttachmentPreview(
                  label: '',
                  data: item['assuedSignature']?.toString(),
                  height: 120,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _hazardsCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(
          'Hazard (Unsafe Act/Unsafe Condition) to be Connected & prohibited',
        ),
        if (_hazards.isEmpty)
          const Text(
            'No selected hazards.',
            style: TextStyle(color: AppColors.brandBlue),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.brandBlue.withValues(alpha: 0.12),
              ),
            ),
            child: Column(
              children: [
                for (var i = 0; i < _hazards.length; i++)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.trailing,
                    value: ProjectUsers.asBool(_hazards[i]['userIsCheck']),
                    activeColor: AppColors.brandBlue,
                    title: Text(
                      _hazards[i]['conditionName']?.toString() ?? '',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: ProjectUsers.asBool(_hazards[i]['userIsCheck'])
                            ? const Color(0xFF1B7A3D)
                            : const Color(0xFFB42318),
                      ),
                    ),
                    onChanged: _canTakeAction
                        ? (v) {
                            setState(() {
                              _hazards[i] = {
                                ..._hazards[i],
                                'userIsCheck': v == true,
                              };
                            });
                          }
                        : null,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _actionCard(Map<String, dynamic> item) {
    final designation = _text(item['assignDesignation']);
    final actionBy = _text(item['assignUserName']);
    final editable = _canTakeAction;
    final hasAttach = AttachmentPreview.hasData(_actionAttach);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(
          designation == '-'
              ? 'Action taken by'
              : 'Action taken by $designation',
        ),
        _roBox(actionBy),
        const SizedBox(height: 12),
        _label('Attachment', required: editable),
        if (hasAttach)
          AttachmentPreview(label: '', data: _actionAttach, height: 140),
        if (editable) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickActionAttach,
            icon: Icon(hasAttach ? Icons.check_circle : Icons.attach_file),
            label: Text(hasAttach ? 'Change attachment' : 'Add attachment'),
          ),
        ],
        const SizedBox(height: 12),
        _label('Comment'),
        TextField(
          controller: _commentController,
          enabled: editable,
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
        if (editable) ...[
          const SizedBox(height: 12),
          _label('Initials', required: true),
          SignaturePadField(
            initialData:
                _actionSignature.isEmpty || _actionSignature == 'abcd'
                    ? null
                    : _actionSignature,
            onSignatureChanged: (v) => setState(() => _actionSignature = v),
          ),
        ] else if (AttachmentPreview.hasData(_actionSignature)) ...[
          const SizedBox(height: 12),
          AttachmentPreview(
            label: 'Initials',
            data: _actionSignature,
            height: 120,
          ),
        ],
      ],
    );
  }

  Widget _approvalCard(Map<String, dynamic> item) {
    final user = context.read<AuthProvider>().user;
    final editable = _canApprove;
    final hasAttach = AttachmentPreview.hasData(_approveAttach);
    final approverName = () {
      final existing = _text(item['approvedUserName']);
      if (existing != '-') return existing;
      if (editable && user != null) {
        final name = user.fullName.trim().isNotEmpty
            ? user.fullName
            : user.userName;
        return name.isEmpty ? '-' : name;
      }
      return '-';
    }();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 32),
        _label('Action taken by user'),
        _roBox(approverName),
        const SizedBox(height: 12),
        _label('Attachment', required: editable),
        if (hasAttach)
          AttachmentPreview(label: '', data: _approveAttach, height: 140),
        if (editable) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickApproveAttach,
            icon: Icon(hasAttach ? Icons.check_circle : Icons.attach_file),
            label: Text(hasAttach ? 'Change attachment' : 'Add attachment'),
          ),
        ],
        const SizedBox(height: 12),
        _label('Comment'),
        TextField(
          controller: _approveCommentController,
          enabled: editable,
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
        if (editable) ...[
          const SizedBox(height: 12),
          _label('Initials', required: true),
          SignaturePadField(
            initialData: _approveSignature.isEmpty ||
                    _approveSignature == 'abcd'
                ? null
                : _approveSignature,
            onSignatureChanged: (v) =>
                setState(() => _approveSignature = v),
          ),
        ] else if (AttachmentPreview.hasData(_approveSignature)) ...[
          const SizedBox(height: 12),
          AttachmentPreview(
            label: 'Initials',
            data: _approveSignature,
            height: 120,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final canAct = !_loading && item != null && _canTakeAction;
    final canApprove = !_loading && item != null && _canApprove;

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          PageSubHeader(
            title: canAct
                ? 'Take Action — Safety Improvement'
                : canApprove
                    ? 'Approve Safety Improvement Slip'
                    : 'View Safety Improvement Slip',
            onBack: () =>
                context.go(ModuleKind.safetyImprovement.postSaveRoute),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : item == null
                    ? const Center(child: Text('Record not found'))
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.brandBlue
                                    .withValues(alpha: 0.08),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _detailsCard(item),
                                const SizedBox(height: 20),
                                _hazardsCard(),
                                const SizedBox(height: 20),
                                _actionCard(item),
                                if (_showApprovalSection) ...[
                                  const SizedBox(height: 8),
                                  _approvalCard(item),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
          ),
          if (canAct)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _submitting
                            ? null
                            : () => context.go(
                                  ModuleKind.safetyImprovement.postSaveRoute,
                                ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brandBlack,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _submitting ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brandYellow,
                          foregroundColor: AppColors.brandBlack,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('submit'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (canApprove)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _submitting
                            ? null
                            : () => _changeStatus(approve: false),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brandBlack,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Reject'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _submitting
                            ? null
                            : () => _changeStatus(approve: true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brandYellow,
                          foregroundColor: AppColors.brandBlack,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Approve'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
