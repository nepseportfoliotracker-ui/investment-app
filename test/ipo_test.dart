import 'package:flutter_test/flutter_test.dart';
import 'package:investment_app/models.dart';
import 'package:investment_app/screens/ipo_view.dart';

const snapshotJson = {
  'checked_at': '2026-12-11T10:10:05',
  'received_at': '2026-12-11T10:10:07',
  'accounts': ['Manish', 'Sita', 'Ram'],
  'errors': {'Ram': 'Login failed'},
  'issues': [
    {
      'company_share_id': 712,
      'scrip': 'ABC',
      'company': 'ABC Hydro Ltd.',
      'share_type': 'IPO',
      'share_group': 'Ordinary Shares',
      'sub_group': 'For General Public',
      'reservation': null,
      'is_right': false,
      'open_date': 'Dec 11, 2026 10:00:00 AM',
      'close_date': 'Dec 15, 2026 5:00:00 PM',
      'close_at': '2026-12-15T17:00:00',
      'accounts': [
        {'label': 'Manish', 'status': 'eligible', 'detail': '', 'right_qty': null},
        {'label': 'Sita', 'status': 'eligible', 'detail': '', 'right_qty': 25},
        {'label': 'Ram', 'status': 'applied', 'detail': 'Already applied'},
      ],
    },
  ],
};

const applicationJson = {
  'id': 4,
  'created_at': '2026-12-11T10:20:00',
  'company_share_id': 712,
  'scrip': 'ABC',
  'share_type': 'IPO',
  'is_right': false,
  'accounts': ['Manish', 'Sita'],
  'kitta': 10,
  'close_at': '2026-12-15T17:00:00',
  'status': 'queued',
  'claimed_at': null,
  'finished_at': null,
  'results': [
    {'label': 'Manish', 'status': 'applied', 'detail': ''},
  ],
};

IpoIssue issue({
  bool isRight = false,
  String group = 'Ordinary Shares',
  String? reservation,
  String type = 'IPO',
  List<String> statuses = const ['eligible'],
}) => IpoIssue.fromJson({
  ...(snapshotJson['issues'] as List).first as Map<String, dynamic>,
  'is_right': isRight,
  'share_group': group,
  'reservation': reservation,
  'share_type': type,
  'accounts': [
    for (var i = 0; i < statuses.length; i++)
      {'label': 'A$i', 'status': statuses[i], 'detail': ''},
  ],
});

void main() {
  test('snapshot parses issues, accounts, errors and timestamps', () {
    final s = IpoSnapshot.fromJson(snapshotJson);
    expect(s.checkedAt, '2026-12-11T10:10:05');
    expect(s.receivedAt, '2026-12-11T10:10:07');
    expect(s.accounts, ['Manish', 'Sita', 'Ram']);
    expect(s.errors, {'Ram': 'Login failed'});
    final i = s.issues.single;
    expect(i.companyShareId, 712);
    expect(i.scrip, 'ABC');
    expect(i.company, 'ABC Hydro Ltd.');
    expect(i.isRight, false);
    expect(i.reservation, isNull);
    expect(i.closeAt, '2026-12-15T17:00:00');
    expect(i.accounts.map((a) => a.status), ['eligible', 'eligible', 'applied']);
    expect(i.accounts[1].rightQty, 25);
    expect(i.accounts[0].rightQty, isNull);
  });

  test('empty default snapshot parses', () {
    final s = IpoSnapshot.fromJson({
      'issues': [],
      'accounts': [],
      'checked_at': null,
      'errors': {},
    });
    expect(s.issues, isEmpty);
    expect(s.checkedAt, isNull);
    expect(s.errors, isEmpty);
  });

  test('snapshot without errors key has none', () {
    final j = {...snapshotJson}..remove('errors');
    expect(IpoSnapshot.fromJson(j).errors, isEmpty);
  });

  test('application parses with results', () {
    final a = IpoApplication.fromJson(applicationJson);
    expect(a.id, 4);
    expect(a.scrip, 'ABC');
    expect(a.accounts, ['Manish', 'Sita']);
    expect(a.kitta, 10);
    expect(a.status, 'queued');
    expect(a.canCancel, true);
    expect(a.results.single.label, 'Manish');
    expect(a.results.single.status, 'applied');
    expect(IpoApplication.fromJson({...applicationJson, 'status': 'done'}).canCancel,
        false);
  });

  test('ipoTypeLabel', () {
    expect(ipoTypeLabel(issue(isRight: true)), 'Right');
    expect(ipoTypeLabel(issue(group: 'Mutual Fund')), 'Mutual fund');
    expect(ipoTypeLabel(issue(reservation: 'Foreign Employment')),
        'Reserved: Foreign Employment');
    expect(ipoTypeLabel(issue(reservation: '')), 'IPO');
    expect(ipoTypeLabel(issue()), 'IPO');
  });

  test('applyableLabels and accountsSummary', () {
    final i = issue(statuses: ['eligible', 'applied', 'eligible']);
    expect(applyableLabels(i), ['A0', 'A2']);
    expect(accountsSummary(i), '2 of 3 accounts can apply');
  });

  test('applyButtonLabel', () {
    expect(applyButtonLabel(1), 'Apply from 1 account');
    expect(applyButtonLabel(3), 'Apply from 3 accounts');
  });

  test('statusLabel', () {
    expect(statusLabel('eligible'), 'eligible');
    expect(statusLabel('not_eligible'), 'not eligible');
    expect(statusLabel('applied'), 'already applied');
    expect(statusLabel('in_process'), 'in process');
    expect(statusLabel('error'), 'error');
    expect(statusLabel('other'), 'other');
  });

  test('unitsError', () {
    const msg = 'Units must be a whole number above 0';
    expect(unitsError('10'), isNull);
    expect(unitsError(' 100000 '), isNull);
    expect(unitsError('100001'), msg);
    expect(unitsError('0'), msg);
    expect(unitsError('-5'), msg);
    expect(unitsError('1.5'), msg);
    expect(unitsError(''), msg);
  });

  test('accountRowSubtitle shows right-share units only for rights', () {
    final base = (snapshotJson['issues'] as List).first as Map<String, dynamic>;
    final right = IpoIssue.fromJson({...base, 'is_right': true});
    expect(accountRowSubtitle(right, right.accounts[1]), 'eligible · 25 units');
    expect(accountRowSubtitle(right, right.accounts[0]), 'eligible');
    final ipo = IpoIssue.fromJson(base);
    expect(accountRowSubtitle(ipo, ipo.accounts[1]), 'eligible');
  });
}
