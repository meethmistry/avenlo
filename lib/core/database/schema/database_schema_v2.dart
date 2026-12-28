/// Schema version 2: credit card limits and available credit.
///
/// Credit card balances remain fully derived in `v_wallet_balances`; only the
/// user-configured credit limit is stored on the wallet.
final List<String> schemaStatementsV2 = <String>[
  '''
  ALTER TABLE wallets
  ADD COLUMN credit_limit INTEGER NOT NULL DEFAULT 0
    CHECK (credit_limit >= 0)
  ''',
  'DROP VIEW v_wallet_balances',
  '''
  CREATE VIEW v_wallet_balances AS
  SELECT
    w.id AS wallet_id,
    w.name,
    w.type,
    w.currency_code,
    w.include_in_total,
    w.is_active,
    w.credit_limit,
    CASE WHEN w.type = 'credit_card' THEN 1 ELSE 0 END AS is_liability,
    CASE
      WHEN w.type <> 'credit_card' THEN
        w.opening_balance
        + COALESCE(tx.total_income, 0)
        - COALESCE(tx.total_expense, 0)
        + COALESCE(tr.total_incoming, 0)
        - COALESCE(tr.total_outgoing, 0)
      ELSE NULL
    END AS asset_balance,
    CASE
      WHEN w.type = 'credit_card' THEN
        w.opening_balance
        + COALESCE(tx.total_expense, 0)
        - COALESCE(tx.total_income, 0)
        + COALESCE(tr.total_outgoing, 0)
        - COALESCE(tr.total_incoming, 0)
      ELSE NULL
    END AS liability_balance,
    CASE
      WHEN w.type = 'credit_card' THEN
        w.credit_limit - (
          w.opening_balance
          + COALESCE(tx.total_expense, 0)
          - COALESCE(tx.total_income, 0)
          + COALESCE(tr.total_outgoing, 0)
          - COALESCE(tr.total_incoming, 0)
        )
      ELSE NULL
    END AS available_credit
  FROM wallets w
  LEFT JOIN (
    SELECT
      wallet_id,
      SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END) AS total_income,
      SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END) AS total_expense
    FROM transactions
    WHERE deleted_at IS NULL
    GROUP BY wallet_id
  ) tx ON tx.wallet_id = w.id
  LEFT JOIN (
    SELECT
      wallet_id,
      SUM(incoming) AS total_incoming,
      SUM(outgoing) AS total_outgoing
    FROM (
      SELECT to_wallet_id AS wallet_id, amount AS incoming, 0 AS outgoing
      FROM transfers
      WHERE deleted_at IS NULL
      UNION ALL
      SELECT from_wallet_id AS wallet_id, 0 AS incoming, amount AS outgoing
      FROM transfers
      WHERE deleted_at IS NULL
    )
    GROUP BY wallet_id
  ) tr ON tr.wallet_id = w.id
  WHERE w.deleted_at IS NULL
  ''',
];
