import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/work_permit_history.dart';
import 'package:insafehands/widgets/attachment_preview.dart';

/// Edit-wizard Approval Status block — mirrors MobileWeb edit-work-permit step 3.
class WorkPermitApprovalStatusCard extends StatelessWidget {
  const WorkPermitApprovalStatusCard({super.key, required this.permit});

  final Map<String, dynamic> permit;

  static bool shouldShow(Map<String, dynamic>? permit) {
    if (permit == null) return false;
    final status = ProjectUsers.asInt(permit['status']);
    final siStatus = ProjectUsers.asInt(permit['siStatus']);
    final ehsStatus = ProjectUsers.asInt(permit['ehsInchargeStatus']);
    final showSi = status > 1 && siStatus != 0;
    final showEhs = status > 2 && ehsStatus != 0;
    return showSi || showEhs;
  }

  @override
  Widget build(BuildContext context) {
    final status = ProjectUsers.asInt(permit['status']);
    final siStatus = ProjectUsers.asInt(permit['siStatus']);
    final ehsStatus = ProjectUsers.asInt(permit['ehsInchargeStatus']);
    final showSi = status > 1 && siStatus != 0;
    final showEhs = status > 2 && ehsStatus != 0;
    if (!showSi && !showEhs) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Text(
              'Approval Status',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: AppColors.brandBlack,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(
              children: [
                if (showSi) ...[
                  _StatusBar(
                    title: 'Initials of Area Incharge',
                    tone: _tone(siStatus),
                    addedBy: _name(permit['siName']),
                    comment: _name(permit['siComment']),
                    attachment: AttachmentMedia.resolveValue(permit['siImage']),
                    initials:
                        AttachmentMedia.resolveValue(permit['siSignature']),
                    initiallyExpanded: siStatus == 3,
                  ),
                ],
                if (showSi && showEhs) const SizedBox(height: 8),
                if (showEhs)
                  _StatusBar(
                    title: 'Initials of EHS Incharge',
                    tone: _tone(ehsStatus),
                    addedBy: _name(permit['ehsInchargeName']),
                    comment: _name(permit['ehsInchargeComment']),
                    attachment: AttachmentMedia.resolveValue(
                      permit['ehsInchargeImage'],
                    ),
                    initials: AttachmentMedia.resolveValue(
                      permit['ehsInchargeSignature'],
                    ),
                    initiallyExpanded: ehsStatus == 3,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _name(dynamic value) {
    final text = WorkPermitHistory.displayName(value);
    return text == '-' ? '' : text;
  }

  static _Tone _tone(int code) {
    if (code == 2) return _Tone.success;
    if (code == 3) return _Tone.danger;
    return _Tone.secondary;
  }
}

enum _Tone { secondary, success, danger }

class _StatusBar extends StatefulWidget {
  const _StatusBar({
    required this.title,
    required this.tone,
    this.addedBy = '',
    this.comment = '',
    this.attachment,
    this.initials,
    this.initiallyExpanded = false,
  });

  final String title;
  final _Tone tone;
  final String addedBy;
  final String comment;
  final String? attachment;
  final String? initials;
  final bool initiallyExpanded;

  @override
  State<_StatusBar> createState() => _StatusBarState();
}

class _StatusBarState extends State<_StatusBar> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  Color get _bg {
    switch (widget.tone) {
      case _Tone.success:
        return const Color(0xFFD1E7DD);
      case _Tone.danger:
        return const Color(0xFFF8D7DA);
      case _Tone.secondary:
        return const Color(0xFFE2E3E5);
    }
  }

  Color get _fg {
    switch (widget.tone) {
      case _Tone.success:
        return const Color(0xFF0F5132);
      case _Tone.danger:
        return const Color(0xFF842029);
      case _Tone.secondary:
        return const Color(0xFF41464B);
    }
  }

  bool get _hasMedia =>
      AttachmentMedia.hasData(widget.attachment) ||
      AttachmentMedia.hasData(widget.initials);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Column(
        children: [
          Material(
            color: _bg,
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: TextStyle(
                          color: _fg,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Icon(
                      _expanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: _fg,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_expanded)
            Container(
              width: double.infinity,
              color: _bg.withValues(alpha: 0.45),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.addedBy.isNotEmpty) ...[
                      const Text(
                        'Added by',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.inputFill,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.addedBy,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (AttachmentMedia.hasData(widget.initials)) ...[
                      AttachmentPreview(
                        label: 'Initials',
                        data: widget.initials,
                        height: 110,
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (widget.comment.isNotEmpty) ...[
                      const Text(
                        'Comment',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(widget.comment),
                      const SizedBox(height: 10),
                    ],
                    if (AttachmentMedia.hasData(widget.attachment))
                      AttachmentPreview(
                        label: 'Attachment',
                        data: widget.attachment,
                        height: 140,
                      )
                    else if (!_hasMedia && widget.comment.isEmpty)
                      Text(
                        widget.tone == _Tone.danger
                            ? 'Rejected'
                            : widget.tone == _Tone.success
                                ? 'Approved'
                                : 'Pending',
                        style: TextStyle(
                          color: _fg,
                          fontWeight: FontWeight.w700,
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
