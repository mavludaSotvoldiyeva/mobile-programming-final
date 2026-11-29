# Models

## Responsibility
Represent apartment data independently of Flutter widgets. Monetary values in
the new repayment and balance models use integer whole UZS.

## Files
- `group.dart`: existing Group and ActivityLogItem models and JSON conversion.
- `expense.dart`: existing Expense model, categories and JSON conversion.
- `roommate.dart`: existing Roommate model and JSON conversion.
- `repayment.dart`: validated external-payment records with JSON conversion,
  plus a read-only BalanceSummary for the balance overview.

## Main logic / flow
A Repayment records who paid whom, the amount, date and optional method note.
Its constructor rejects invalid IDs, self-payments and non-positive amounts.
JSON decoding rejects fractional amounts instead of silently rounding them.
Group membership and outstanding-debt validation belong to the future state layer.

BalanceSummary receives totals from the future ledger calculation layer. Its net
balance is `paid - share + repayments sent - repayments received`: positive means
money to receive, negative means money to pay. Never persist this as a separate
editable balance. Equal-share allocation, deterministic remainder handling and
pairwise debts are later milestones; this model does not calculate those yet.

## Dependencies
These models use Dart only. Screens and tests currently consume them. Future
Riverpod providers and storage services will calculate summaries and save/load
records. The initial overview consumes supplied summaries; it has no storage.
