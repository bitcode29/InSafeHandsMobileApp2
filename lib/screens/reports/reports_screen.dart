import 'package:flutter/material.dart';
import 'package:insafehands/config/app_layout.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/models/report_module_constants.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/widgets/app_multi_select_field.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _api = ApiService();
  final _dateFormat = DateFormat('MM/dd/yy');

  bool _searchExpanded = true;
  bool _applyUsers = false;
  bool _loadingMeta = true;
  bool _searching = false;
  bool _searchClicked = false;
  bool _noResults = false;

  String? _moduleName;
  DateTime _start = DateTime.now();
  DateTime _end = DateTime.now();

  List<Map<String, dynamic>> _allProjects = [];
  List<Map<String, dynamic>> _allUsers = [];
  List<Map<String, dynamic>> _results = [];

  List<String> _selectedUserIds = [];
  List<String> _selectedProjectIds = [];
  List<String> _selectedStatusIds = [];

  int _totalRecords = 0;
  String? _formError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMeta());
  }

  ReportModuleOption? get _selectedModule =>
      ReportModuleConstants.byModuleName(_moduleName);

  List<AppSelectOption> get _projectOptions {
    if (_applyUsers && _selectedUserIds.isNotEmpty) {
      final ids = _selectedUserIds.map(int.tryParse).whereType<int>().toSet();
      final fromUsers = <String, AppSelectOption>{};
      for (final user in _allUsers) {
        if (!ids.contains(_asInt(user['id']))) continue;
        final userProjects = user['projects'];
        if (userProjects is! List) continue;
        for (final p in userProjects) {
          if (p is! Map) continue;
          final id = p['id']?.toString() ?? '';
          if (id.isEmpty) continue;
          fromUsers[id] = AppSelectOption(
            id: id,
            label: p['projectName']?.toString() ?? p['name']?.toString() ?? id,
          );
        }
      }
      return fromUsers.values.toList();
    }

    return _allProjects
        .where((p) => p['isDelete'] != true)
        .map(
          (p) => AppSelectOption(
            id: p['id']?.toString() ?? '',
            label: p['name']?.toString() ?? 'Project ${p['id']}',
          ),
        )
        .where((p) => p.id.isNotEmpty)
        .toList();
  }

  List<AppSelectOption> get _userOptions => _allUsers
      .where((u) => u['isDelete'] != true)
      .map(
        (u) => AppSelectOption(
          id: u['id']?.toString() ?? '',
          label: _userLabel(u),
        ),
      )
      .where((o) => o.id.isNotEmpty)
      .toList();

  List<AppSelectOption> get _statusOptions =>
      (_selectedModule?.statuses ?? [])
          .map((s) => AppSelectOption(id: s.id, label: s.name))
          .toList();

  Future<void> _loadMeta() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      setState(() => _loadingMeta = false);
      return;
    }

    setState(() => _loadingMeta = true);
    try {
      final projectsFuture = _api.getProjectsByUser(user.id);
      final usersFuture = _api.getReportingUsers(user.id);
      final results = await Future.wait([projectsFuture, usersFuture]);
      if (!mounted) return;

      setState(() {
        _allProjects = results[0].data ?? [];
        _allUsers = results[1].data ?? [];
        _loadingMeta = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMeta = false);
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _start : _end;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.brandBlue,
            onPrimary: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
        if (_end.isBefore(_start)) _end = _start;
      } else {
        _end = picked;
      }
    });
  }

  bool _validate() {
    if (_applyUsers && _selectedUserIds.isEmpty) {
      _formError = 'Select Manager/User is required';
      return false;
    }
    if (_selectedProjectIds.isEmpty) {
      _formError = 'Project Name is required';
      return false;
    }
    if (_moduleName == null || _moduleName!.isEmpty) {
      _formError = 'Module Name is required';
      return false;
    }
    if (_selectedStatusIds.isEmpty) {
      _formError = 'Status is required';
      return false;
    }
    if (_end.isBefore(_start)) {
      _formError = 'End date must be on or after start date';
      return false;
    }
    _formError = null;
    return true;
  }

  Future<void> _search() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    setState(() {
      _searchClicked = true;
      _formError = null;
    });
    if (!_validate()) {
      setState(() {});
      return;
    }

    setState(() {
      _searching = true;
      _noResults = false;
    });

    final userIds = _applyUsers
        ? _selectedUserIds.map(int.tryParse).whereType<int>().toList()
        : [user.id];

    try {
      final result = await _api.searchReports({
        'userId': user.id,
        'users': userIds,
        'projectId':
            _selectedProjectIds.map(int.tryParse).whereType<int>().toList(),
        'status': _selectedStatusIds,
        'moduleName': _moduleName,
        'startDate': _start.toIso8601String(),
        'endDate': _end.toIso8601String(),
        'isApp': 1,
        'offset': 1,
        'pageSize': 50,
        'IsDownload': false,
      });

      if (!mounted) return;
      setState(() {
        _searching = false;
        _results = result.data?.records ?? [];
        _totalRecords = result.data?.totalRecords ?? _results.length;
        _noResults = _results.isEmpty;
        _searchExpanded = false;
        if (!result.isSuccess && _results.isEmpty) {
          _formError = result.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _noResults = true;
        _formError = 'Unable to load reports';
      });
    }
  }

  void _clear() {
    setState(() {
      _applyUsers = false;
      _selectedUserIds = [];
      _selectedProjectIds = [];
      _selectedStatusIds = [];
      _moduleName = null;
      _start = DateTime.now();
      _end = DateTime.now();
      _results = [];
      _totalRecords = 0;
      _searchClicked = false;
      _noResults = false;
      _formError = null;
      _searchExpanded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.cream,
      child: _loadingMeta
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: AppLayout.page,
              children: [
                _SearchPanel(
                  expanded: _searchExpanded,
                  onExpansionChanged: (v) =>
                      setState(() => _searchExpanded = v),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SwitchRow(
                        label: 'You want to Select Manager/User',
                        value: _applyUsers,
                        onChanged: (value) {
                          setState(() {
                            _applyUsers = value;
                            _selectedUserIds = [];
                            _selectedProjectIds = [];
                            _selectedStatusIds = [];
                          });
                        },
                      ),
                      if (_applyUsers) ...[
                        const SizedBox(height: 16),
                        AppMultiSelectField(
                          label: 'Select Manager/User',
                          required: true,
                          options: _userOptions,
                          selectedIds: _selectedUserIds,
                          onChanged: (ids) => setState(() {
                            _selectedUserIds = ids;
                            _selectedProjectIds = [];
                            _selectedStatusIds = [];
                          }),
                        ),
                      ],
                      const SizedBox(height: 16),
                      AppMultiSelectField(
                        label: 'Project Name',
                        required: true,
                        options: _projectOptions,
                        selectedIds: _selectedProjectIds,
                        onChanged: (ids) =>
                            setState(() => _selectedProjectIds = ids),
                      ),
                      const SizedBox(height: 16),
                      _ModuleDropdown(
                        value: _moduleName,
                        onChanged: (value) => setState(() {
                          _moduleName = value;
                          _selectedStatusIds = [];
                        }),
                      ),
                      const SizedBox(height: 16),
                      AppMultiSelectField(
                        label: 'Status',
                        required: true,
                        options: _statusOptions,
                        selectedIds: _selectedStatusIds,
                        placeholder: _moduleName == null
                            ? 'Select module first'
                            : 'Select status',
                        onChanged: (ids) =>
                            setState(() => _selectedStatusIds = ids),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _DateField(
                              label: 'Start Date',
                              value: _dateFormat.format(_start),
                              onTap: () => _pickDate(isStart: true),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _DateField(
                              label: 'End Date',
                              value: _dateFormat.format(_end),
                              onTap: () => _pickDate(isStart: false),
                            ),
                          ),
                        ],
                      ),
                      if (_formError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _formError!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _searching ? null : _clear,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.brandBlue,
                                side: const BorderSide(
                                  color: AppColors.brandBlue,
                                ),
                                minimumSize: const Size(0, 46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Clear'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: _searching ? null : _search,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.brandBlue,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _searching
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Search'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (!_searchClicked)
                  _InfoBanner(
                    message:
                        'Use the filters above to search and view reports.',
                    color: AppColors.brandBlue.withValues(alpha: 0.08),
                    icon: Icons.info_outline_rounded,
                  )
                else if (_noResults)
                  const _InfoBanner(
                    message: 'No reports found for the selected criteria.',
                    color: AppColors.softYellow,
                    icon: Icons.search_off_rounded,
                  )
                else if (_results.isNotEmpty) ...[
                  Text(
                    '$_totalRecords result(s)',
                    style: AppTypography.labelStyle(
                      color: AppColors.brandBlue,
                      weight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._results.map(
                    (item) => _ReportResultCard(
                      moduleName: _moduleName ?? '',
                      item: item,
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _userLabel(Map<String, dynamic> user) {
    final first = user['firstName']?.toString() ?? '';
    final last = user['lastName']?.toString() ?? '';
    final full = '$first $last'.trim();
    return full.isEmpty ? user['userName']?.toString() ?? 'User' : full;
  }
}

class _SearchPanel extends StatelessWidget {
  const _SearchPanel({
    required this.expanded,
    required this.onExpansionChanged,
    required this.child,
  });

  final bool expanded;
  final ValueChanged<bool> onExpansionChanged;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: expanded,
          onExpansionChanged: onExpansionChanged,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Text(
            'Search Report',
            style: AppTypography.cardTitleStyle(color: AppColors.brandBlue),
          ),
          iconColor: AppColors.brandBlue,
          collapsedIconColor: AppColors.brandBlue,
          children: [child],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: RichText(
            text: TextSpan(
              style: AppTypography.labelStyle(
                color: AppColors.brandBlue,
                weight: FontWeight.w700,
              ),
              children: [
                TextSpan(text: label),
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
          activeThumbColor: AppColors.brandBlue,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _ModuleDropdown extends StatelessWidget {
  const _ModuleDropdown({
    required this.value,
    required this.onChanged,
  });

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: AppTypography.labelStyle(
              color: AppColors.brandBlue,
              weight: FontWeight.w700,
            ),
            children: const [
              TextSpan(text: 'Module Name'),
              TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.danger),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.inputFill,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          hint: const Text('Select Module Name'),
          items: ReportModuleConstants.modules
              .map(
                (m) => DropdownMenuItem<String>(
                  value: m.moduleName,
                  child: Text(m.name),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: AppTypography.labelStyle(
              color: AppColors.brandBlue,
              weight: FontWeight.w700,
            ),
            children: [
              TextSpan(text: label),
              const TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.danger),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Ink(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 16,
                  color: AppColors.brandBlue,
                ),
                const SizedBox(width: 8),
                Text(
                  value,
                  style: AppTypography.bodyStyle(color: AppColors.brandBlack),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.message,
    required this.color,
    required this.icon,
  });

  final String message;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.brandBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodyStyle(
                color: AppColors.brandBlue,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportResultCard extends StatelessWidget {
  const _ReportResultCard({
    required this.moduleName,
    required this.item,
  });

  final String moduleName;
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final module = ReportModuleConstants.byModuleName(moduleName);
    final title = module?.name ?? moduleName;
    final dateRaw =
        item['creatdDate'] ?? item['issuedDate'] ?? item['date'];
    final date = dateRaw == null
        ? '-'
        : DateFormat('MM/dd/yy').format(
            DateTime.tryParse(dateRaw.toString()) ?? DateTime.now(),
          );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.cardTitleStyle(
                    color: AppColors.brandBlue,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.softYellow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '#${item['id'] ?? '-'}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _line(Icons.calendar_today_outlined, date),
          if (item['location'] != null)
            _line(Icons.location_on_outlined, item['location'].toString()),
          if (item['projectName'] != null)
            _line(Icons.business_outlined, item['projectName'].toString()),
          if (item['assignUserName'] != null ||
              item['assignToName'] != null)
            _line(
              Icons.person_outline,
              'Initiated for: ${item['assignUserName'] ?? item['assignToName']}',
            ),
          if (item['issuedUserName'] != null ||
              item['issuedName'] != null ||
              item['assuedUserName'] != null ||
              item['seName'] != null)
            _line(
              Icons.verified_user_outlined,
              'Initiated by: ${item['issuedUserName'] ?? item['issuedName'] ?? item['assuedUserName'] ?? item['seName']}',
            ),
          if (item['status'] != null || item['isRead'] != null)
            _line(
              Icons.flag_outlined,
              'Status: ${_statusLabel(item)}',
            ),
        ],
      ),
    );
  }

  Widget _line(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.brandBlue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyStyle(color: AppColors.brandBlack),
            ),
          ),
        ],
      ),
    );
  }

  String _statusLabel(Map<String, dynamic> item) {
    if (item['status'] != null) return item['status'].toString();
    final read = item['isRead'];
    if (read == 1 || read == true || read?.toString() == '1') return 'Read';
    if (read == 0 || read == false || read?.toString() == '0') {
      return 'Not Read';
    }
    return '-';
  }
}
