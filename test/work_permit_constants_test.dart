import 'package:flutter_test/flutter_test.dart';
import 'package:insafehands/models/work_permit_constants.dart';

void main() {
  test('includes all four MobileWeb work permit types', () {
    expect(WorkPermitConstants.permitTypes.length, 4);
    expect(
      WorkPermitConstants.permitTypes.map((p) => p.name),
      [
        'General work permit',
        'Electrical work permit',
        'Height work permit',
        'Hot work permit',
      ],
    );
  });

  test('picker order matches MobileWeb create-popup', () {
    expect(
      WorkPermitConstants.orderedPermitTypes.map((p) => p.name),
      [
        'Electrical work permit',
        'General work permit',
        'Height work permit',
        'Hot work permit',
      ],
    );
  });

  test('titleForId resolves permit names', () {
    expect(WorkPermitConstants.titleForId(2), 'Electrical work permit');
    expect(WorkPermitConstants.titleForId(4), 'Hot work permit');
  });
}
