class ReportStatusOption {
  const ReportStatusOption({required this.id, required this.name});

  final String id;
  final String name;
}

class ReportModuleOption {
  const ReportModuleOption({
    required this.name,
    required this.moduleName,
    required this.statuses,
  });

  final String name;
  final String moduleName;
  final List<ReportStatusOption> statuses;
}

class ReportModuleConstants {
  ReportModuleConstants._();

  static const modules = [
    ReportModuleOption(
      name: 'Safety Improvement Slip',
      moduleName: 'SafetyImprovmentSlip',
      statuses: [
        ReportStatusOption(id: 'New', name: 'New'),
        ReportStatusOption(id: 'Pending', name: 'Pending'),
        ReportStatusOption(id: 'Approved', name: 'Approved'),
        ReportStatusOption(id: 'Rejected', name: 'Rejected'),
      ],
    ),
    ReportModuleOption(
      name: 'Inspection',
      moduleName: 'Inspection',
      statuses: [
        ReportStatusOption(id: 'New', name: 'New'),
        ReportStatusOption(id: 'Pending', name: 'Pending'),
        ReportStatusOption(id: 'Approved', name: 'Approved'),
        ReportStatusOption(id: 'Rejected', name: 'Rejected'),
      ],
    ),
    ReportModuleOption(
      name: 'Work Permit',
      moduleName: 'WorkPermit',
      statuses: [
        ReportStatusOption(id: '1', name: 'Initiate Phase I- Area Incharge - Pending'),
        ReportStatusOption(id: '2', name: 'Initiate Phase I- Area Incharge - Rejected'),
        ReportStatusOption(id: '3', name: 'Initiate Phase II- Ehs Incharge - Pending'),
        ReportStatusOption(id: '4', name: 'Initiate Phase II- Ehs Incharge - Rejected'),
        ReportStatusOption(id: '5', name: 'Closure Site Engineer - New'),
        ReportStatusOption(id: '6', name: 'Closure Ehs Incharge- Pending'),
        ReportStatusOption(id: '7', name: 'Closure Ehs Incharge- Approved'),
        ReportStatusOption(id: '8', name: 'Closure Ehs Incharge- Rejected'),
      ],
    ),
    ReportModuleOption(
      name: 'NearMiss',
      moduleName: 'NearMiss',
      statuses: [
        ReportStatusOption(id: '0', name: 'Pending'),
        ReportStatusOption(id: '1', name: 'Approved'),
        ReportStatusOption(id: '2', name: 'Rejected'),
      ],
    ),
    ReportModuleOption(
      name: 'ToolboxTalk',
      moduleName: 'ToolBoxTalk',
      statuses: [
        ReportStatusOption(id: '0', name: 'Not Read'),
        ReportStatusOption(id: '1', name: 'Read'),
      ],
    ),
    ReportModuleOption(
      name: 'Suggestion',
      moduleName: 'Suggestion',
      statuses: [
        ReportStatusOption(id: '0', name: 'Not Read'),
        ReportStatusOption(id: '1', name: 'Read'),
      ],
    ),
    ReportModuleOption(
      name: 'Walk & Talk',
      moduleName: 'WalkTalk',
      statuses: [
        ReportStatusOption(id: '0', name: 'Not Read'),
        ReportStatusOption(id: '1', name: 'Read'),
      ],
    ),
    ReportModuleOption(
      name: 'Field Service Employees',
      moduleName: 'FieldServiceEmployee',
      statuses: [
        ReportStatusOption(id: '0', name: 'New'),
        ReportStatusOption(id: '1', name: 'Pending'),
        ReportStatusOption(id: '2', name: 'Approved'),
        ReportStatusOption(id: '3', name: 'Rejected'),
      ],
    ),
  ];

  static ReportModuleOption? byModuleName(String? moduleName) {
    if (moduleName == null || moduleName.isEmpty) return null;
    for (final module in modules) {
      if (module.moduleName == moduleName) return module;
    }
    return null;
  }
}
