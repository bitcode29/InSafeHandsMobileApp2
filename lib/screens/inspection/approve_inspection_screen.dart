import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/image_upload.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/submission_history_refresh.dart';
import 'package:insafehands/widgets/app_snack.dart';
import 'package:insafehands/widgets/attachment_preview.dart';
import 'package:insafehands/widgets/module_rich_detail_body.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';
import 'package:provider/provider.dart';

/// Inspection action / approve / reject — mirrors MobileWeb show-action-inspection.
class ApproveInspectionScreen extends StatefulWidget {
  const ApproveInspectionScreen({
    super.key,
    required this.recordId,
    this.initialItem,
  });

  final int recordId;
  final Map<String, dynamic>? initialItem;

  @override
  State<ApproveInspectionScreen> createState() =>
      _ApproveInspectionScreenState();
}

class _ApproveInspectionScreenState extends State<ApproveInspectionScreen> {
  final _api = ApiService();
  final _actionComment = TextEditingController();
  final _approveComment = TextEditingController();

  Map<String, dynamic>? _item;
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
    _actionComment.dispose();
    _approveComment.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final fetched = await _api.getModuleById(
        ModuleKind.inspection.getByIdPath(widget.recordId),
      );
      final record = fetched.isSuccess && fetched.data != null
          ? fetched.data!
          : widget.initialItem;
      if (!mounted) return;
      if (record == null) {
        setState(() => _loading = false);
        AppSnack.error(context, 'Unable to load inspection', title: 'Load failed');
        return;
      }
      _applyRecord(record);
    } catch (_) {
      if (!mounted) return;
      if (widget.initialItem != null) {
        _applyRecord(widget.initialItem!);
        return;
      }
      setState(() => _loading = false);
      AppSnack.error(context, 'Unable to load inspection', title: 'Load failed');
    }
  }

  void _applyRecord(Map<String, dynamic> record) {
    _actionComment.text = record['actionDesciption']?.toString() ?? '';
    _approveComment.text = record['approveComment']?.toString() ?? '';
    _actionAttach = AttachmentMedia.resolveValue(record['actionAttach']) ?? '';
    _actionSignature =
        AttachmentMedia.resolveValue(record['actionSignature']) ?? '';
    _approveAttach =
        AttachmentMedia.resolveValue(record['approverdImage']) ??
            AttachmentMedia.resolveValue(record['approvedImage']) ??
            '';
    _approveSignature =
        AttachmentMedia.resolveValue(record['approvedSignature']) ?? '';
    setState(() {
      _item = record;
      _loading = false;
    });
  }

  String _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? '-' : text;
  }

  bool get _canSubmitAction {
    final item = _item;
    final user = context.read<AuthProvider>().user;
    if (item == null || user == null) return false;
    final status = _text(item['status']);
    final actionBy = ProjectUsers.asInt(item['actionBy']);
    final seId = ProjectUsers.asInt(item['seId']);
    final siId = ProjectUsers.asInt(item['siId']);
    // MobileWeb assignee action is for Pending; New also needs the same form
    // when the list shows "Raised by..." for SE/SI.
    return (status == 'Pending' || status == 'New') &&
        actionBy <= 0 &&
        (seId == user.id || siId == user.id);
  }

  bool get _showActionPanel {
    final item = _item;
    if (item == null) return false;
    final status = _text(item['status']);
    return _canSubmitAction ||
        ProjectUsers.asInt(item['actionBy']) > 0 ||
        status == 'New' ||
        status == 'Pending';
  }

  bool get _canApproveReject {
    final item = _item;
    final user = context.read<AuthProvider>().user;
    if (item == null || user == null) return false;
    final status = _text(item['status']);
    final approvedBy = ProjectUsers.asInt(item['approvedBy']);
    final issuedBy = ProjectUsers.asInt(item['issuedBy']);
    return status == 'Pending' && approvedBy <= 0 && issuedBy == user.id;
  }

  Future<void> _pickAttach(bool forApprove) async {
    try {
      final dataUrl = await pickCompressedImageDataUrl();
      if (dataUrl == null) return;
      setState(() {
        if (forApprove) {
          _approveAttach = dataUrl;
        } else {
          _actionAttach = dataUrl;
        }
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      AppSnack.error(context, e.message, title: 'Attachment');
    }
  }

  Future<void> _submit({required int flag}) async {
    final user = context.read<AuthProvider>().user;
    final item = _item;
    if (user == null || item == null) return;

    final isAction = flag == 0;
    final comment =
        isAction ? _actionComment.text.trim() : _approveComment.text.trim();
    final attach = isAction ? _actionAttach : _approveAttach;
    final signature = isAction ? _actionSignature : _approveSignature;

    if (attach.trim().isEmpty) {
      AppSnack.error(context, 'Attachment is required', title: 'Required');
      return;
    }
    if (signature.trim().isEmpty || signature == 'abcd') {
      AppSnack.error(context, 'Initials are required', title: 'Required');
      return;
    }

    setState(() => _submitting = true);
    final payload = <String, dynamic>{
      'id': ProjectUsers.asInt(item['id']),
      'approveComment': comment,
      'approvedBy': user.id,
      'approvedName': user.fullName.trim().isNotEmpty
          ? user.fullName
          : user.userName,
      'approvedSignature': signature,
      'actionAttach': isAction ? attach : '',
      'approvedImage': isAction ? '' : attach,
      'status': isAction
          ? 'Pending'
          : (flag == 1 ? 'Approved' : 'Rejected'),
    };

    try {
      final result = await _api.changeInspectionStatus(payload: payload);
      if (!mounted) return;
      if (result.isSuccess) {
        final msg = isAction
            ? 'Inspection Submitted Successfully'
            : (flag == 1
                ? 'Inspection Approved Successfully'
                : 'Inspection Rejected Successfully');
        AppSnack.success(context, msg);
        SubmissionHistoryRefresh.go(
          context,
          ModuleKind.inspection.postSaveRoute,
        );
      } else {
        AppSnack.error(
          context,
          result.message ?? 'Unable to update inspection',
          title: 'Save failed',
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

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final user = context.watch<AuthProvider>().user;
    final actionByName = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName
        : (user?.userName ?? '-');

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          PageSubHeader(
            title: 'Inspection Action',
            onBack: () => context.go(ModuleKind.inspection.postSaveRoute),
          ),
          Expanded(
            child: _loading || item == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      ModuleRichDetailBody(
                        kind: ModuleKind.inspection,
                        item: item,
                        recordId: widget.recordId,
                      ),
                      const SizedBox(height: 12),
                      if (_showActionPanel) ...[
                        _actionPanel(
                          title: 'Action taken by user',
                          editable: _canSubmitAction,
                          actorName: _canSubmitAction
                              ? actionByName
                              : (ProjectUsers.asInt(item['actionBy']) > 0
                                  ? _text(item['actionName'])
                                  : actionByName),
                          commentController: _actionComment,
                          attach: _actionAttach,
                          signature: _actionSignature,
                          onPickAttach: () => _pickAttach(false),
                          onSignature: (v) =>
                              setState(() => _actionSignature = v),
                          primaryLabel: 'submit',
                          onPrimary: () => _submit(flag: 0),
                          showReject: false,
                          useWebActionButtons: true,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_canApproveReject ||
                          _text(item['status']) == 'Approved' ||
                          _text(item['status']) == 'Rejected') ...[
                        _actionPanel(
                          title: 'Issuer approval',
                          editable: _canApproveReject,
                          actorName: _canApproveReject
                              ? actionByName
                              : _text(item['approvedName']),
                          commentController: _approveComment,
                          attach: _approveAttach,
                          signature: _approveSignature,
                          onPickAttach: () => _pickAttach(true),
                          onSignature: (v) =>
                              setState(() => _approveSignature = v),
                          primaryLabel: 'Approve',
                          onPrimary: () => _submit(flag: 1),
                          showReject: true,
                          onReject: () => _submit(flag: 2),
                          tone: _text(item['status']) == 'Rejected'
                              ? _PanelTone.danger
                              : _text(item['status']) == 'Approved'
                                  ? _PanelTone.success
                                  : _PanelTone.neutral,
                        ),
                      ],
                      if (!_canSubmitAction &&
                          !_canApproveReject &&
                          (_text(item['status']) == 'Pending' ||
                              _text(item['status']) == 'New')) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3CD),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFFE69C)),
                          ),
                          child: Text(
                            _text(item['status']) == 'New'
                                ? 'Inspection raised. Assigned user can submit action below when applicable.'
                                : 'Waiting for assignee action or issuer approval.',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _actionPanel({
    required String title,
    required bool editable,
    required String actorName,
    required TextEditingController commentController,
    required String attach,
    required String signature,
    required VoidCallback onPickAttach,
    required ValueChanged<String> onSignature,
    required String primaryLabel,
    required VoidCallback onPrimary,
    required bool showReject,
    VoidCallback? onReject,
    _PanelTone tone = _PanelTone.neutral,
    bool useWebActionButtons = false,
  }) {
    final bg = switch (tone) {
      _PanelTone.success => const Color(0xFFD1E7DD),
      _PanelTone.danger => const Color(0xFFF8D7DA),
      _PanelTone.neutral => Colors.white,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: AppColors.brandBlack,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Action taken by user',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.brandBlue,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Text(
              actorName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'Attachment',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandBlue,
                ),
              ),
              const Text(
                ' *',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.danger,
                ),
              ),
              const SizedBox(width: 10),
              if (editable)
                Material(
                  color: AppColors.brandBlue,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: _submitting ? null : onPickAttach,
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.attach_file,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              if (attach.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  'File uploaded',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          if (AttachmentMedia.hasData(attach)) ...[
            const SizedBox(height: 8),
            AttachmentPreview(label: '', data: attach, height: 120),
          ],
          const SizedBox(height: 12),
          const Text(
            'Comment',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.brandBlue,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: commentController,
            enabled: editable && !_submitting,
            maxLines: 3,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Initials',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.brandBlue,
            ),
          ),
          const SizedBox(height: 6),
          if (editable)
            SignaturePadField(
              initialData: signature.isEmpty ? null : signature,
              onSignatureChanged: onSignature,
            )
          else
            AttachmentPreview(
              label: '',
              data: signature,
              height: 110,
              emptyText: 'No initials',
            ),
          if (editable) ...[
            const SizedBox(height: 14),
            if (useWebActionButtons)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submitting
                          ? null
                          : () =>
                              context.go(ModuleKind.inspection.postSaveRoute),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandBlack,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: const Text(
                        'cancel',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submitting ? null : onPrimary,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandYellow,
                        foregroundColor: AppColors.brandBlack,
                        minimumSize: const Size(0, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: Text(
                        _submitting ? 'Please wait…' : primaryLabel,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submitting ? null : onPrimary,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandYellow,
                        foregroundColor: AppColors.brandBlack,
                        minimumSize: const Size(0, 48),
                      ),
                      child: Text(
                        _submitting ? 'Please wait…' : primaryLabel,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  if (showReject) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submitting ? null : onReject,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 48),
                        ),
                        child: const Text(
                          'Reject',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _submitting
                      ? null
                      : () => context.go(ModuleKind.inspection.postSaveRoute),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

enum _PanelTone { neutral, success, danger }
