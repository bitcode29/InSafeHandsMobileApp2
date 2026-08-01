import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/work_permit_history.dart';
import 'package:insafehands/widgets/attachment_preview.dart';

/// Collapsible initials / attachment panels — mirrors MobileWeb show-work-permit accordion.
class WorkPermitAttachmentPanels extends StatelessWidget {
  const WorkPermitAttachmentPanels({super.key, required this.permit});

  final Map<String, dynamic> permit;

  static bool _has(dynamic value) =>
      AttachmentMedia.hasData(AttachmentMedia.resolveValue(value));

  static String _name(dynamic value) {
    final text = WorkPermitHistory.displayName(value);
    return text == '-' ? '' : text;
  }

  static _Tone _toneForStatus(dynamic status) {
    final code = ProjectUsers.asInt(status);
    if (code == 2) return _Tone.success;
    if (code == 3) return _Tone.danger;
    return _Tone.secondary;
  }

  @override
  Widget build(BuildContext context) {
    final status = ProjectUsers.asInt(permit['status']);
    final siStatus = ProjectUsers.asInt(permit['siStatus']);
    final ehsStatus = ProjectUsers.asInt(permit['ehsInchargeStatus']);
    final closerSeStatus = ProjectUsers.asInt(permit['closerSEStatus']);
    final closerEhsStatus = ProjectUsers.asInt(permit['closerEHSInchargeStatus']);

    // Visibility mirrors MobileWeb `isShow*Approval` flags.
    final showSe = status >= 0;
    final showSi = status >= 1 && siStatus > 0;
    final showEhs = status >= 1 && ehsStatus > 0;
    final showCloserSe = status > 5 && closerSeStatus > 0;
    final showCloserEhs = status > 6 && closerEhsStatus > 0;

    final panels = <_PanelData>[
      if (showSe)
        _PanelData(
          title: 'Initials of Site Engineer',
          addedBy: _name(permit['seName']),
          comment: _name(permit['seComment']),
          attachment: AttachmentMedia.resolveValue(permit['seImage']),
          initials: AttachmentMedia.resolveValue(permit['seSignature']),
          tone: _Tone.secondary,
          initiallyExpanded: !showCloserSe && !showCloserEhs && !showSi,
        ),
      if (showSi)
        _PanelData(
          title: 'Initials of Area Incharge',
          addedBy: _name(permit['siName']),
          comment: _name(permit['siComment']),
          attachment: AttachmentMedia.resolveValue(permit['siImage']),
          initials: AttachmentMedia.resolveValue(permit['siSignature']),
          tone: _toneForStatus(siStatus),
        ),
      if (showEhs)
        _PanelData(
          title: 'Initials of EHS Incharge',
          addedBy: _name(permit['ehsInchargeName']),
          comment: _name(permit['ehsInchargeComment']),
          attachment: AttachmentMedia.resolveValue(permit['ehsInchargeImage']),
          initials: AttachmentMedia.resolveValue(permit['ehsInchargeSignature']),
          tone: _toneForStatus(ehsStatus),
        ),
      if (_has(permit['subContractorAttach']))
        _PanelData(
          title: 'Subcontractor attachment',
          addedBy: _name(permit['subContractorName']),
          attachment:
              AttachmentMedia.resolveValue(permit['subContractorAttach']),
          tone: _Tone.secondary,
        ),
      if (showCloserSe)
        _PanelData(
          title: 'Initials of Closer SE',
          addedBy: _firstName(permit, const [
            'closerSEName',
            'closerSEByName',
            'closerName',
          ]),
          comment: _firstName(permit, const [
            'closerSEComment',
            'closerComment',
          ]),
          attachment: AttachmentMedia.firstFrom(permit, const [
            'closerSEImage',
            'closerImage',
          ]),
          initials: AttachmentMedia.firstFrom(permit, const [
            'closerSESignature',
            'closerSignature',
          ]),
          tone: closerSeStatus == 1 ? _Tone.secondary : _Tone.light,
          initiallyExpanded: true,
        ),
      if (showCloserEhs)
        _PanelData(
          title: 'Initials of Closer EHS Incharge',
          addedBy: _firstName(permit, const [
            'closerEHSInchargeName',
            'closerEhsName',
          ]),
          comment: _firstName(permit, const [
            'closerEHSInchargeComment',
            'closerEhsComment',
          ]),
          attachment: AttachmentMedia.firstFrom(permit, const [
            'closerEHSInchargeImage',
            'closerEhsImage',
          ]),
          initials: AttachmentMedia.firstFrom(permit, const [
            'closerEHSInchargeSignature',
            'closerEhsSignature',
          ]),
          tone: _toneForStatus(closerEhsStatus),
          initiallyExpanded: true,
        ),
    ];

    if (panels.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < panels.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _AlertAccordionPanel(data: panels[i]),
        ],
      ],
    );
  }

  static String _firstName(Map<String, dynamic> permit, List<String> keys) {
    for (final key in keys) {
      final name = _name(permit[key]);
      if (name.isNotEmpty) return name;
    }
    return '';
  }
}

enum _Tone { secondary, success, danger, light }

class _PanelData {
  const _PanelData({
    required this.title,
    required this.tone,
    this.addedBy = '',
    this.comment = '',
    this.attachment,
    this.initials,
    this.initiallyExpanded = false,
  });

  final String title;
  final String addedBy;
  final String comment;
  final String? attachment;
  final String? initials;
  final bool initiallyExpanded;
  final _Tone tone;
}

class _AlertAccordionPanel extends StatefulWidget {
  const _AlertAccordionPanel({required this.data});

  final _PanelData data;

  @override
  State<_AlertAccordionPanel> createState() => _AlertAccordionPanelState();
}

class _AlertAccordionPanelState extends State<_AlertAccordionPanel> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.data.initiallyExpanded;
  }

  Color get _bg {
    switch (widget.data.tone) {
      case _Tone.success:
        return const Color(0xFFD1E7DD);
      case _Tone.danger:
        return const Color(0xFFF8D7DA);
      case _Tone.light:
        return const Color(0xFFF8F9FA);
      case _Tone.secondary:
        return const Color(0xFFE2E3E5);
    }
  }

  Color get _fg {
    switch (widget.data.tone) {
      case _Tone.success:
        return const Color(0xFF0F5132);
      case _Tone.danger:
        return const Color(0xFF842029);
      case _Tone.light:
        return const Color(0xFF41464B);
      case _Tone.secondary:
        return const Color(0xFF41464B);
    }
  }

  Color get _bodyBg => _bg.withValues(alpha: 0.55);

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          Material(
            color: _bg,
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        data.title,
                        style: TextStyle(
                          color: _fg,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: _fg,
                        size: 26,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Container(
              width: double.infinity,
              color: _bodyBg,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _fg.withValues(alpha: 0.12)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (data.addedBy.isNotEmpty) ...[
                      _field(
                        label: 'Added by',
                        child: _readOnly(data.addedBy),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (WorkPermitAttachmentPanels._has(data.initials)) ...[
                      AttachmentPreview(
                        label: 'Initials',
                        data: data.initials,
                        height: 120,
                        emptyText: 'No initials',
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (data.comment.isNotEmpty) ...[
                      _field(
                        label: 'Comment',
                        child: _readOnly(data.comment, maxLines: 3),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (WorkPermitAttachmentPanels._has(data.attachment))
                      AttachmentPreview(
                        label: 'Attachment',
                        data: data.attachment,
                        height: 160,
                      )
                    else if (!WorkPermitAttachmentPanels._has(data.initials) &&
                        data.comment.isEmpty)
                      Text(
                        data.addedBy.isNotEmpty
                            ? 'No attachment yet'
                            : 'No details available',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                  ],
                ),
              ),
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 180),
            sizeCurve: Curves.easeInOut,
          ),
        ],
      ),
    );
  }

  Widget _field({required String label, required Widget child}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.brandBlack,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      );

  Widget _readOnly(String value, {int maxLines = 1}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          value,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.brandBlack,
          ),
        ),
      );
}
