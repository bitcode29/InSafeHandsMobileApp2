import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_layout.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/widgets/module_icon_strip.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Shared submission history: top icons + search + cards.
class SubmissionHistoryView extends StatefulWidget {
  const SubmissionHistoryView({
    super.key,
    required this.modules,
    this.initialModule,
    this.showCreateButton = false,
    this.onCreate,
  });

  final List<ModuleKind> modules;
  final ModuleKind? initialModule;
  final bool showCreateButton;
  final VoidCallback? onCreate;

  @override
  State<SubmissionHistoryView> createState() => _SubmissionHistoryViewState();
}

class _SubmissionHistoryViewState extends State<SubmissionHistoryView> {
  final _api = ApiService();
  final _searchController = TextEditingController();
  final _dateFormat = DateFormat('MM/dd/yy');

  late ModuleKind _selected;
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialModule ?? widget.modules.first;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      setState(() {
        _loading = false;
        _items = [];
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result =
          await _api.getModuleSubmissions(_selected.historyPath(user.id));
      if (!mounted) return;
      setState(() {
        _items = result.data ?? [];
        _loading = false;
        if (!result.isSuccess && _items.isEmpty) {
          _error = result.message ?? 'Unable to load history';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unable to load history';
      });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _items;
    return _items.where((item) {
      final haystack = [
        item['id'],
        item['location'],
        item['status'],
        item['assignToName'],
        item['assignUserName'],
        item['issuedName'],
        item['assuedUserName'],
        item['projectName'],
        item['description'],
        item['concern'],
        item['observation'],
      ].map((e) => e?.toString().toLowerCase() ?? '').join(' ');
      return haystack.contains(query);
    }).toList();
  }

  String _dateLabel(Map<String, dynamic> item) {
    final raw = item['date'] ?? item['issuedDate'] ?? item['creatdDate'];
    if (raw == null) return '-';
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) return raw.toString();
    return _dateFormat.format(parsed);
  }

  void _onHistoryAction(Map<String, dynamic> item) {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final recordId = int.tryParse(item['id']?.toString() ?? '') ?? 0;
    if (recordId <= 0) return;

    if (_selected.historyOpensEdit(item, user.id)) {
      context.push(_selected.createRoute, extra: item);
      return;
    }

    context.push(_selected.viewRoute(recordId), extra: item);
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().user?.id;
    final filtered = _filtered;

    return Column(
      children: [
        const SizedBox(height: 8),
        ModuleIconStrip(
          modules: widget.modules,
          selected: _selected,
          onSelected: (kind) {
            setState(() => _selected = kind);
            _load();
          },
        ),
        Padding(
          padding: AppLayout.searchRow,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: IconButton(
                  onPressed: _load,
                  icon: const Icon(
                    Icons.tune_rounded,
                    color: AppColors.brandBlack,
                  ),
                ),
              ),
              if (widget.showCreateButton && widget.onCreate != null) ...[
                const SizedBox(width: 8),
                Material(
                  color: AppColors.brandYellow,
                  borderRadius: BorderRadius.circular(12),
                  child: IconButton(
                    onPressed: widget.onCreate,
                    icon: const Icon(Icons.add, color: AppColors.brandBlack),
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null && filtered.isEmpty
                  ? Center(
                      child: Text(
                        _error!,
                        style: const TextStyle(color: AppColors.brandBlue),
                      ),
                    )
                  : filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'No submissions found',
                            style: TextStyle(
                              color: AppColors.brandBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          color: AppColors.brandBlue,
                          onRefresh: _load,
                          child: ListView.builder(
                            padding: AppLayout.list,
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              final actionLabel = userId == null
                                  ? null
                                  : _selected.historyActionLabel(item, userId);
                              return _SubmissionCard(
                                title: _selected.title,
                                icon: _selected.icon,
                                id: item['id']?.toString() ?? '-',
                                date: _dateLabel(item),
                                location: item['location']?.toString() ?? '-',
                                initiatedFor: item['assignToName']
                                        ?.toString() ??
                                    item['assignUserName']?.toString() ??
                                    item['seName']?.toString() ??
                                    '-',
                                initiatedBy: item['issuedName']?.toString() ??
                                    item['assuedUserName']?.toString() ??
                                    item['createdBy']?.toString() ??
                                    '-',
                                status: actionLabel == null
                                    ? _selected.historyStatusLabel(item)
                                    : null,
                                actionLabel: actionLabel,
                                onAction: actionLabel == null
                                    ? null
                                    : () => _onHistoryAction(item),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({
    required this.title,
    required this.icon,
    required this.id,
    required this.date,
    required this.location,
    required this.initiatedFor,
    required this.initiatedBy,
    this.status,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final IconData icon;
  final String id;
  final String date;
  final String location;
  final String initiatedFor;
  final String initiatedBy;
  final String? status;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.brandBlue.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.softYellow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: AppColors.brandBlack),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.cardTitleStyle(
                    color: AppColors.brandBlack,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.softYellow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '#$id',
                  style: AppTypography.captionStyle(
                    color: AppColors.brandBlack,
                  ).copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: AppTypography.badge,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _metaRow(Icons.calendar_today_outlined, date),
          _metaRow(Icons.location_on_outlined, location),
          _metaRow(Icons.person_outline, 'Initiated for: $initiatedFor'),
          _metaRow(Icons.verified_user_outlined, 'Initiated By: $initiatedBy'),
          const SizedBox(height: 12),
          if (actionLabel != null)
            Material(
              color: actionLabel == 'Edit'
                  ? AppColors.brandBlue
                  : const Color(0xFF2E7D32),
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  child: Row(
                    children: [
                      Icon(
                        actionLabel == 'Edit'
                            ? Icons.edit_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          actionLabel!,
                          style: AppTypography.labelStyle(
                            color: Colors.white,
                            weight: FontWeight.w800,
                          ).copyWith(fontSize: AppTypography.status),
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 20, color: Colors.white),
                    ],
                  ),
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.softYellow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.hourglass_bottom, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      status ?? 'Pending for Approval',
                      style: AppTypography.labelStyle(
                        color: const Color(0xFFC4A000),
                        weight: FontWeight.w800,
                      ).copyWith(fontSize: AppTypography.status),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 20),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _metaRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: AppTypography.labelStyle(
                color: Colors.grey.shade800,
                weight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
