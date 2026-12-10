int _int(dynamic v) => (v is num) ? v.toInt() : int.tryParse('$v') ?? 0;

double _num(dynamic v) =>
    (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0.0;

class Holding {
  Holding({
    required this.symbol,
    required this.qty,
    required this.avgPrice,
    required this.cost,
    this.manual = false,
  });

  final String symbol;
  final int qty;
  final double avgPrice;
  final double cost;

  /// Shown from your app entries (the bot does not hold it).
  final bool manual;

  factory Holding.fromJson(Map<String, dynamic> j) => Holding(
    symbol: '${j['symbol']}',
    qty: _int(j['qty']),
    avgPrice: _num(j['avg_price']),
    cost: _num(j['cost']),
    manual: j['source'] == 'app',
  );
}

class OpeningHolding {
  const OpeningHolding({
    required this.symbol,
    required this.qty,
    required this.avgPrice,
  });

  final String symbol;
  final int qty;
  final double avgPrice;

  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'qty': qty,
    'avg_price': avgPrice,
  };
}

class Collateral {
  Collateral({
    required this.checkedAt,
    required this.fresh,
    required this.collateral,
    required this.cash,
    required this.pendingCount,
    required this.required,
    required this.depositNeeded,
    required this.unitsPerBuy,
  });

  final String? checkedAt;
  final bool fresh;
  final double? collateral;
  final double cash;
  final int pendingCount;
  final double required;
  final double? depositNeeded;
  final int unitsPerBuy;

  factory Collateral.fromJson(Map<String, dynamic> j) => Collateral(
    checkedAt: j['checked_at'] as String?,
    fresh: j['fresh'] == true,
    collateral: j['collateral'] == null ? null : _num(j['collateral']),
    cash: _num(j['cash']),
    pendingCount: (j['pending_buys'] as List?)?.length ?? 0,
    required: _num(j['required']),
    depositNeeded: j['deposit_needed'] == null
        ? null
        : _num(j['deposit_needed']),
    unitsPerBuy: _int(j['units_per_buy']),
  );
}

class Mismatch {
  const Mismatch({
    required this.symbol,
    required this.appQty,
    required this.botQty,
  });

  final String symbol;
  final int appQty;
  final int botQty;

  factory Mismatch.fromJson(Map<String, dynamic> j) => Mismatch(
    symbol: '${j['symbol']}',
    appQty: _int(j['app_qty']),
    botQty: _int(j['bot_qty']),
  );
}

class Portfolio {
  Portfolio({
    required this.configured,
    required this.cash,
    required this.total,
    required this.realizedPnl,
    required this.investedCost,
    required this.holdings,
    required this.collateral,
    required this.mismatches,
    required this.stateUpdatedAt,
  });

  final bool configured;
  final double cash;
  final double total;
  final double realizedPnl;
  final double investedCost;
  final List<Holding> holdings;
  final Collateral collateral;
  final List<Mismatch> mismatches;
  final String? stateUpdatedAt;

  factory Portfolio.fromJson(Map<String, dynamic> j) => Portfolio(
    configured: j['configured'] == true,
    cash: _num(j['cash']),
    total: _num(j['total']),
    realizedPnl: _num(j['realized_pnl']),
    investedCost: _num(j['invested_cost']),
    holdings: ((j['holdings'] as List?) ?? [])
        .map((e) => Holding.fromJson(e as Map<String, dynamic>))
        .toList(),
    collateral: Collateral.fromJson(j['collateral'] as Map<String, dynamic>),
    mismatches: ((j['bot_mismatches'] as List?) ?? [])
        .map((e) => Mismatch.fromJson(e as Map<String, dynamic>))
        .toList(),
    stateUpdatedAt: j['state_updated_at'] as String?,
  );
}

class TradeEvent {
  TradeEvent({
    required this.ts,
    required this.symbol,
    required this.side,
    required this.qty,
    required this.price,
    required this.status,
    required this.source,
    required this.applied,
    this.pnl,
  });

  final String ts;
  final String symbol;
  final String side;
  final int qty;
  final double price;
  final String status;
  final String source;
  final bool applied;
  final double? pnl;

  bool get isBuy => side.toLowerCase() == 'buy';
  bool get isManual => source == 'manual';

  factory TradeEvent.fromJson(Map<String, dynamic> j) => TradeEvent(
    ts: '${j['ts'] ?? ''}',
    symbol: '${j['symbol']}',
    side: '${j['side']}',
    qty: _int(j['qty']),
    price: _num(j['price']),
    status: '${j['status']}',
    source: '${j['source'] ?? 'bot'}',
    applied: j['applied'] == true,
    pnl: j['pnl'] == null ? null : _num(j['pnl']),
  );
}

class AppAlert {
  AppAlert({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.read,
  });

  final int id;
  final String kind;
  final String title;
  final String body;
  final String createdAt;
  final bool read;

  factory AppAlert.fromJson(Map<String, dynamic> j) => AppAlert(
    id: _int(j['id']),
    kind: '${j['kind']}',
    title: '${j['title']}',
    body: '${j['body']}',
    createdAt: '${j['created_at']}',
    read: j['read'] == true,
  );
}

/// A real TMS order placed from the app; the bot runs it 12:10-14:55.
class AppOrder {
  AppOrder({
    required this.id,
    required this.createdAt,
    required this.side,
    required this.symbol,
    required this.qty,
    required this.status,
    required this.filledQty,
    this.price,
    this.reason,
    this.finishedAt,
  });

  final int id;
  final String createdAt;
  final String side;
  final String symbol;
  final int qty;

  /// queued, claimed, filled, partial, failed, cancelled, expired, unknown
  final String status;
  final int filledQty;
  final double? price;
  final String? reason;
  final String? finishedAt;

  bool get isBuy => side == 'buy';
  bool get canCancel => status == 'queued';

  factory AppOrder.fromJson(Map<String, dynamic> j) => AppOrder(
    id: _int(j['id']),
    createdAt: '${j['created_at'] ?? ''}',
    side: '${j['side']}',
    symbol: '${j['symbol']}',
    qty: _int(j['qty']),
    status: '${j['status']}',
    filledQty: _int(j['filled_qty']),
    price: j['price'] == null ? null : _num(j['price']),
    reason: (j['reason'] == null || '${j['reason']}'.isEmpty)
        ? null
        : '${j['reason']}',
    finishedAt: j['finished_at'] as String?,
  );
}

/// The two stock lists the bot reads at its 11:10 session.
class Watchlists {
  Watchlists({required this.priority, required this.buyFirst});

  /// One of these is bought per day when it has a BUY signal.
  final List<String> priority;

  /// Bought once at 11:10 even without a BUY signal; skipped while held.
  final List<String> buyFirst;

  factory Watchlists.fromJson(Map<String, dynamic> j) => Watchlists(
    priority: [for (final s in (j['priority'] as List? ?? [])) '$s'],
    buyFirst: [for (final s in (j['buy_first'] as List? ?? [])) '$s'],
  );
}

/// A stock the bot will not buy today, and why.
class BlockedStock {
  BlockedStock({required this.symbol, required this.detail});

  final String symbol;
  final String detail;
}

/// Stocks the bot skips for Signal and Priority buys.
class BlockedStocks {
  BlockedStocks({required this.lockin, required this.sentiment});

  final List<BlockedStock> lockin;
  final List<BlockedStock> sentiment;

  factory BlockedStocks.fromJson(Map<String, dynamic> j) => BlockedStocks(
    lockin: [
      for (final r in (j['lockin'] as List? ?? []).cast<Map<String, dynamic>>())
        BlockedStock(
          symbol: '${r['symbol']}',
          detail: 'Lock-in ends ${r['lock_end']}, blocked until ${r['until']}',
        ),
    ],
    sentiment: [
      for (final r
          in (j['sentiment'] as List? ?? []).cast<Map<String, dynamic>>())
        BlockedStock(
          symbol: '${r['symbol']}',
          detail: 'Score ${r['score']} from ${r['articles']} article(s)',
        ),
    ],
  );
}

String? _strOrNull(dynamic v) => (v == null || '$v'.isEmpty) ? null : '$v';

/// One account's standing on one issue.
class IpoAccountStatus {
  IpoAccountStatus({
    required this.label,
    required this.status,
    required this.detail,
    this.rightQty,
  });

  final String label;

  /// eligible, not_eligible, applied, in_process, error, other
  final String status;
  final String detail;
  final int? rightQty;

  bool get eligible => status == 'eligible';

  factory IpoAccountStatus.fromJson(Map<String, dynamic> j) => IpoAccountStatus(
    label: '${j['label']}',
    status: '${j['status']}',
    detail: '${j['detail'] ?? ''}',
    rightQty: j['right_qty'] == null ? null : _int(j['right_qty']),
  );
}

class IpoIssue {
  IpoIssue({
    required this.companyShareId,
    required this.scrip,
    required this.company,
    required this.shareType,
    required this.shareGroup,
    required this.isRight,
    required this.closeDate,
    required this.accounts,
    this.reservation,
    this.closeAt,
  });

  final int companyShareId;
  final String scrip;
  final String company;
  final String shareType;
  final String shareGroup;
  final String? reservation;
  final bool isRight;
  final String closeDate;
  final String? closeAt;
  final List<IpoAccountStatus> accounts;

  factory IpoIssue.fromJson(Map<String, dynamic> j) => IpoIssue(
    companyShareId: _int(j['company_share_id']),
    scrip: '${j['scrip']}',
    company: '${j['company'] ?? ''}',
    shareType: '${j['share_type'] ?? ''}',
    shareGroup: '${j['share_group'] ?? ''}',
    reservation: _strOrNull(j['reservation']),
    isRight: j['is_right'] == true,
    closeDate: '${j['close_date'] ?? ''}',
    closeAt: _strOrNull(j['close_at']),
    accounts: ((j['accounts'] ?? []) as List)
        .map((e) => IpoAccountStatus.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class IpoSnapshot {
  IpoSnapshot({
    required this.issues,
    required this.accounts,
    required this.errors,
    this.checkedAt,
    this.receivedAt,
  });

  final List<IpoIssue> issues;
  final List<String> accounts;

  /// Accounts whose check failed: label -> reason.
  final Map<String, String> errors;
  final String? checkedAt;
  final String? receivedAt;

  factory IpoSnapshot.fromJson(Map<String, dynamic> j) => IpoSnapshot(
    issues: ((j['issues'] ?? []) as List)
        .map((e) => IpoIssue.fromJson(e as Map<String, dynamic>))
        .toList(),
    accounts: ((j['accounts'] ?? []) as List).map((e) => '$e').toList(),
    errors: {
      for (final e in ((j['errors'] ?? {}) as Map).entries)
        '${e.key}': '${e.value}',
    },
    checkedAt: _strOrNull(j['checked_at']),
    receivedAt: _strOrNull(j['received_at']),
  );
}

class IpoResult {
  IpoResult({required this.label, required this.status, required this.detail});

  final String label;

  /// applied, skipped, failed
  final String status;
  final String detail;

  factory IpoResult.fromJson(Map<String, dynamic> j) => IpoResult(
    label: '${j['label']}',
    status: '${j['status']}',
    detail: '${j['detail'] ?? ''}',
  );
}

class IpoApplication {
  IpoApplication({
    required this.id,
    required this.createdAt,
    required this.companyShareId,
    required this.scrip,
    required this.isRight,
    required this.accounts,
    required this.status,
    required this.results,
    this.kitta,
    this.closeAt,
    this.finishedAt,
  });

  final int id;
  final String createdAt;
  final int companyShareId;
  final String scrip;
  final bool isRight;
  final List<String> accounts;
  final int? kitta;
  final String? closeAt;

  /// queued, claimed, done, unknown, expired, cancelled
  final String status;
  final String? finishedAt;
  final List<IpoResult> results;

  bool get canCancel => status == 'queued';

  factory IpoApplication.fromJson(Map<String, dynamic> j) => IpoApplication(
    id: _int(j['id']),
    createdAt: '${j['created_at'] ?? ''}',
    companyShareId: _int(j['company_share_id']),
    scrip: '${j['scrip']}',
    isRight: j['is_right'] == true,
    accounts: ((j['accounts'] ?? []) as List).map((e) => '$e').toList(),
    kitta: j['kitta'] == null ? null : _int(j['kitta']),
    closeAt: _strOrNull(j['close_at']),
    status: '${j['status']}',
    finishedAt: _strOrNull(j['finished_at']),
    results: ((j['results'] ?? []) as List)
        .map((e) => IpoResult.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
