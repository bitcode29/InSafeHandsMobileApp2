import 'package:flutter/material.dart';
import 'package:insafehands/models/enums.dart';

class AppMenuItem {
  const AppMenuItem({
    required this.id,
    required this.name,
    required this.route,
    required this.icon,
    this.module,
    this.category,
  });

  final int id;
  final String name;
  final String route;
  final IconData icon;
  final MasterModule? module;
  final MasterModule? category;
}

/// Side drawer items from MobileWeb sideMenuLst.
const List<AppMenuItem> sideMenuItems = [
  AppMenuItem(
    id: 1,
    name: 'Home',
    route: '/home/dashboard',
    icon: Icons.grid_view_rounded,
    module: MasterModule.dashboard,
    category: MasterModule.dashboard,
  ),
  AppMenuItem(
    id: 2,
    name: 'Toolbox Talk',
    route: '/home/toolbox-talk',
    icon: Icons.handyman_outlined,
    module: MasterModule.toolBoxTalk,
    category: MasterModule.checklist,
  ),
  AppMenuItem(
    id: 3,
    name: 'Work Permit',
    route: '/home/work-permit',
    icon: Icons.assignment_outlined,
    module: MasterModule.workPermit,
    category: MasterModule.checklist,
  ),
  AppMenuItem(
    id: 4,
    name: 'Safety Improvement Slip',
    route: '/home/safety-improvement',
    icon: Icons.health_and_safety_outlined,
    module: MasterModule.safetyImprovementSlip,
    category: MasterModule.checklist,
  ),
  AppMenuItem(
    id: 5,
    name: 'Field Service Employees',
    route: '/home/field-service',
    icon: Icons.support_agent_outlined,
    module: MasterModule.fieldServiceEmployee,
    category: MasterModule.checklist,
  ),
  AppMenuItem(
    id: 6,
    name: 'Incident Report-NearMiss',
    route: '/home/incident',
    icon: Icons.car_crash_outlined,
    module: MasterModule.nearMiss,
    category: MasterModule.incidentReport,
  ),
  AppMenuItem(
    id: 7,
    name: 'EHS Inspection',
    route: '/home/inspections',
    icon: Icons.visibility_outlined,
    module: MasterModule.inspection,
    category: MasterModule.observation,
  ),
  AppMenuItem(
    id: 8,
    name: 'EHS Suggestion',
    route: '/home/suggestion',
    icon: Icons.lightbulb_outline_rounded,
    module: MasterModule.suggestion,
    category: MasterModule.checklist,
  ),
  AppMenuItem(
    id: 9,
    name: 'Walk & Talk',
    route: '/home/walk-and-talk',
    icon: Icons.record_voice_over_outlined,
    module: MasterModule.walkTalk,
    category: MasterModule.checklist,
  ),
];

/// Checklist tiles from MobileWeb checklistMenuLst.
const List<AppMenuItem> checklistMenuItems = [
  AppMenuItem(
    id: 1,
    name: 'Suggestion',
    route: '/home/suggestion',
    icon: Icons.lightbulb_outline_rounded,
  ),
  AppMenuItem(
    id: 2,
    name: 'Toolbox Talk',
    route: '/home/toolbox-talk',
    icon: Icons.handyman_outlined,
  ),
  AppMenuItem(
    id: 3,
    name: 'Work Permit',
    route: '/home/work-permit',
    icon: Icons.assignment_outlined,
  ),
  AppMenuItem(
    id: 4,
    name: 'Walk & Talk',
    route: '/home/walk-and-talk',
    icon: Icons.record_voice_over_outlined,
  ),
  AppMenuItem(
    id: 5,
    name: 'Field Service Employees',
    route: '/home/field-service',
    icon: Icons.support_agent_outlined,
  ),
  AppMenuItem(
    id: 6,
    name: 'Safety Improvement Slip',
    route: '/home/safety-improvement',
    icon: Icons.health_and_safety_outlined,
  ),
];
