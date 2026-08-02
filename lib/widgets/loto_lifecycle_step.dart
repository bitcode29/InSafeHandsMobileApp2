import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/loto_form_state.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';

/// Lifecycle sections 5–8 (MobileWeb edit lifecycle pane).
class LotoLifecycleStep extends StatefulWidget {
  const LotoLifecycleStep({
    super.key,
    required this.form,
    required this.readOnly,
    required this.onChanged,
    required this.isolationGroupBuilder,
  });

  final LotoFormState form;
  final bool readOnly;
  final VoidCallback onChanged;
  final Widget Function(int index, LotoIsolationGroup group)
      isolationGroupBuilder;

  @override
  State<LotoLifecycleStep> createState() => _LotoLifecycleStepState();
}

class _LotoLifecycleStepState extends State<LotoLifecycleStep> {
  final _scrollController = ScrollController();
  final _sec5Key = GlobalKey();
  final _sec6Key = GlobalKey();
  final _sec7Key = GlobalKey();
  final _sec8Key = GlobalKey();

  LotoFormState get form => widget.form;
  bool get readOnly => widget.readOnly;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  InputDecoration _decoration({String? hint}) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

  Widget _label(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.brandBlue,
          ),
          children: [
            TextSpan(text: text),
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.danger),
              ),
          ],
        ),
      ),
    );
  }

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  Future<void> _pickDateOnly({
    required DateTime? current,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final now = DateTime.now();
    final base = current ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 1)),
    );
    if (date == null) return;
    onPicked(
      DateTime(date.year, date.month, date.day, base.hour, base.minute),
    );
  }

  Future<void> _pickTimeOnly({
    required DateTime? current,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final base = current ?? DateTime.now();
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (time == null) return;
    onPicked(
      DateTime(base.year, base.month, base.day, time.hour, time.minute),
    );
  }

  Widget _sectionToggle({
    required String label,
    required bool value,
    required ValueChanged<bool>? onChanged,
    bool requiredMark = false,
    VoidCallback? onRowTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.08)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onRowTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandBlack,
                      ),
                      children: [
                        TextSpan(text: label),
                        if (requiredMark)
                          const TextSpan(
                            text: ' *',
                            style: TextStyle(color: AppColors.danger),
                          ),
                      ],
                    ),
                  ),
                ),
                Switch.adaptive(
                  value: value,
                  activeThumbColor: AppColors.brandYellow,
                  activeTrackColor:
                      AppColors.brandYellow.withValues(alpha: 0.55),
                  onChanged: onChanged,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _timeField({
    required String value,
    required VoidCallback? onTap,
  }) {
    final editable = onTap != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            filled: true,
            fillColor: editable ? Colors.white : AppColors.inputFill,
            contentPadding: const EdgeInsets.fromLTRB(12, 14, 8, 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: editable ? Colors.grey.shade400 : Colors.transparent,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: editable ? Colors.grey.shade400 : Colors.transparent,
              ),
            ),
            suffixIcon: editable
                ? Icon(Icons.access_time, size: 20, color: Colors.grey.shade700)
                : null,
          ),
          child: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: editable ? AppColors.brandBlue : AppColors.brandBlack,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateField({
    required String value,
    required VoidCallback? onTap,
  }) {
    final editable = onTap != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            filled: true,
            fillColor: editable ? Colors.white : AppColors.inputFill,
            contentPadding: const EdgeInsets.fromLTRB(12, 14, 8, 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: editable ? Colors.grey.shade400 : Colors.transparent,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: editable ? Colors.grey.shade400 : Colors.transparent,
              ),
            ),
            suffixIcon: editable
                ? Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: Colors.grey.shade700,
                  )
                : null,
          ),
          child: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: editable ? AppColors.brandBlue : AppColors.brandBlack,
            ),
          ),
        ),
      ),
    );
  }

  Widget _signerCard({
    required String title,
    required String name,
    required String position,
    required String signature,
    required ValueChanged<String?>? onSign,
    DateTime? dateTime,
    bool nameEditable = false,
    String? nameHint,
    String? positionHint,
    ValueChanged<String>? onName,
    ValueChanged<String>? onPosition,
    bool dateTimeEditable = false,
    VoidCallback? onPickDate,
    VoidCallback? onPickTime,
  }) {
    final when = dateTime ?? DateTime.now();
    final dateStr =
        '${when.year.toString().padLeft(4, '0')}-${when.month.toString().padLeft(2, '0')}-${when.day.toString().padLeft(2, '0')}';
    final timeStr =
        '${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}';
    final canEditDt = dateTimeEditable && !readOnly;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          _label('Name'),
          if (nameEditable && !readOnly)
            TextFormField(
              initialValue: name,
              enabled: true,
              decoration: _decoration(hint: nameHint ?? 'Name'),
              onChanged: onName,
            )
          else
            _readonly(name),
          const SizedBox(height: 8),
          _label('Position'),
          if (nameEditable && !readOnly)
            TextFormField(
              initialValue: position,
              enabled: true,
              decoration: _decoration(hint: positionHint ?? 'Position'),
              onChanged: onPosition,
            )
          else
            _readonly(position),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Date', required: canEditDt),
                    _dateField(
                      value: dateStr,
                      onTap: canEditDt ? onPickDate : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Time', required: canEditDt),
                    _timeField(
                      value: timeStr,
                      onTap: canEditDt ? onPickTime : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _label('Signed', required: canEditDt),
          if (readOnly)
            signature.trim().isEmpty
                ? Text(
                    'No signature available.',
                    style: TextStyle(color: Colors.grey.shade600),
                  )
                : Image.memory(
                    Uri.parse(signature).data!.contentAsBytes(),
                    height: 80,
                    fit: BoxFit.contain,
                    errorBuilder: (_, error, stackTrace) => Text(
                      'Signature on file',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  )
          else
            SignaturePadField(
              initialData: signature.isEmpty ? null : signature,
              onSignatureChanged: onSign ?? (_) {},
            ),
        ],
      ),
    );
  }

  Widget _readonly(String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        value.trim().isEmpty ? '—' : value,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _yellowHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.brandYellow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final endGroups = form.step5EndOfInterventionEntries();

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          'Optional sections (5–8) — turn on only if you need them:',
          style: TextStyle(
            color: Colors.grey.shade800,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        _sectionToggle(
          label: 'Section 5',
          value: form.enableSection5,
          onChanged: readOnly
              ? null
              : (v) {
                  form.enableSection5 = v;
                  widget.onChanged();
                  if (v) {
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _scrollTo(_sec5Key),
                    );
                  }
                },
          onRowTap: form.enableSection5 ? () => _scrollTo(_sec5Key) : null,
        ),
        _sectionToggle(
          label: 'Section 6',
          value: form.enableSection6,
          requiredMark: true,
          onChanged: null,
          onRowTap: () => _scrollTo(_sec6Key),
        ),
        _sectionToggle(
          label: 'Section 7',
          value: form.enableSection7,
          requiredMark: true,
          onChanged: null,
          onRowTap: () => _scrollTo(_sec7Key),
        ),
        _sectionToggle(
          label: 'Section 8',
          value: form.enableSection8,
          onChanged: readOnly
              ? null
              : (v) {
                  form.enableSection8 = v;
                  if (v && form.areaOwnerDatetime == null) {
                    form.areaOwnerDatetime = DateTime.now();
                  }
                  widget.onChanged();
                  if (v) {
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _scrollTo(_sec8Key),
                    );
                  }
                },
          onRowTap: () {
            if (!form.enableSection8 && !readOnly) {
              form.enableSection8 = true;
              form.areaOwnerDatetime ??= DateTime.now();
              widget.onChanged();
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _scrollTo(_sec8Key),
              );
            } else if (form.enableSection8) {
              _scrollTo(_sec8Key);
            }
          },
        ),
        const SizedBox(height: 8),
        if (form.enableSection5) ...[
          KeyedSubtree(
            key: _sec5Key,
            child: _yellowHeader('Section 5 – Temporary Removal of Isolation'),
          ),
          const SizedBox(height: 10),
          _label('Lockout(s) being removed'),
          TextFormField(
            initialValue: form.lockoutRemoved,
            enabled: !readOnly,
            maxLines: 2,
            onChanged: (v) => form.lockoutRemoved = v,
            decoration: _decoration(hint: 'Describe lockout(s) being removed'),
          ),
          const SizedBox(height: 10),
          _label('Justification'),
          TextFormField(
            initialValue: form.justification,
            enabled: !readOnly,
            maxLines: 3,
            onChanged: (v) => form.justification = v,
            decoration:
                _decoration(hint: 'Justification for temporary removal'),
          ),
          const SizedBox(height: 12),
          _signerCard(
            title: 'Approved By (Permit Issuer)',
            name: form.issuer,
            position: form.issuerPosition,
            signature: form.sec5IssuerApprovalSignature,
            dateTime: form.sec5IssuerApprovalDateTime,
            onSign: readOnly
                ? null
                : (v) {
                    form.sec5IssuerApprovalSignature = v?.trim() ?? '';
                    form.sec5IssuerApprovalDateTime =
                        form.sec5IssuerApprovalSignature.isEmpty
                            ? null
                            : DateTime.now();
                    widget.onChanged();
                  },
          ),
          _signerCard(
            title: 'Approved By (Area Owner)',
            name: form.sec5AreaOwnerName,
            position: form.sec5AreaOwnerPosition,
            nameEditable: true,
            onName: (v) => form.sec5AreaOwnerName = v,
            onPosition: (v) => form.sec5AreaOwnerPosition = v,
            signature: form.sec5AreaOwnerApprovalSignature,
            dateTime: form.sec5AreaOwnerApprovalDateTime,
            onSign: readOnly
                ? null
                : (v) {
                    form.sec5AreaOwnerApprovalSignature = v?.trim() ?? '';
                    form.sec5AreaOwnerApprovalDateTime =
                        form.sec5AreaOwnerApprovalSignature.isEmpty
                            ? null
                            : DateTime.now();
                    widget.onChanged();
                  },
          ),
          _signerCard(
            title: 'Re-isolation (Permit Acceptor)',
            name: form.acceptorName,
            position: form.acceptorPosition,
            signature: form.sec5AcceptorReisoSignature,
            dateTime: form.sec5AcceptorReisoDateTime,
            onSign: readOnly
                ? null
                : (v) {
                    form.sec5AcceptorReisoSignature = v?.trim() ?? '';
                    form.sec5AcceptorReisoDateTime =
                        form.sec5AcceptorReisoSignature.isEmpty
                            ? null
                            : DateTime.now();
                    widget.onChanged();
                  },
          ),
          _signerCard(
            title: 'Closure (Permit Issuer)',
            name: form.issuer,
            position: form.issuerPosition,
            signature: form.sec5IssuerClosureSignature,
            dateTime: form.sec5IssuerClosureDateTime,
            onSign: readOnly
                ? null
                : (v) {
                    form.sec5IssuerClosureSignature = v?.trim() ?? '';
                    form.sec5IssuerClosureDateTime =
                        form.sec5IssuerClosureSignature.isEmpty
                            ? null
                            : DateTime.now();
                    widget.onChanged();
                  },
          ),
        ],
        if (form.enableSection6) ...[
          KeyedSubtree(
            key: _sec6Key,
            child: _yellowHeader('Section 6 – Work Completion'),
          ),
          const SizedBox(height: 10),
          for (final entry in endGroups)
            widget.isolationGroupBuilder(entry.$1, entry.$2),
          const SizedBox(height: 8),
          const Text(
            'I confirm it is safe to cancel LOTO and checks are verified.',
            style: TextStyle(
              color: AppColors.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          _signerCard(
            title: 'Permit Acceptor — Work completion sign',
            name: form.acceptorName,
            position: form.acceptorPosition,
            signature: form.sec6AcceptorSignature,
            dateTime: form.sec6AcceptorDateTime,
            dateTimeEditable: true,
            onPickDate: readOnly
                ? null
                : () => _pickDateOnly(
                      current: form.sec6AcceptorDateTime,
                      onPicked: (dt) {
                        form.sec6AcceptorDateTime = dt;
                        widget.onChanged();
                      },
                    ),
            onPickTime: readOnly
                ? null
                : () => _pickTimeOnly(
                      current: form.sec6AcceptorDateTime,
                      onPicked: (dt) {
                        form.sec6AcceptorDateTime = dt;
                        widget.onChanged();
                      },
                    ),
            onSign: readOnly
                ? null
                : (v) {
                    form.sec6AcceptorSignature = v?.trim() ?? '';
                    if (form.sec6AcceptorSignature.isEmpty) {
                      form.sec6AcceptorDateTime = null;
                    } else {
                      form.sec6AcceptorDateTime ??= DateTime.now();
                    }
                    widget.onChanged();
                  },
          ),
        ],
        if (form.enableSection7) ...[
          KeyedSubtree(
            key: _sec7Key,
            child: _yellowHeader('Section 7 – LOTO Permit cancellation'),
          ),
          const SizedBox(height: 10),
          const Text(
            'I confirm safeguards are in place and Section 6 is complete.',
            style: TextStyle(
              color: AppColors.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          _signerCard(
            title: 'Permit Issuer (Customer) — Cancellation',
            name: form.issuer,
            position: form.issuerPosition,
            signature: form.sec7IssuerSignature,
            dateTime: form.sec7IssuerDateTime,
            dateTimeEditable: true,
            onPickDate: readOnly
                ? null
                : () => _pickDateOnly(
                      current: form.sec7IssuerDateTime,
                      onPicked: (dt) {
                        form.sec7IssuerDateTime = dt;
                        widget.onChanged();
                      },
                    ),
            onPickTime: readOnly
                ? null
                : () => _pickTimeOnly(
                      current: form.sec7IssuerDateTime,
                      onPicked: (dt) {
                        form.sec7IssuerDateTime = dt;
                        widget.onChanged();
                      },
                    ),
            onSign: readOnly
                ? null
                : (v) {
                    form.sec7IssuerSignature = v?.trim() ?? '';
                    if (form.sec7IssuerSignature.isEmpty) {
                      // Keep date/time user already set (web behaviour).
                    } else {
                      form.sec7IssuerDateTime ??= DateTime.now();
                    }
                    widget.onChanged();
                  },
          ),
        ],
        if (form.enableSection8) ...[
          KeyedSubtree(
            key: _sec8Key,
            child: _yellowHeader('Section 8 – Handover'),
          ),
          const SizedBox(height: 10),
          _signerCard(
            title: 'Area Owner',
            name: form.areaOwnerName,
            position: form.areaOwnerPosition,
            nameEditable: true,
            onName: (v) => form.areaOwnerName = v,
            onPosition: (v) => form.areaOwnerPosition = v,
            signature: form.areaOwnerSignature,
            dateTime: form.areaOwnerDatetime,
            dateTimeEditable: true,
            onPickDate: readOnly
                ? null
                : () => _pickDateOnly(
                      current: form.areaOwnerDatetime,
                      onPicked: (dt) {
                        form.areaOwnerDatetime = dt;
                        widget.onChanged();
                      },
                    ),
            onPickTime: readOnly
                ? null
                : () => _pickTimeOnly(
                      current: form.areaOwnerDatetime,
                      onPicked: (dt) {
                        form.areaOwnerDatetime = dt;
                        widget.onChanged();
                      },
                    ),
            onSign: readOnly
                ? null
                : (v) {
                    form.areaOwnerSignature = v?.trim() ?? '';
                    if (form.areaOwnerSignature.isEmpty) {
                      // keep datetime
                    } else {
                      form.areaOwnerDatetime ??= DateTime.now();
                    }
                    widget.onChanged();
                  },
          ),
        ],
      ],
    );
  }
}
