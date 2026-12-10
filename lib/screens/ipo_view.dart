import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../format.dart';
import '../models.dart';
import '../theme.dart';
import '../ui.dart';

String ipoTypeLabel(IpoIssue i) {
  if (i.isRight) return 'Right';
  if (i.shareGroup.contains('Mutual')) return 'Mutual fund';
  final r = i.reservation;
  if (r != null && r.isNotEmpty) return 'Reserved: $r';
  return i.shareType;
}

List<String> applyableLabels(IpoIssue i) => [
  for (final a in i.accounts)
    if (a.eligible) a.label,
];

String accountsSummary(IpoIssue i) =>
    '${applyableLabels(i).length} of ${i.accounts.length} accounts can apply';

String applyButtonLabel(int n) =>
    n == 1 ? 'Apply from 1 account' : 'Apply from $n accounts';

String statusLabel(String s) => switch (s) {
  'eligible' => 'eligible',
  'not_eligible' => 'not eligible',
  'applied' => 'already applied',
  'in_process' => 'in process',
  'error' => 'error',
  _ => s,
};

/// "2026-12-11T10:10:05" -> "10:10".
String _clock(String iso) {
  final t = iso.contains('T') ? iso.split('T').last : iso;
  return t.length >= 5 ? t.substring(0, 5) : t;
}

/// Status line under an account in the apply sheet.
String accountRowSubtitle(IpoIssue issue, IpoAccountStatus a) => [
  statusLabel(a.status),
  if (a.detail.isNotEmpty) a.detail,
  if (issue.isRight && a.rightQty != null) '${a.rightQty} units',
].join(' · ');

/// Null when [text] is a usable unit count.
String? unitsError(String text) {
  final n = int.tryParse(text.trim());
  if (n == null || n <= 0 || n > 100000) {
    return 'Units must be a whole number above 0';
  }
  return null;
}

void _snack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

typedef _Data = ({IpoSnapshot snapshot, List<IpoApplication> applications});

/// Open MeroShare issues, the apply sheet, and recent applications.
class IpoView extends StatefulWidget {
  const IpoView({super.key, required this.api, required this.refresh});

  final HubApi api;
  final ValueListenable<int> refresh;

  @override
  State<IpoView> createState() => _IpoViewState();
}

class _IpoViewState extends State<IpoView> {
  late Future<_Data> _future = _load();

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_reload);
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_reload);
    super.dispose();
  }

  Future<_Data> _load() async {
    final snapshot = widget.api.ipoIssues();
    final apps = widget.api.ipoApplications();
    return (snapshot: await snapshot, applications: await apps);
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _recheck() async {
    try {
      await widget.api.ipoRefresh();
      if (mounted) _snack(context, 'Checking… pull again in a minute');
    } catch (e) {
      if (mounted) _snack(context, '$e');
    }
    _reload();
    await _future.catchError(
      (_) => (
        snapshot: IpoSnapshot(issues: [], accounts: [], errors: {}),
        applications: <IpoApplication>[],
      ),
    );
  }

  Future<void> _cancel(IpoApplication a) async {
    try {
      await widget.api.cancelIpoApplication(a.id);
    } catch (e) {
      if (mounted) _snack(context, '$e');
    }
    _reload();
  }

  void _openApply(IpoIssue issue) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: T.surface,
      builder: (_) => _ApplySheet(
        api: widget.api,
        issue: issue,
        onQueued: () {
          _reload();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _recheck,
      color: T.accent,
      backgroundColor: T.surface,
      child: FutureBuilder<_Data>(
        future: _future,
        builder: (context, snap) {
          final data = snap.data;
          final loading = snap.connectionState != ConnectionState.done;
          return ListView(
            padding: pagePad,
            children: [
              PageHead(
                'IPO',
                lede: data?.snapshot.checkedAt == null
                    ? 'Open share issues for your MeroShare accounts.'
                    : 'Checked at ${_clock(data!.snapshot.checkedAt!)}',
                trailing: LinkButton('Refresh', onPressed: _recheck),
              ),
              if (loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else if (snap.hasError)
                Text(
                  '${snap.error}',
                  style: T.sans(color: T.down, height: 24 / 13),
                )
              else ...[
                for (final e in data!.snapshot.errors.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      "Couldn't check ${e.key}: ${e.value}",
                      style: T.sans(color: T.warn, height: 20 / 13),
                    ),
                  ),
                SectionLabel(
                  'Open issues',
                  first: true,
                  trailing: Text(
                    '${data.snapshot.issues.length}',
                    style: T.mono(size: 11, color: T.faint),
                  ),
                ),
                if (data.snapshot.issues.isEmpty)
                  Text('No open issues.', style: T.sans(color: T.muted)),
                for (final i in data.snapshot.issues)
                  _IssueCard(
                    issue: i,
                    checkedAt: data.snapshot.checkedAt,
                    onApply: () => _openApply(i),
                  ),
                SectionLabel(
                  'Recent applications',
                  trailing: Text(
                    '${data.applications.length}',
                    style: T.mono(size: 11, color: T.faint),
                  ),
                ),
                if (data.applications.isEmpty)
                  Text('Nothing yet.', style: T.sans(color: T.muted)),
                for (final a in data.applications)
                  _ApplicationRow(
                    a,
                    onCancel: a.canCancel ? () => _cancel(a) : null,
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _IssueCard extends StatelessWidget {
  const _IssueCard({
    required this.issue,
    required this.checkedAt,
    required this.onApply,
  });

  final IpoIssue issue;
  final String? checkedAt;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final can = applyableLabels(issue).isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: T.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: issue.scrip,
                        style: T.sans(
                          weight: FontWeight.w600,
                          color: T.textStrong,
                        ),
                      ),
                      TextSpan(
                        text: '   ${ipoTypeLabel(issue)}',
                        style: T.sans(size: 12, color: T.accent),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  issue.company,
                  style: T.sans(size: 12, color: T.muted, height: 16 / 12),
                ),
                const SizedBox(height: 4),
                Text(
                  'closes ${issue.closeDate}',
                  style: T.mono(size: 11, color: T.faint),
                ),
                const SizedBox(height: 4),
                Text(
                  accountsSummary(issue),
                  style: T.sans(size: 12, color: T.text),
                ),
                if (checkedAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Checked at ${_clock(checkedAt!)}',
                    style: T.mono(size: 11, color: T.faint),
                  ),
                ],
              ],
            ),
          ),
          FilledButton(
            onPressed: can ? onApply : null,
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }
}

class _ApplySheet extends StatefulWidget {
  const _ApplySheet({
    required this.api,
    required this.issue,
    required this.onQueued,
  });

  final HubApi api;
  final IpoIssue issue;
  final VoidCallback onQueued;

  @override
  State<_ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<_ApplySheet> {
  final _units = TextEditingController(text: '10');
  late final Set<String> _picked = {...applyableLabels(widget.issue)};
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _units.dispose();
    super.dispose();
  }

  List<String> get _all => applyableLabels(widget.issue);

  Future<void> _apply() async {
    final issue = widget.issue;
    final n = _picked.length;
    int? kitta;
    if (!issue.isRight) {
      final err = unitsError(_units.text);
      if (err != null) {
        setState(() => _error = err);
        return;
      }
      kitta = int.parse(_units.text.trim());
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Apply for ${issue.scrip} from $n account${n == 1 ? '' : 's'}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await widget.api.applyIpo(
        companyShareId: issue.companyShareId,
        // Keep the account order of the issue.
        accounts: [
          for (final l in _all)
            if (_picked.contains(l)) l,
        ],
        kitta: kitta,
      );
      widget.onQueued();
      nav.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Application queued.')),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final issue = widget.issue;
    final allPicked = _picked.length == _all.length && _all.isNotEmpty;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Apply for ${issue.scrip}',
                style: T.sans(
                  size: T.fsLg,
                  weight: FontWeight.w600,
                  color: T.textStrong,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${issue.company} · ${ipoTypeLabel(issue)}',
                style: T.sans(size: 12, color: T.muted),
              ),
              const SizedBox(height: 12),
              if (!issue.isRight)
                TextField(
                  controller: _units,
                  keyboardType: TextInputType.number,
                  style: T.mono(size: T.fsSm, color: T.textStrong),
                  decoration: const InputDecoration(labelText: 'Units'),
                  onChanged: (_) => setState(() => _error = null),
                ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Select all'),
                value: allPicked,
                onChanged: _saving
                    ? null
                    : (v) => setState(() {
                        _error = null;
                        _picked
                          ..clear()
                          ..addAll(v == true ? _all : const <String>[]);
                      }),
              ),
              for (final a in issue.accounts)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(a.label),
                  subtitle: Text(
                    accountRowSubtitle(issue, a),
                    style: T.sans(size: 12, color: T.muted),
                  ),
                  value: _picked.contains(a.label),
                  onChanged: (!a.eligible || _saving)
                      ? null
                      : (v) => setState(() {
                          _error = null;
                          v == true
                              ? _picked.add(a.label)
                              : _picked.remove(a.label);
                        }),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    style: T.sans(color: T.down, height: 20 / 13),
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: (_picked.isEmpty || _saving) ? null : _apply,
                child: _saving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(applyButtonLabel(_picked.length)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApplicationRow extends StatelessWidget {
  const _ApplicationRow(this.a, {this.onCancel});

  final IpoApplication a;
  final VoidCallback? onCancel;

  static const _tags = {
    'queued': ('QUEUED', T.muted),
    'claimed': ('RUNNING', T.accent),
    'done': ('DONE', T.up),
    'unknown': ('CHECK MEROSHARE', T.warn),
    'expired': ('EXPIRED', T.faint),
    'cancelled': ('CANCELLED', T.faint),
  };

  static const _resultColors = {
    'applied': T.up,
    'skipped': T.muted,
    'failed': T.down,
  };

  @override
  Widget build(BuildContext context) {
    final (tag, color) = _tags[a.status] ?? (a.status.toUpperCase(), T.muted);
    final units = a.kitta == null ? '' : '   ${a.kitta} units';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: T.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: a.scrip,
                        style: T.sans(
                          weight: FontWeight.w600,
                          color: T.textStrong,
                        ),
                      ),
                      TextSpan(text: units, style: T.mono(color: T.muted)),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                if (a.results.isEmpty)
                  Text(
                    a.accounts.join(', '),
                    style: T.sans(size: 12, color: T.muted, height: 16 / 12),
                  ),
                for (final r in a.results)
                  Text(
                    r.detail.isEmpty
                        ? '${r.label}: ${r.status}'
                        : '${r.label}: ${r.status} · ${r.detail}',
                    style: T.sans(
                      size: 12,
                      color: _resultColors[r.status] ?? T.muted,
                      height: 16 / 12,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  shortTime(a.finishedAt ?? a.createdAt),
                  style: T.mono(size: 11, color: T.faint),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                tag,
                style: T.sans(
                  size: T.fsXs,
                  weight: FontWeight.w600,
                  letterSpacing: .04 * 11,
                  color: color,
                ),
              ),
              if (onCancel != null) LinkButton('Cancel', onPressed: onCancel),
            ],
          ),
        ],
      ),
    );
  }
}
