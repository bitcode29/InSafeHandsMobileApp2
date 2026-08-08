import 'package:flutter/material.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/role_access_provider.dart';
import 'package:insafehands/widgets/access_denied_panel.dart';
import 'package:provider/provider.dart';

/// Shows [child] when the user has [action] access; otherwise Access Denied.
///
/// When [anyOf] is set, access is allowed if any listed action is granted
/// (still shows [action] in the denied title).
class RoleAccessGate extends StatelessWidget {
  const RoleAccessGate({
    super.key,
    required this.kind,
    required this.action,
    required this.child,
    this.anyOf,
    this.loadingPlaceholder,
  });

  final ModuleKind kind;
  final RoleAccessAction action;
  final List<RoleAccessAction>? anyOf;
  final Widget child;
  final Widget? loadingPlaceholder;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<RoleAccessProvider>();

    if (!access.loaded || access.loading) {
      return loadingPlaceholder ??
          const Center(child: CircularProgressIndicator());
    }

    final checks = anyOf ?? [action];
    final allowed = checks.any((a) => _allowed(access, a));

    if (allowed) return child;

    return AccessDeniedPanel(
      accessTitle: access.deniedTitle(kind: kind, action: action),
      categoryHint: kind.accessCategory,
    );
  }

  bool _allowed(RoleAccessProvider access, RoleAccessAction action) {
    return switch (action) {
      RoleAccessAction.view => access.canView(kind),
      RoleAccessAction.create => access.canCreate(kind),
      RoleAccessAction.edit => access.canEdit(kind),
      RoleAccessAction.delete => access.canDelete(kind),
      RoleAccessAction.approveReject ||
      RoleAccessAction.approveRejectClosure ||
      RoleAccessAction.approveRejectCompact =>
        access.canApprove(kind),
    };
  }
}
