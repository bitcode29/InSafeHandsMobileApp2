/// Ported from MobileWeb CommonEnums.ts
enum MasterModule {
  dashboard('Dashboard'),
  toolBoxTalk('ToolBox Talk'),
  workPermit('Work Permit'),
  suggestion('Suggestion'),
  fieldServiceEmployee('Field Service Employee'),
  walkTalk('WalkTalk'),
  safetyImprovementSlip('Safety Improvment Slip'),
  nearMiss('NearMiss'),
  inspection('Inspection'),
  create('Create'),
  edit('Edit'),
  delete('Delete'),
  view('View'),
  checklist('Checklist'),
  incidentReport('Incident Report'),
  observation('Observation');

  const MasterModule(this.label);
  final String label;
}
