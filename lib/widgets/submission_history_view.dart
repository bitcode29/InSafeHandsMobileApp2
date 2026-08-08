import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_layout.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/models/checklist_constants.dart';
import 'package:insafehands/models/loto_form_state.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/providers/role_access_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/loto_permit_util.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/submission_history_refresh.dart';
import 'package:insafehands/widgets/access_denied_panel.dart';
import 'package:insafehands/widgets/app_confirm_dialog.dart';
import 'package:insafehands/widgets/app_snack.dart';
import 'package:insafehands/widgets/module_icon_strip.dart';
import 'package:insafehands/widgets/work_permit_history_card.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Shared submission history: top icons + search + cards.
class SubmissionHistoryView extends StatefulWidget {
  const SubmissionHistoryView({
    super.key,
    required this.modules,
    this.stripModules,
    this.initialModule,
    this.showCreateButton = false,
    this.onCreate,
  });

  final List<ModuleKind> modules;
  /// Top icon strip — defaults to [modules]. Use [dashboardModuleStrip] for all tabs.
  final List<ModuleKind>? stripModules;
  final ModuleKind? initialModule;
  final bool showCreateButton;
  final VoidCallback? onCreate;

  @override
  State<SubmissionHistoryView> createState() => _SubmissionHistoryViewState();
}

class _SubmissionHistoryViewState extends State<SubmissionHistoryView> {
  static const _pageSize = 10;

  final _api = ApiService();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _dateFormat = DateFormat('MM/dd/yy');
  final Map<ModuleKind, List<Map<String, dynamic>>> _cache = {};

  late ModuleKind _selected;
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 1;
  int _loadToken = 0;
  String? _error;
  bool _roleAccessReadySeen = false;

  @override
  void initState() {
    super.initState();
    _selected = _resolveInitialModule();
    _scrollController.addListener(_onScroll);
    SubmissionHistoryRefresh.tick.addListener(_onExternalRefresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(reset: true));
  }

  void _onExternalRefresh() {
    if (!mounted) return;
    _cache.clear();
    _load(reset: true);
  }

  @override
  void didUpdateWidget(covariant SubmissionHistoryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialModule == widget.initialModule) return;

    final next = _resolveInitialModule();
    setState(() {
      _selected = next;
      _items = _cache[next] ?? [];
      _loading = _cache[next] == null;
      _error = null;
    });
    _load(reset: true);
  }

  ModuleKind _resolveInitialModule() {
    final requested = widget.initialModule;
    if (requested != null && widget.modules.contains(requested)) {
      return requested;
    }
    return widget.modules.first;
  }

  @override
  void dispose() {
    SubmissionHistoryRefresh.tick.removeListener(_onExternalRefresh);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _loading || _loadingMore || !_hasMore) {
      return;
    }
    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;
    if (position.pixels < position.maxScrollExtent * 0.8) return;
    _load(reset: false);
  }

  void _onModuleSelected(ModuleKind kind) {
    if (kind == _selected) return;
    if (!widget.modules.contains(kind)) {
      context.go(kind.postSaveRoute);
      return;
    }
    setState(() {
      _selected = kind;
      _items = _cache[kind] ?? [];
      _loading = _cache[kind] == null;
      _error = null;
    });
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      setState(() {
        _loading = false;
        _loadingMore = false;
        _items = [];
      });
      return;
    }

    final kind = _selected;
    final access = context.read<RoleAccessProvider>();
    if (access.loaded && !access.canView(kind)) {
      setState(() {
        _loading = false;
        _loadingMore = false;
        _items = [];
        _error = null;
      });
      return;
    }

    final token = ++_loadToken;
    final searchTerm = _searchController.text.trim();

    if (reset) {
      setState(() {
        _loading = true;
        _loadingMore = false;
        _error = null;
        _page = 1;
        _hasMore = true;
        _cache.remove(kind);
        _items = [];
      });
    } else {
      if (_loadingMore || !_hasMore) return;
      setState(() => _loadingMore = true);
    }

    final page = reset ? 1 : _page + 1;

    try {
      List<Map<String, dynamic>> batch;
      if (kind == ModuleKind.fieldService) {
        batch = await _loadFieldServiceAndLoto(
          userId: user.id,
          page: page,
          searchTerm: searchTerm,
        );
      } else {
        final result = await _api.getModuleSubmissionsPage(
          apiBase: kind.apiBase,
          userId: user.id,
          page: page,
          pageSize: _pageSize,
          searchTerm: searchTerm,
        );
        if (!mounted || token != _loadToken || kind != _selected) return;
        batch = result.data ?? [];
        if (!result.isSuccess && batch.isEmpty && reset) {
          setState(() {
            _loading = false;
            _loadingMore = false;
            _error = result.message ?? 'Unable to load history';
          });
          return;
        }
      }

      if (!mounted || token != _loadToken || kind != _selected) return;

      setState(() {
        if (reset) {
          _items = batch;
        } else {
          _items = _mergeUnique(_items, batch);
        }
        _cache[kind] = List<Map<String, dynamic>>.from(_items);
        _page = page;
        _hasMore = batch.length >= _pageSize;
        _loading = false;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || token != _loadToken || kind != _selected) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (_items.isEmpty) {
          _error = 'Unable to load history';
        }
      });
    }
  }

  /// Unified FSE + LOTO list — MobileWeb field-service-employee merge.
  Future<List<Map<String, dynamic>>> _loadFieldServiceAndLoto({
    required int userId,
    required int page,
    required String searchTerm,
  }) async {
    final fseResult = await _api.getModuleSubmissionsPage(
      apiBase: AppConfig.checkListServiceUrl,
      userId: userId,
      page: page,
      pageSize: _pageSize,
      searchTerm: searchTerm,
    );
    final lotoResult = await _api.getModuleSubmissionsPage(
      apiBase: AppConfig.lotoPermitUrl,
      userId: userId,
      page: page,
      pageSize: _pageSize,
      searchTerm: searchTerm,
    );

    final fse = (fseResult.data ?? []).map((item) {
      final row = Map<String, dynamic>.from(item);
      row[LotoFormState.recordTypeKey] = LotoFormState.recordTypeFse;
      row['displayId'] = row['displayId'] ?? 'FSE-${row['id']}';
      return row;
    });
    final loto = (lotoResult.data ?? []).map((item) {
      final row = Map<String, dynamic>.from(item);
      row[LotoFormState.recordTypeKey] = LotoFormState.recordTypeLoto;
      row['displayId'] = row['displayId'] ?? 'LOTO-${row['id']}';
      row['observationAction'] =
          row['observationAction'] ?? LotoFormState.checklistName;
      return row;
    });

    final merged = [...fse, ...loto];
    merged.sort((a, b) {
      final aDate = DateTime.tryParse(
            (a['updatedDate'] ?? a['creatdDate'] ?? a['date'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = DateTime.tryParse(
            (b['updatedDate'] ?? b['creatdDate'] ?? b['date'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return merged;
  }

  List<Map<String, dynamic>> _mergeUnique(
    List<Map<String, dynamic>> existing,
    List<Map<String, dynamic>> incoming,
  ) {
    final merged = <String, Map<String, dynamic>>{
      for (final item in existing) _historyItemKey(item): item,
    };
    for (final item in incoming) {
      merged[_historyItemKey(item)] = item;
    }
    return merged.values.toList();
  }

  String _historyItemKey(Map<String, dynamic> item) {
    final type = item[LotoFormState.recordTypeKey]?.toString() ??
        (LotoFormState.isLotoRecord(item)
            ? LotoFormState.recordTypeLoto
            : LotoFormState.recordTypeFse);
    final id = item['id']?.toString() ?? '${item.hashCode}';
    return '$type-$id';
  }

  List<Map<String, dynamic>> get _filtered => _items;

  String _cardTitle(Map<String, dynamic> item) {
    if (_selected == ModuleKind.fieldService &&
        LotoFormState.isLotoRecord(item)) {
      return 'LOTO Permits-CS-FS';
    }
    return _selected.title;
  }

  String _firstNonEmpty(Map<String, dynamic> item, List<String> keys) {
    for (final key in keys) {
      final value = item[key]?.toString().trim() ?? '';
      if (value.isNotEmpty && value != 'null' && value != '0') return value;
    }
    return '-';
  }

  String _cardLocation(Map<String, dynamic> item) {
    if (_selected == ModuleKind.toolboxTalk) {
      return _firstNonEmpty(item, const ['company']);
    }
    if (_selected == ModuleKind.fieldService) {
      if (LotoFormState.isLotoRecord(item)) {
        return _firstNonEmpty(item, const ['area', 'equipment']);
      }
      return _firstNonEmpty(item, const ['siteName']);
    }
    if (_selected == ModuleKind.walkAndTalk) {
      final type = ChecklistConstants.labelForValue(
        ChecklistConstants.walkAndTalkChecklists,
        item['areaType'] ?? item['observationAction'],
      ).trim();
      if (type.isEmpty || type == '0') {
        // areaType bool-style from older APIs
        final areaType = item['areaType'];
        if (areaType == true || areaType?.toString() == 'true') {
          return 'Walk & talk';
        }
        if (areaType == false || areaType?.toString() == 'false') {
          return 'Areas';
        }
        return '-';
      }
      return type;
    }
    // Near Miss web list shows projectName under the location icon when
    // location is blank; keep location preferred when present.
    if (_selected == ModuleKind.nearMiss) {
      return _firstNonEmpty(item, const [
        'location',
        'projectName',
        'siteName',
      ]);
    }
    return _firstNonEmpty(item, const ['location', 'projectName']);
  }

  String _cardInitiatedBy(Map<String, dynamic> item) {
    return _firstNonEmpty(item, const [
      'issuedUserName',
      'issuedName',
      'assuedUserName',
      'createdUserName',
      'createdBy',
      'seName',
    ]);
  }

  String _cardId(Map<String, dynamic> item) {
    final display = item['displayId']?.toString().trim();
    if (display != null && display.isNotEmpty) return display;
    return item['id']?.toString() ?? '-';
  }

  /// MobileWeb: `isShowDeleteBtn` (role Delete) + creator == current user.
  bool _canDeleteItem(Map<String, dynamic> item, int? userId) {
    if (userId == null || userId <= 0) return false;
    final access = context.read<RoleAccessProvider>();
    if (!access.loaded || !access.canDelete(_selected)) return false;

    if (_selected == ModuleKind.fieldService &&
        LotoFormState.isLotoRecord(item)) {
      final creator = ProjectUsers.asInt(
        item['createdUserId'] ?? item['createdBy'] ?? item['issuedBy'],
      );
      return creator > 0 && creator == userId;
    }
    return _selected.canDeleteHistory(item, userId);
  }

  String? _actionLabelFor(Map<String, dynamic> item, int? userId) {
    if (_selected == ModuleKind.fieldService &&
        LotoFormState.isLotoRecord(item)) {
      if (userId != null &&
          canEditLotoPermit(item: item, currentUserId: userId)) {
        return 'Edit';
      }
      return 'View';
    }
    return userId == null ? null : _selected.historyActionLabel(item, userId);
  }

  String _dateLabel(Map<String, dynamic> item) {
    final raw = item['date'] ?? item['issuedDate'] ?? item['creatdDate'];
    if (raw == null) return '-';
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) return raw.toString();
    return _dateFormat.format(parsed);
  }

  Future<void> _onHistoryAction(Map<String, dynamic> item) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final recordId = int.tryParse(item['id']?.toString() ?? '') ?? 0;
    if (recordId <= 0) return;

    if (_selected == ModuleKind.fieldService &&
        LotoFormState.isLotoRecord(item)) {
      final editable = canEditLotoPermit(item: item, currentUserId: user.id);
      final extra = Map<String, dynamic>.from(item);
      extra['_viewOnly'] = !editable;
      await context.push(
        '${ModuleKind.fieldService.listRoute}/create-loto',
        extra: extra,
      );
      if (!mounted) return;
      _cache.clear();
      await _load(reset: true);
      return;
    }

    final String route;
    if (_selected.historyOpensEdit(item, user.id)) {
      route = _selected.createRoute;
    } else if (_selected.historyOpensApproval(item, user.id)) {
      route = _selected.approveRouteFor(recordId);
    } else {
      route = _selected.viewRoute(recordId);
    }

    await context.push(route, extra: item);
    if (!mounted) return;
    _cache.clear();
    await _load(reset: true);
  }

  Future<void> _onDelete(Map<String, dynamic> item) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    if (!_canDeleteItem(item, user.id)) return;

    final recordId = int.tryParse(item['id']?.toString() ?? '') ?? 0;
    if (recordId <= 0) return;

    final isLoto = LotoFormState.isLotoRecord(item);
    final label = isLoto ? 'LOTO Permit' : _selected.title;

    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Delete $label?',
      message:
          'Record #$recordId will be permanently deleted. This cannot be undone.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      icon: Icons.delete_outline_rounded,
      danger: true,
    );
    if (!confirmed || !mounted) return;

    try {
      final result = await _api.deleteModule(
        apiBase: isLoto ? AppConfig.lotoPermitUrl : _selected.apiBase,
        id: recordId,
      );
      if (!mounted) return;
      if (result.isSuccess) {
        AppSnack.success(context, '$label has been deleted.');
        _cache.clear();
        await _load(reset: true);
      } else {
        AppSnack.error(
          context,
          result.message ?? 'Unable to delete record',
          title: 'Delete failed',
        );
      }
    } catch (_) {
      if (!mounted) return;
      AppSnack.error(
        context,
        'Network error. Please try again.',
        title: 'Connection',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().user?.id;
    final access = context.watch<RoleAccessProvider>();
    final filtered = _filtered;
    final rolesPending = !access.loaded || access.loading;
    final canView = access.loaded && access.canView(_selected);
    final canCreate = access.loaded && access.canCreate(_selected);

    if (access.loaded && !_roleAccessReadySeen) {
      _roleAccessReadySeen = true;
      if (canView) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _load(reset: true);
        });
      }
    }

    return Column(
      children: [
        ModuleIconStrip(
          modules: widget.stripModules ?? widget.modules,
          selected: _selected,
          onSelected: _onModuleSelected,
        ),
        if (rolesPending)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (!canView)
          Expanded(
            child: AccessDeniedPanel(
              accessTitle: access.deniedTitle(
                kind: _selected,
                action: RoleAccessAction.view,
              ),
              categoryHint: _selected.accessCategory,
              showBack: false,
            ),
          )
        else ...[
        Padding(
          padding: AppLayout.searchRow,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _load(reset: true),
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
                  onPressed: () => _load(reset: true),
                  icon: const Icon(
                    Icons.tune_rounded,
                    color: AppColors.brandBlack,
                  ),
                ),
              ),
              if (widget.showCreateButton &&
                  widget.onCreate != null &&
                  canCreate) ...[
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
                          onRefresh: () => _load(reset: true),
                          child: ListView.builder(
                            controller: _scrollController,
                            padding: AppLayout.list,
                            itemCount: filtered.length + (_loadingMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= filtered.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              final item = filtered[index];
                              final actionLabel = _actionLabelFor(item, userId);
                              final canDelete = _canDeleteItem(item, userId);
                              if (_selected == ModuleKind.workPermit) {
                                return WorkPermitHistoryCard(
                                  item: item,
                                  actionLabel: actionLabel,
                                  onAction: actionLabel == null
                                      ? null
                                      : () => _onHistoryAction(item),
                                  onDelete:
                                      canDelete ? () => _onDelete(item) : null,
                                );
                              }
                              return _SubmissionCard(
                                title: _cardTitle(item),
                                icon: _selected.icon,
                                id: _cardId(item),
                                date: _dateLabel(item),
                                location: _cardLocation(item),
                                locationIcon: _selected == ModuleKind.toolboxTalk
                                    ? Icons.apartment_outlined
                                    : (_selected == ModuleKind.walkAndTalk
                                        ? Icons.category_outlined
                                        : Icons.location_on_outlined),
                                typeLabel: _selected == ModuleKind.toolboxTalk
                                    ? ChecklistConstants.labelForValue(
                                        ChecklistConstants.toolboxTalkChecklists,
                                        ProjectUsers.asInt(item['talkType']),
                                      )
                                    : (_selected == ModuleKind.fieldService
                                        ? (item['observationAction']
                                                ?.toString() ??
                                            '')
                                        : null),
                                initiatedFor: LotoFormState.isLotoRecord(item)
                                    ? (item['lineManagerName']?.toString() ??
                                        item['acceptorName']?.toString() ??
                                        '-')
                                    : _selected.initiatedForLabel(item),
                                initiatedBy: _cardInitiatedBy(item),
                                status: actionLabel == null
                                    ? _selected.historyStatusLabel(item)
                                    : null,
                                actionLabel: actionLabel,
                                actionColor: actionLabel == null
                                    ? null
                                    : _historyActionColorForItem(
                                        actionLabel,
                                        item,
                                      ),
                                onAction: actionLabel == null
                                    ? null
                                    : () => _onHistoryAction(item),
                                onDelete:
                                    canDelete ? () => _onDelete(item) : null,
                              );
                            },
                          ),
                        ),
        ),
        ],
      ],
    );
  }

  Color _historyActionColorForItem(String label, Map<String, dynamic> item) {
    return _historyActionColorStatic(label);
  }
}

Color _historyActionColorStatic(String label) {
  final key = label.toLowerCase();
  if (key.contains('pending')) return const Color(0xFFE6A800);
  if (key.contains('approved')) return const Color(0xFF2E7D32);
  if (key.contains('rejected')) return AppColors.danger;
  if (key == 'edit' || key.startsWith('raised')) return AppColors.brandBlue;
  if (key == 'view') return const Color(0xFF2E7D32);
  return AppColors.brandBlue;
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
    this.locationIcon = Icons.location_on_outlined,
    this.typeLabel,
    this.status,
    this.actionLabel,
    this.actionColor,
    this.onAction,
    this.onDelete,
  });

  final String title;
  final IconData icon;
  final String id;
  final String date;
  final String location;
  final IconData locationIcon;
  final String? typeLabel;
  final String initiatedFor;
  final String initiatedBy;
  final String? status;
  final String? actionLabel;
  final Color? actionColor;
  final VoidCallback? onAction;
  final VoidCallback? onDelete;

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
              if (onDelete != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Delete',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.danger,
                    size: 22,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          _metaRow(Icons.calendar_today_outlined, date),
          if (typeLabel != null &&
              typeLabel!.trim().isNotEmpty &&
              typeLabel != '0')
            _metaRow(Icons.checklist_outlined, typeLabel!),
          _metaRow(locationIcon, location),
          _metaRow(Icons.person_outline, 'Initiated for: $initiatedFor'),
          _metaRow(Icons.verified_user_outlined, 'Initiated By: $initiatedBy'),
          const SizedBox(height: 12),
          if (actionLabel != null)
            Material(
              color: actionColor ?? _historyActionColor(actionLabel!),
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  child: _centeredActionLabel(
                    icon: _historyActionIcon(actionLabel!),
                    label: actionLabel!,
                    labelStyle: AppTypography.labelStyle(
                      color: Colors.white,
                      weight: FontWeight.w800,
                    ).copyWith(fontSize: AppTypography.status),
                    iconColor: Colors.white,
                    chevronColor: Colors.white,
                  ),
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                color: _historyActionColor(status ?? 'Pending'),
                borderRadius: BorderRadius.circular(10),
              ),
              child: _centeredActionLabel(
                icon: _historyActionIcon(status ?? 'Pending'),
                label: status ?? 'Pending for Approval',
                labelStyle: AppTypography.labelStyle(
                  color: Colors.white,
                  weight: FontWeight.w800,
                ).copyWith(fontSize: AppTypography.status),
                iconColor: Colors.white,
                chevronColor: Colors.white,
                showChevron: false,
              ),
            ),
        ],
      ),
    );
  }

  Color _historyActionColor(String label) => _historyActionColorStatic(label);

  IconData _historyActionIcon(String label) {
    final key = label.toLowerCase();
    if (key.contains('pending')) return Icons.hourglass_bottom;
    if (key.contains('approved')) return Icons.check_circle_outline;
    if (key.contains('rejected')) return Icons.cancel_outlined;
    if (key == 'edit' || key.startsWith('raised')) return Icons.edit_outlined;
    return Icons.visibility_outlined;
  }

  Widget _centeredActionLabel({
    required IconData icon,
    required String label,
    required TextStyle labelStyle,
    Color iconColor = AppColors.brandBlack,
    Color chevronColor = AppColors.brandBlack,
    bool showChevron = true,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 20,
          child: showChevron
              ? const Icon(Icons.chevron_right, size: 20, color: Colors.transparent)
              : null,
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 8),
              Text(label, style: labelStyle),
            ],
          ),
        ),
        if (showChevron)
          Icon(Icons.chevron_right, size: 20, color: chevronColor),
      ],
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
