import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/models/menu_item.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/providers/notification_provider.dart';
import 'package:provider/provider.dart';

/// Home shell — modern drawer + bottom tabs, Auth0App colors.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.child});

  final Widget child;

  static const _footerRoutes = [
    '/home/dashboard',
    '/home/checklist',
    '/home/incident',
    '/home/inspections',
  ];

  static const _checklistModules = [
    ModuleKind.suggestion,
    ModuleKind.toolboxTalk,
    ModuleKind.workPermit,
    ModuleKind.walkAndTalk,
    ModuleKind.fieldService,
    ModuleKind.safetyImprovement,
  ];

  ModuleKind? _moduleHubAt(String location) {
    for (final kind in _checklistModules) {
      if (location == kind.listRoute) return kind;
    }
    return null;
  }

  int _footerIndex(String location) {
    if (location.startsWith('/home/incident') ||
        location.contains('near-miss')) {
      return 2;
    }
    if (location.startsWith('/home/inspections')) {
      return 3;
    }
    if (location.startsWith('/home/checklist') ||
        location.contains('suggestion') ||
        location.contains('toolbox') ||
        location.contains('work-permit') ||
        location.contains('walk-and-talk') ||
        location.contains('field-service') ||
        location.contains('safety-improvement')) {
      return 1;
    }
    return 0;
  }

  String? _appBarTitle(String location) {
    if (location.startsWith('/home/checklist')) return 'Checklist';
    if (location.startsWith('/home/notifications')) return 'Notifications';
    if (location.startsWith('/home/dashboard')) return 'Task Summary';
    if (location.startsWith('/home/incident')) return 'Incident Report';
    if (location.startsWith('/home/inspections')) return 'EHS Inspection';
    if (location.contains('suggestion')) return 'EHS Suggestion';
    if (location.contains('toolbox')) return 'Toolbox Talk';
    if (location.contains('work-permit')) return 'Work Permit';
    if (location.contains('walk-and-talk')) return 'Walk & Talk';
    if (location.contains('field-service')) return 'Field Service Employees';
    if (location.contains('safety-improvement')) {
      return 'Safety Improvement Slip';
    }
    if (location.startsWith('/home/profile')) return 'Profile';
    if (location.startsWith('/home/reports')) return 'Reports';
    return null;
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.brandBlue.withValues(alpha: 0.45),
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.brandYellow,
                  Color(0xFFFFF8E8),
                ],
                stops: [0, 0.38],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.brandBlue.withValues(alpha: 0.22),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.9),
                      border: Border.all(
                        color: AppColors.brandBlue.withValues(alpha: 0.12),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.brandBlue.withValues(alpha: 0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      size: 34,
                      color: AppColors.brandBlue,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Log out?',
                    textAlign: TextAlign.center,
                    style: AppTypography.sectionTitleStyle(
                      color: AppColors.brandBlue,
                    ).copyWith(fontWeight: FontWeight.w800, fontSize: 22),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You will be signed out of InSafeHands on this device.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.brandBlack.withValues(alpha: 0.72),
                      height: 1.4,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context, false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.brandBlue,
                            side: BorderSide(
                              color: AppColors.brandBlue.withValues(alpha: 0.35),
                              width: 1.5,
                            ),
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandBlue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Log out',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await context.read<AuthProvider>().logout();
      if (context.mounted) context.go('/sign-in');
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final user = context.watch<AuthProvider>().user;
    final unreadCount = context.watch<NotificationProvider>().unreadCount;
    final footerIndex = _footerIndex(location);
    final title = _appBarTitle(location);
    final hubModule = _moduleHubAt(location);

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: title == null
            ? null
            : Text(
                title,
                style: AppTypography.pageTitleStyle(
                  color: AppColors.brandBlack,
                ),
              ),
        leading: hubModule != null
            ? IconButton(
                tooltip: 'Back to list',
                onPressed: () => context.go(hubModule.postSaveRoute),
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : Builder(
                builder: (context) => IconButton(
                  tooltip: 'Menu',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  icon: const Icon(Icons.menu_rounded),
                ),
              ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              color: Colors.white.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              child: IconButton(
                tooltip: 'Notifications',
                onPressed: () => context.go('/home/notifications'),
                icon: Badge(
                  isLabelVisible: unreadCount > 0,
                  backgroundColor: Colors.red,
                  label: Text(
                    unreadCount > 99 ? '99+' : '$unreadCount',
                    style: const TextStyle(fontSize: 10, color: Colors.white),
                  ),
                  child: const Icon(Icons.notifications_none_rounded),
                ),
              ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                decoration: const BoxDecoration(
                  color: AppColors.brandYellow,
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.brandBlue, width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 34,
                        backgroundColor: Colors.white,
                        backgroundImage: user?.profilePic.isNotEmpty == true
                            ? NetworkImage(user!.profilePic)
                            : null,
                        child: user?.profilePic.isNotEmpty == true
                            ? null
                            : Text(
                                (user?.firstName.isNotEmpty == true
                                        ? user!.firstName[0]
                                        : 'U')
                                    .toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.brandBlue,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user?.fullName ?? 'User',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: AppColors.brandBlue,
                      ),
                    ),
                    if (user?.designation.isNotEmpty == true)
                      Text(
                        user!.designation,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.brandBlue.withValues(alpha: 0.8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      AppConfig.versionLabel,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.brandBlue.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    ...sideMenuItems.map(
                      (item) => _DrawerTile(
                        icon: item.icon,
                        label: item.name,
                        selected: location.startsWith(item.route),
                        onTap: () {
                          Navigator.pop(context);
                          context.go(item.route);
                        },
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: Divider(height: 1),
                    ),
                    _DrawerTile(
                      icon: Icons.folder_zip_outlined,
                      label: 'Reports',
                      selected: location.startsWith('/home/reports'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go('/home/reports');
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.person_outline_rounded,
                      label: 'Profile',
                      selected: location.startsWith('/home/profile'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go('/home/profile');
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.notifications_none_rounded,
                      label: 'Notification',
                      selected: location.startsWith('/home/notifications'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go('/home/notifications');
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.logout_rounded,
                      label: 'Logout',
                      selected: false,
                      accent: AppColors.linkBlue,
                      onTap: () {
                        Navigator.pop(context);
                        _confirmLogout(context);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.brandYellow,
          boxShadow: [
            BoxShadow(
              color: AppColors.brandBlue.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Home',
                  selected: footerIndex == 0,
                  onTap: () => context.go(_footerRoutes[0]),
                ),
                _NavItem(
                  icon: Icons.fact_check_outlined,
                  activeIcon: Icons.fact_check_rounded,
                  label: 'Checklist',
                  selected: footerIndex == 1,
                  onTap: () => context.go(_footerRoutes[1]),
                ),
                _NavItem(
                  icon: Icons.warning_amber_outlined,
                  activeIcon: Icons.warning_amber_rounded,
                  label: 'Incident',
                  selected: footerIndex == 2,
                  onTap: () => context.go(_footerRoutes[2]),
                ),
                _NavItem(
                  icon: Icons.visibility_outlined,
                  activeIcon: Icons.visibility_rounded,
                  label: 'Inspection',
                  selected: footerIndex == 3,
                  onTap: () => context.go(_footerRoutes[3]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppColors.brandBlue;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: ListTile(
        leading: Icon(icon, color: color, size: 22),
        title: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            fontSize: 14,
          ),
        ),
        selected: selected,
        selectedTileColor: AppColors.brandYellow.withValues(alpha: 0.45),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
        dense: true,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(alpha: 0.45)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? activeIcon : icon,
                color: AppColors.brandBlue,
                size: selected ? 24 : 22,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: AppColors.brandBlack,
                  fontSize: AppTypography.navLabel,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
