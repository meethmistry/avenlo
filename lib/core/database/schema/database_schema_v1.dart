import 'package:avenlo/core/database/validation/iso_currency_codes.dart';

/// Current SQLite schema version.
///
/// Until release, schema changes belong directly in this v1 schema.
const int databaseSchemaVersion = 1;

const String _uuidPattern = '????????-????-????-????-????????????';

String _uuidCheck(String column) =>
    "length($column) = 36 AND $column GLOB '$_uuidPattern'";

String _nonEmptyCheck(String column) => "length(trim($column)) > 0";

final String _currencyList = iso4217CurrencyCodes
    .map((code) => "'$code'")
    .join(', ');

String _currencyCheck(String column) => "$column IN ($_currencyList)";

/// SQLite on some Android devices is compiled without the JSON1 extension, so
/// `json_valid()` is not available there. Enforce the JSON container envelope
/// in SQLite (these columns store JSON objects/arrays written by `jsonEncode`)
/// while keeping schema creation portable across platforms.
String _jsonEnvelopeCheck(String column) =>
    "length(trim($column)) >= 2 AND ("
    "(substr(trim($column), 1, 1) = '{' AND substr(trim($column), -1, 1) = '}') "
    "OR (substr(trim($column), 1, 1) = '[' AND substr(trim($column), -1, 1) = ']')"
    ")";

String _nullableJsonCheck(String column) =>
    "$column IS NULL OR (${_jsonEnvelopeCheck(column)})";

/// Complete v1 schema, executed statement by statement inside a transaction.
///
/// SQLite cannot alter most constraints after the fact, so every table,
/// trigger, index and view is defined up front in this migration.
final List<String> schemaStatementsV1 = <String>[
  // ---------------------------------------------------------------------------
  // 1. wallets
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE wallets (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    name TEXT NOT NULL CHECK (${_nonEmptyCheck('name')}),
    type TEXT NOT NULL CHECK (type IN (
      'cash', 'bank', 'upi', 'credit_card', 'debit_card',
      'savings', 'investment', 'custom'
    )),
    opening_balance INTEGER NOT NULL DEFAULT 0
      CHECK (type = 'credit_card' OR opening_balance >= 0),
    currency_code TEXT NOT NULL CHECK (${_currencyCheck('currency_code')}),
    icon TEXT,
    color TEXT,
    description TEXT,
    credit_limit INTEGER NOT NULL DEFAULT 0 CHECK (credit_limit >= 0),
    include_in_total INTEGER NOT NULL DEFAULT 1
      CHECK (include_in_total IN (0, 1)),
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    deleted_at INTEGER
  )
  ''',

  // ---------------------------------------------------------------------------
  // 2. categories
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE categories (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    name TEXT NOT NULL CHECK (${_nonEmptyCheck('name')}),
    type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
    icon TEXT,
    color TEXT,
    description TEXT,
    parent_id TEXT REFERENCES categories(id) ON DELETE RESTRICT,
    is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    CHECK (parent_id IS NULL OR parent_id <> id),
    CHECK (parent_id IS NULL OR description IS NULL),
    CHECK (description IS NULL OR length(description) <= 60)
  )
  ''',

  // ---------------------------------------------------------------------------
  // 9. recurring_transactions (created before transactions because of FK)
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE recurring_transactions (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
    title TEXT NOT NULL CHECK (${_nonEmptyCheck('title')}),
    amount INTEGER NOT NULL CHECK (amount > 0),
    category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
    wallet_id TEXT NOT NULL REFERENCES wallets(id) ON DELETE RESTRICT,
    frequency TEXT NOT NULL CHECK (frequency IN (
      'daily', 'weekly', 'monthly', 'yearly'
    )),
    interval INTEGER NOT NULL CHECK (interval > 0),
    start_date INTEGER NOT NULL,
    end_date INTEGER,
    next_occurrence INTEGER NOT NULL,
    auto_create INTEGER NOT NULL DEFAULT 0 CHECK (auto_create IN (0, 1)),
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    CHECK (end_date IS NULL OR end_date > start_date),
    CHECK (next_occurrence >= start_date)
  )
  ''',

  // ---------------------------------------------------------------------------
  // 3. transactions
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE transactions (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
    title TEXT NOT NULL CHECK (${_nonEmptyCheck('title')}),
    amount INTEGER NOT NULL CHECK (amount > 0),
    currency_code TEXT NOT NULL CHECK (${_currencyCheck('currency_code')}),
    category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
    wallet_id TEXT NOT NULL REFERENCES wallets(id) ON DELETE RESTRICT,
    transaction_date INTEGER NOT NULL,
    description TEXT,
    notes TEXT,
    recurring_id TEXT REFERENCES recurring_transactions(id) ON DELETE SET NULL,
    is_cleared INTEGER NOT NULL DEFAULT 1 CHECK (is_cleared IN (0, 1)),
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    deleted_at INTEGER
  )
  ''',

  // ---------------------------------------------------------------------------
  // 4. transfers
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE transfers (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    from_wallet_id TEXT NOT NULL REFERENCES wallets(id) ON DELETE RESTRICT,
    to_wallet_id TEXT NOT NULL REFERENCES wallets(id) ON DELETE RESTRICT,
    amount INTEGER NOT NULL CHECK (amount > 0),
    currency_code TEXT NOT NULL CHECK (${_currencyCheck('currency_code')}),
    transfer_date INTEGER NOT NULL,
    note TEXT,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    deleted_at INTEGER,
    CHECK (from_wallet_id <> to_wallet_id)
  )
  ''',

  // ---------------------------------------------------------------------------
  // 5. budgets
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE budgets (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    name TEXT NOT NULL CHECK (${_nonEmptyCheck('name')}),
    amount INTEGER NOT NULL CHECK (amount > 0),
    currency_code TEXT NOT NULL CHECK (${_currencyCheck('currency_code')}),
    period_type TEXT NOT NULL CHECK (period_type IN (
      'weekly', 'monthly', 'yearly', 'custom'
    )),
    start_date INTEGER NOT NULL,
    end_date INTEGER,
    alert_percentage INTEGER NOT NULL DEFAULT 80
      CHECK (alert_percentage BETWEEN 1 AND 100),
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    CHECK (end_date IS NULL OR end_date > start_date),
    CHECK (period_type <> 'custom' OR end_date IS NOT NULL)
  )
  ''',

  // ---------------------------------------------------------------------------
  // 6. budget_categories
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE budget_categories (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    budget_id TEXT NOT NULL REFERENCES budgets(id) ON DELETE CASCADE,
    category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
    allocated_amount INTEGER
      CHECK (allocated_amount IS NULL OR allocated_amount > 0),
    created_at INTEGER NOT NULL,
    UNIQUE (budget_id, category_id)
  )
  ''',

  // ---------------------------------------------------------------------------
  // 7. savings_goals
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE savings_goals (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    name TEXT NOT NULL CHECK (${_nonEmptyCheck('name')}),
    target_amount INTEGER NOT NULL CHECK (target_amount > 0),
    currency_code TEXT NOT NULL CHECK (${_currencyCheck('currency_code')}),
    target_date INTEGER,
    description TEXT,
    icon TEXT,
    status TEXT NOT NULL CHECK (status IN (
      'active', 'completed', 'paused', 'cancelled'
    )),
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL
  )
  ''',

  // ---------------------------------------------------------------------------
  // 8. savings_contributions
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE savings_contributions (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    goal_id TEXT NOT NULL REFERENCES savings_goals(id) ON DELETE RESTRICT,
    wallet_id TEXT REFERENCES wallets(id) ON DELETE SET NULL,
    type TEXT NOT NULL CHECK (type IN ('contribution', 'withdrawal')),
    amount INTEGER NOT NULL CHECK (amount > 0),
    contribution_date INTEGER NOT NULL,
    note TEXT,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL
  )
  ''',

  // ---------------------------------------------------------------------------
  // 10. attachments
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE attachments (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    transaction_id TEXT NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
    file_name TEXT NOT NULL CHECK (${_nonEmptyCheck('file_name')}),
    file_path TEXT NOT NULL CHECK (${_nonEmptyCheck('file_path')}),
    mime_type TEXT NOT NULL CHECK (
      ${_nonEmptyCheck('mime_type')}
      AND instr(mime_type, '/') > 1
      AND instr(mime_type, '/') < length(mime_type)
    ),
    file_size INTEGER NOT NULL CHECK (file_size > 0),
    created_at INTEGER NOT NULL
  )
  ''',

  // ---------------------------------------------------------------------------
  // 11. tags
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE tags (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    name TEXT NOT NULL CHECK (${_nonEmptyCheck('name')}),
    created_at INTEGER NOT NULL
  )
  ''',

  // ---------------------------------------------------------------------------
  // 12. transaction_tags
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE transaction_tags (
    transaction_id TEXT NOT NULL
      REFERENCES transactions(id) ON DELETE CASCADE,
    tag_id TEXT NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
    PRIMARY KEY (transaction_id, tag_id)
  )
  ''',

  // ---------------------------------------------------------------------------
  // 13. notifications
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE notifications (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    title TEXT NOT NULL CHECK (${_nonEmptyCheck('title')}),
    message TEXT NOT NULL CHECK (${_nonEmptyCheck('message')}),
    type TEXT NOT NULL CHECK (type IN (
      'budget', 'savings', 'recurring', 'general'
    )),
    reference_id TEXT,
    is_read INTEGER NOT NULL DEFAULT 0 CHECK (is_read IN (0, 1)),
    created_at INTEGER NOT NULL
  )
  ''',

  // ---------------------------------------------------------------------------
  // 14. app_settings
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE app_settings (
    key TEXT PRIMARY KEY NOT NULL CHECK (${_nonEmptyCheck('key')}),
    value TEXT NOT NULL,
    updated_at INTEGER NOT NULL
  )
  ''',

  // ---------------------------------------------------------------------------
  // 15. audit_logs
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE audit_logs (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    entity_type TEXT NOT NULL CHECK (${_nonEmptyCheck('entity_type')}),
    entity_id TEXT NOT NULL CHECK (${_nonEmptyCheck('entity_id')}),
    action TEXT NOT NULL CHECK (action IN (
      'create', 'update', 'delete', 'restore'
    )),
    old_data TEXT CHECK (${_nullableJsonCheck('old_data')}),
    new_data TEXT CHECK (${_nullableJsonCheck('new_data')}),
    created_at INTEGER NOT NULL
  )
  ''',

  // ---------------------------------------------------------------------------
  // 16. backup_history
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE backup_history (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    file_name TEXT NOT NULL CHECK (${_nonEmptyCheck('file_name')}),
    file_path TEXT,
    backup_type TEXT NOT NULL CHECK (backup_type IN ('full', 'selected')),
    file_size INTEGER NOT NULL DEFAULT 0 CHECK (file_size >= 0),
    status TEXT NOT NULL CHECK (status IN (
      'success', 'failed', 'in_progress'
    )),
    created_at INTEGER NOT NULL
  )
  ''',

  // ---------------------------------------------------------------------------
  // 17. calculator_history
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE calculator_history (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    calculator_type TEXT NOT NULL CHECK (calculator_type IN (
      'EMI', 'SIP', 'lumpsum', 'FD', 'RD', 'GST',
      'simple_interest', 'compound_interest', 'inflation', 'discount'
    )),
    input_data TEXT NOT NULL CHECK (${_jsonEnvelopeCheck('input_data')}),
    result_data TEXT NOT NULL CHECK (${_jsonEnvelopeCheck('result_data')}),
    created_at INTEGER NOT NULL
  )
  ''',

  // ---------------------------------------------------------------------------
  // 18. saved_reports
  // ---------------------------------------------------------------------------
  '''
  CREATE TABLE saved_reports (
    id TEXT PRIMARY KEY NOT NULL CHECK (${_uuidCheck('id')}),
    name TEXT NOT NULL CHECK (${_nonEmptyCheck('name')}),
    report_type TEXT NOT NULL CHECK (report_type IN (
      'monthly', 'yearly', 'income', 'expense',
      'budget', 'savings', 'custom'
    )),
    filters_json TEXT NOT NULL CHECK (${_jsonEnvelopeCheck('filters_json')}),
    file_path TEXT,
    created_at INTEGER NOT NULL
  )
  ''',

  // ---------------------------------------------------------------------------
  // Wallet history protection
  // ---------------------------------------------------------------------------
  '''
  CREATE TRIGGER trg_wallets_prevent_history_delete
  BEFORE DELETE ON wallets
  FOR EACH ROW
  WHEN EXISTS (
      SELECT 1 FROM transactions
      WHERE wallet_id = OLD.id AND deleted_at IS NULL
    )
    OR EXISTS (
      SELECT 1 FROM transfers
      WHERE (from_wallet_id = OLD.id OR to_wallet_id = OLD.id)
        AND deleted_at IS NULL
    )
    OR EXISTS (
      SELECT 1 FROM recurring_transactions WHERE wallet_id = OLD.id
    )
    OR EXISTS (
      SELECT 1 FROM savings_contributions WHERE wallet_id = OLD.id
    )
  BEGIN
    SELECT RAISE(ABORT, 'Cannot permanently delete a wallet with history');
  END
  ''',

  // ---------------------------------------------------------------------------
  // Category hierarchy validation
  // ---------------------------------------------------------------------------
  '''
  CREATE TRIGGER trg_categories_validate_insert
  BEFORE INSERT ON categories
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NEW.parent_id IS NOT NULL AND NEW.parent_id = NEW.id
        THEN RAISE(ABORT, 'Category cannot be its own parent')
    END;
    SELECT CASE
      WHEN NEW.parent_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.parent_id)
        THEN RAISE(ABORT, 'Parent category does not exist')
    END;
    SELECT CASE
      WHEN NEW.parent_id IS NOT NULL
        AND (SELECT type FROM categories WHERE id = NEW.parent_id) <> NEW.type
        THEN RAISE(ABORT, 'Parent and child category types must match')
    END;
  END
  ''',

  '''
  CREATE TRIGGER trg_categories_validate_update
  BEFORE UPDATE OF parent_id, type ON categories
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NEW.parent_id IS NOT NULL AND NEW.parent_id = NEW.id
        THEN RAISE(ABORT, 'Category cannot be its own parent')
    END;
    SELECT CASE
      WHEN NEW.parent_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.parent_id)
        THEN RAISE(ABORT, 'Parent category does not exist')
    END;
    SELECT CASE
      WHEN NEW.parent_id IS NOT NULL
        AND (SELECT type FROM categories WHERE id = NEW.parent_id) <> NEW.type
        THEN RAISE(ABORT, 'Parent and child category types must match')
    END;
    SELECT CASE
      WHEN EXISTS (
        SELECT 1 FROM categories
        WHERE parent_id = NEW.id AND type <> NEW.type
      )
        THEN RAISE(ABORT, 'Child category types must match parent category')
    END;
    SELECT CASE
      WHEN NEW.type <> OLD.type
        AND (
          EXISTS (SELECT 1 FROM transactions WHERE category_id = NEW.id)
          OR EXISTS (
            SELECT 1 FROM recurring_transactions WHERE category_id = NEW.id
          )
          OR EXISTS (
            SELECT 1 FROM budget_categories WHERE category_id = NEW.id
          )
        )
        THEN RAISE(
          ABORT,
          'Cannot change type of a category referenced by financial records'
        )
    END;
    SELECT CASE
      WHEN NEW.parent_id IS NOT NULL
        AND EXISTS (
          WITH RECURSIVE ancestors(id) AS (
            SELECT NEW.parent_id
            UNION ALL
            SELECT c.parent_id
            FROM categories c
            JOIN ancestors a ON c.id = a.id
            WHERE c.parent_id IS NOT NULL
          )
          SELECT 1 FROM ancestors WHERE id = NEW.id
        )
        THEN RAISE(ABORT, 'Circular category hierarchy is not allowed')
    END;
  END
  ''',

  // ---------------------------------------------------------------------------
  // Recurring transaction validation
  // ---------------------------------------------------------------------------
  '''
  CREATE TRIGGER trg_recurring_transactions_validate_insert
  BEFORE INSERT ON recurring_transactions
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id)
        THEN RAISE(ABORT, 'Category does not exist')
    END;
    SELECT CASE
      WHEN (SELECT type FROM categories WHERE id = NEW.category_id) <> NEW.type
        THEN RAISE(ABORT, 'Category type must match recurrence type')
    END;
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM wallets WHERE id = NEW.wallet_id)
        THEN RAISE(ABORT, 'Wallet does not exist')
    END;
    SELECT CASE
      WHEN NOT EXISTS (
        SELECT 1 FROM wallets
        WHERE id = NEW.wallet_id AND is_active = 1 AND deleted_at IS NULL
      )
        THEN RAISE(ABORT, 'Wallet must be active')
    END;
  END
  ''',

  '''
  CREATE TRIGGER trg_recurring_transactions_validate_update
  BEFORE UPDATE ON recurring_transactions
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id)
        THEN RAISE(ABORT, 'Category does not exist')
    END;
    SELECT CASE
      WHEN (SELECT type FROM categories WHERE id = NEW.category_id) <> NEW.type
        THEN RAISE(ABORT, 'Category type must match recurrence type')
    END;
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM wallets WHERE id = NEW.wallet_id)
        THEN RAISE(ABORT, 'Wallet does not exist')
    END;
    SELECT CASE
      WHEN NEW.wallet_id <> OLD.wallet_id
        AND NOT EXISTS (
          SELECT 1 FROM wallets
          WHERE id = NEW.wallet_id AND is_active = 1 AND deleted_at IS NULL
        )
        THEN RAISE(ABORT, 'Wallet must be active')
    END;
  END
  ''',

  // ---------------------------------------------------------------------------
  // Transaction validation
  // ---------------------------------------------------------------------------
  '''
  CREATE TRIGGER trg_transactions_validate_insert
  BEFORE INSERT ON transactions
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id)
        THEN RAISE(ABORT, 'Category does not exist')
    END;
    SELECT CASE
      WHEN (SELECT type FROM categories WHERE id = NEW.category_id) <> NEW.type
        THEN RAISE(ABORT, 'Category type must match transaction type')
    END;
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM wallets WHERE id = NEW.wallet_id)
        THEN RAISE(ABORT, 'Wallet does not exist')
    END;
    SELECT CASE
      WHEN (SELECT currency_code FROM wallets WHERE id = NEW.wallet_id)
        <> NEW.currency_code
        THEN RAISE(ABORT, 'Transaction currency must match wallet currency')
    END;
    SELECT CASE
      WHEN NOT EXISTS (
        SELECT 1 FROM wallets
        WHERE id = NEW.wallet_id AND is_active = 1 AND deleted_at IS NULL
      )
        THEN RAISE(ABORT, 'Wallet must be active')
    END;
    SELECT CASE
      WHEN NEW.recurring_id IS NOT NULL
        AND NOT EXISTS (
          SELECT 1 FROM recurring_transactions WHERE id = NEW.recurring_id
        )
        THEN RAISE(ABORT, 'Recurring transaction does not exist')
    END;
    SELECT CASE
      WHEN NEW.recurring_id IS NOT NULL
        AND (
          SELECT type FROM recurring_transactions WHERE id = NEW.recurring_id
        ) <> NEW.type
        THEN RAISE(ABORT, 'Recurring type must match transaction type')
    END;
  END
  ''',

  '''
  CREATE TRIGGER trg_transactions_validate_update
  BEFORE UPDATE ON transactions
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id)
        THEN RAISE(ABORT, 'Category does not exist')
    END;
    SELECT CASE
      WHEN (SELECT type FROM categories WHERE id = NEW.category_id) <> NEW.type
        THEN RAISE(ABORT, 'Category type must match transaction type')
    END;
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM wallets WHERE id = NEW.wallet_id)
        THEN RAISE(ABORT, 'Wallet does not exist')
    END;
    SELECT CASE
      WHEN (SELECT currency_code FROM wallets WHERE id = NEW.wallet_id)
        <> NEW.currency_code
        THEN RAISE(ABORT, 'Transaction currency must match wallet currency')
    END;
    SELECT CASE
      WHEN (
        NEW.wallet_id <> OLD.wallet_id
        OR (OLD.deleted_at IS NOT NULL AND NEW.deleted_at IS NULL)
      )
        AND NOT EXISTS (
          SELECT 1 FROM wallets
          WHERE id = NEW.wallet_id AND is_active = 1 AND deleted_at IS NULL
        )
        THEN RAISE(ABORT, 'Wallet must be active')
    END;
    SELECT CASE
      WHEN NEW.recurring_id IS NOT NULL
        AND NOT EXISTS (
          SELECT 1 FROM recurring_transactions WHERE id = NEW.recurring_id
        )
        THEN RAISE(ABORT, 'Recurring transaction does not exist')
    END;
    SELECT CASE
      WHEN NEW.recurring_id IS NOT NULL
        AND (
          SELECT type FROM recurring_transactions WHERE id = NEW.recurring_id
        ) <> NEW.type
        THEN RAISE(ABORT, 'Recurring type must match transaction type')
    END;
  END
  ''',

  // ---------------------------------------------------------------------------
  // Transfer validation
  // ---------------------------------------------------------------------------
  '''
  CREATE TRIGGER trg_transfers_validate_insert
  BEFORE INSERT ON transfers
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM wallets WHERE id = NEW.from_wallet_id)
        THEN RAISE(ABORT, 'Source wallet does not exist')
    END;
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM wallets WHERE id = NEW.to_wallet_id)
        THEN RAISE(ABORT, 'Destination wallet does not exist')
    END;
    SELECT CASE
      WHEN (SELECT currency_code FROM wallets WHERE id = NEW.from_wallet_id)
        <> NEW.currency_code
        THEN RAISE(ABORT, 'Source wallet currency must match transfer currency')
    END;
    SELECT CASE
      WHEN (SELECT currency_code FROM wallets WHERE id = NEW.to_wallet_id)
        <> NEW.currency_code
        THEN RAISE(
          ABORT,
          'Destination wallet currency must match transfer currency'
        )
    END;
    SELECT CASE
      WHEN NOT EXISTS (
        SELECT 1 FROM wallets
        WHERE id = NEW.from_wallet_id AND is_active = 1 AND deleted_at IS NULL
      )
        THEN RAISE(ABORT, 'Source wallet must be active')
    END;
    SELECT CASE
      WHEN NOT EXISTS (
        SELECT 1 FROM wallets
        WHERE id = NEW.to_wallet_id AND is_active = 1 AND deleted_at IS NULL
      )
        THEN RAISE(ABORT, 'Destination wallet must be active')
    END;
  END
  ''',

  '''
  CREATE TRIGGER trg_transfers_validate_update
  BEFORE UPDATE ON transfers
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM wallets WHERE id = NEW.from_wallet_id)
        THEN RAISE(ABORT, 'Source wallet does not exist')
    END;
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM wallets WHERE id = NEW.to_wallet_id)
        THEN RAISE(ABORT, 'Destination wallet does not exist')
    END;
    SELECT CASE
      WHEN (SELECT currency_code FROM wallets WHERE id = NEW.from_wallet_id)
        <> NEW.currency_code
        THEN RAISE(ABORT, 'Source wallet currency must match transfer currency')
    END;
    SELECT CASE
      WHEN (SELECT currency_code FROM wallets WHERE id = NEW.to_wallet_id)
        <> NEW.currency_code
        THEN RAISE(
          ABORT,
          'Destination wallet currency must match transfer currency'
        )
    END;
    SELECT CASE
      WHEN (
        NEW.from_wallet_id <> OLD.from_wallet_id
        OR NEW.to_wallet_id <> OLD.to_wallet_id
        OR (OLD.deleted_at IS NOT NULL AND NEW.deleted_at IS NULL)
      )
        AND (
          NOT EXISTS (
            SELECT 1 FROM wallets
            WHERE id = NEW.from_wallet_id
              AND is_active = 1
              AND deleted_at IS NULL
          )
          OR NOT EXISTS (
            SELECT 1 FROM wallets
            WHERE id = NEW.to_wallet_id
              AND is_active = 1
              AND deleted_at IS NULL
          )
        )
        THEN RAISE(ABORT, 'Both wallets must be active')
    END;
  END
  ''',

  // ---------------------------------------------------------------------------
  // Budget category validation
  // ---------------------------------------------------------------------------
  '''
  CREATE TRIGGER trg_budget_categories_validate_insert
  BEFORE INSERT ON budget_categories
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id)
        THEN RAISE(ABORT, 'Category does not exist')
    END;
    SELECT CASE
      WHEN (SELECT type FROM categories WHERE id = NEW.category_id)
        <> 'expense'
        THEN RAISE(ABORT, 'Budget category must be an expense category')
    END;
  END
  ''',

  '''
  CREATE TRIGGER trg_budget_categories_validate_update
  BEFORE UPDATE ON budget_categories
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id)
        THEN RAISE(ABORT, 'Category does not exist')
    END;
    SELECT CASE
      WHEN (SELECT type FROM categories WHERE id = NEW.category_id)
        <> 'expense'
        THEN RAISE(ABORT, 'Budget category must be an expense category')
    END;
  END
  ''',

  // ---------------------------------------------------------------------------
  // Savings goal and contribution validation
  // ---------------------------------------------------------------------------
  '''
  CREATE TRIGGER trg_savings_goals_currency_guard
  BEFORE UPDATE OF currency_code ON savings_goals
  FOR EACH ROW
  WHEN NEW.currency_code <> OLD.currency_code
    AND EXISTS (
      SELECT 1 FROM savings_contributions WHERE goal_id = NEW.id
    )
  BEGIN
    SELECT RAISE(
      ABORT,
      'Cannot change savings goal currency after contributions exist'
    );
  END
  ''',

  '''
  CREATE TRIGGER trg_savings_contributions_validate_insert
  BEFORE INSERT ON savings_contributions
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM savings_goals WHERE id = NEW.goal_id)
        THEN RAISE(ABORT, 'Savings goal does not exist')
    END;
    SELECT CASE
      WHEN NEW.wallet_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM wallets WHERE id = NEW.wallet_id)
        THEN RAISE(ABORT, 'Wallet does not exist')
    END;
    SELECT CASE
      WHEN NEW.wallet_id IS NOT NULL
        AND (SELECT currency_code FROM wallets WHERE id = NEW.wallet_id)
          <> (
            SELECT currency_code FROM savings_goals WHERE id = NEW.goal_id
          )
        THEN RAISE(ABORT, 'Wallet currency must match savings goal currency')
    END;
    SELECT CASE
      WHEN NEW.type = 'withdrawal'
        AND COALESCE((
          SELECT SUM(CASE WHEN type = 'contribution' THEN amount ELSE -amount END)
          FROM savings_contributions
          WHERE goal_id = NEW.goal_id
        ), 0) < NEW.amount
        THEN RAISE(ABORT, 'Withdrawal exceeds available savings balance')
    END;
  END
  ''',

  '''
  CREATE TRIGGER trg_savings_contributions_validate_update
  BEFORE UPDATE ON savings_contributions
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN NOT EXISTS (SELECT 1 FROM savings_goals WHERE id = NEW.goal_id)
        THEN RAISE(ABORT, 'Savings goal does not exist')
    END;
    SELECT CASE
      WHEN NEW.wallet_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM wallets WHERE id = NEW.wallet_id)
        THEN RAISE(ABORT, 'Wallet does not exist')
    END;
    SELECT CASE
      WHEN NEW.wallet_id IS NOT NULL
        AND (SELECT currency_code FROM wallets WHERE id = NEW.wallet_id)
          <> (
            SELECT currency_code FROM savings_goals WHERE id = NEW.goal_id
          )
        THEN RAISE(ABORT, 'Wallet currency must match savings goal currency')
    END;
    SELECT CASE
      WHEN COALESCE((
        SELECT SUM(CASE WHEN type = 'contribution' THEN amount ELSE -amount END)
        FROM savings_contributions
        WHERE goal_id = OLD.goal_id AND id <> OLD.id
      ), 0) < 0
        THEN RAISE(ABORT, 'Withdrawal exceeds available savings balance')
    END;
    SELECT CASE
      WHEN COALESCE((
        SELECT SUM(CASE WHEN type = 'contribution' THEN amount ELSE -amount END)
        FROM savings_contributions
        WHERE goal_id = NEW.goal_id AND id <> OLD.id
      ), 0) + CASE
        WHEN NEW.type = 'contribution' THEN NEW.amount ELSE -NEW.amount
      END < 0
        THEN RAISE(ABORT, 'Withdrawal exceeds available savings balance')
    END;
  END
  ''',

  '''
  CREATE TRIGGER trg_savings_contributions_guard_delete
  BEFORE DELETE ON savings_contributions
  FOR EACH ROW
  WHEN COALESCE((
    SELECT SUM(CASE WHEN type = 'contribution' THEN amount ELSE -amount END)
    FROM savings_contributions
    WHERE goal_id = OLD.goal_id AND id <> OLD.id
  ), 0) < 0
  BEGIN
    SELECT RAISE(ABORT, 'Withdrawal exceeds available savings balance');
  END
  ''',

  // ---------------------------------------------------------------------------
  // App settings validation
  // ---------------------------------------------------------------------------
  '''
  CREATE TRIGGER trg_app_settings_validate_insert
  BEFORE INSERT ON app_settings
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN lower(NEW.key) LIKE '%password%'
        OR lower(NEW.key) LIKE '%passcode%'
        OR lower(NEW.key) LIKE '%secret%'
        OR lower(NEW.key) LIKE '%token%'
        OR lower(NEW.key) LIKE '%api_key%'
        OR lower(NEW.key) LIKE '%apikey%'
        OR lower(NEW.key) LIKE '%credential%'
        THEN RAISE(
          ABORT,
          'Sensitive credentials must not be stored in app_settings'
        )
    END;
    SELECT CASE
      WHEN NEW.key = 'theme_mode'
        AND NEW.value NOT IN ('system', 'light', 'dark')
        THEN RAISE(ABORT, 'Invalid theme_mode setting value')
    END;
    SELECT CASE
      WHEN NEW.key = 'currency_code'
        AND NEW.value NOT IN ($_currencyList)
        THEN RAISE(ABORT, 'Invalid currency_code setting value')
    END;
    SELECT CASE
      WHEN NEW.key IN (
        'hide_balance', 'notifications_enabled', 'onboarding_completed'
      )
        AND lower(NEW.value) NOT IN ('0', '1', 'true', 'false')
        THEN RAISE(ABORT, 'Invalid boolean setting value')
    END;
    SELECT CASE
      WHEN NEW.key = 'first_day_of_week'
        AND NEW.value NOT IN ('1', '2', '3', '4', '5', '6', '7')
        THEN RAISE(ABORT, 'Invalid first_day_of_week setting value')
    END;
    SELECT CASE
      WHEN NEW.key IN ('language', 'date_format', 'number_format')
        AND length(trim(NEW.value)) = 0
        THEN RAISE(ABORT, 'Setting value cannot be empty')
    END;
  END
  ''',

  '''
  CREATE TRIGGER trg_app_settings_validate_update
  BEFORE UPDATE ON app_settings
  FOR EACH ROW
  BEGIN
    SELECT CASE
      WHEN lower(NEW.key) LIKE '%password%'
        OR lower(NEW.key) LIKE '%passcode%'
        OR lower(NEW.key) LIKE '%secret%'
        OR lower(NEW.key) LIKE '%token%'
        OR lower(NEW.key) LIKE '%api_key%'
        OR lower(NEW.key) LIKE '%apikey%'
        OR lower(NEW.key) LIKE '%credential%'
        THEN RAISE(
          ABORT,
          'Sensitive credentials must not be stored in app_settings'
        )
    END;
    SELECT CASE
      WHEN NEW.key = 'theme_mode'
        AND NEW.value NOT IN ('system', 'light', 'dark')
        THEN RAISE(ABORT, 'Invalid theme_mode setting value')
    END;
    SELECT CASE
      WHEN NEW.key = 'currency_code'
        AND NEW.value NOT IN ($_currencyList)
        THEN RAISE(ABORT, 'Invalid currency_code setting value')
    END;
    SELECT CASE
      WHEN NEW.key IN (
        'hide_balance', 'notifications_enabled', 'onboarding_completed'
      )
        AND lower(NEW.value) NOT IN ('0', '1', 'true', 'false')
        THEN RAISE(ABORT, 'Invalid boolean setting value')
    END;
    SELECT CASE
      WHEN NEW.key = 'first_day_of_week'
        AND NEW.value NOT IN ('1', '2', '3', '4', '5', '6', '7')
        THEN RAISE(ABORT, 'Invalid first_day_of_week setting value')
    END;
    SELECT CASE
      WHEN NEW.key IN ('language', 'date_format', 'number_format')
        AND length(trim(NEW.value)) = 0
        THEN RAISE(ABORT, 'Setting value cannot be empty')
    END;
  END
  ''',

  // ---------------------------------------------------------------------------
  // Required indexes
  // ---------------------------------------------------------------------------
  'CREATE INDEX ix_transactions_transaction_date ON transactions(transaction_date)',
  'CREATE INDEX ix_transactions_wallet_id ON transactions(wallet_id)',
  'CREATE INDEX ix_transactions_category_id ON transactions(category_id)',
  'CREATE INDEX ix_transactions_type ON transactions(type)',
  'CREATE INDEX ix_transactions_recurring_id ON transactions(recurring_id)',
  'CREATE INDEX ix_transactions_wallet_date ON transactions(wallet_id, transaction_date)',
  'CREATE INDEX ix_transactions_date_type ON transactions(transaction_date, type)',
  'CREATE INDEX ix_transactions_category_date ON transactions(category_id, transaction_date)',
  '''
  CREATE UNIQUE INDEX ux_transactions_recurring_occurrence
  ON transactions(recurring_id, transaction_date)
  WHERE recurring_id IS NOT NULL AND deleted_at IS NULL
  ''',

  'CREATE INDEX ix_transfers_from_wallet_id ON transfers(from_wallet_id)',
  'CREATE INDEX ix_transfers_to_wallet_id ON transfers(to_wallet_id)',
  'CREATE INDEX ix_transfers_transfer_date ON transfers(transfer_date)',
  'CREATE INDEX ix_budgets_is_active ON budgets(is_active)',
  'CREATE INDEX ix_savings_goals_status ON savings_goals(status)',
  'CREATE INDEX ix_notifications_is_read ON notifications(is_read)',
  'CREATE INDEX ix_notifications_created_at ON notifications(created_at)',

  // ---------------------------------------------------------------------------
  // Additional justified indexes for foreign keys and common lookups
  // ---------------------------------------------------------------------------
  'CREATE INDEX ix_categories_parent_id ON categories(parent_id)',
  'CREATE INDEX ix_categories_type ON categories(type)',
  '''
  CREATE UNIQUE INDEX ux_categories_active_name
  ON categories(type, COALESCE(parent_id, ''), name COLLATE NOCASE)
  WHERE is_active = 1
  ''',
  'CREATE UNIQUE INDEX ux_tags_name ON tags(name COLLATE NOCASE)',
  'CREATE INDEX ix_recurring_transactions_category_id ON recurring_transactions(category_id)',
  'CREATE INDEX ix_recurring_transactions_wallet_id ON recurring_transactions(wallet_id)',
  'CREATE INDEX ix_recurring_transactions_next_occurrence ON recurring_transactions(is_active, next_occurrence)',
  'CREATE INDEX ix_budget_categories_budget_id ON budget_categories(budget_id)',
  'CREATE INDEX ix_budget_categories_category_id ON budget_categories(category_id)',
  'CREATE INDEX ix_savings_contributions_goal_id ON savings_contributions(goal_id)',
  'CREATE INDEX ix_savings_contributions_wallet_id ON savings_contributions(wallet_id)',
  'CREATE INDEX ix_attachments_transaction_id ON attachments(transaction_id)',
  'CREATE INDEX ix_transaction_tags_tag_id ON transaction_tags(tag_id)',
  'CREATE INDEX ix_audit_logs_entity ON audit_logs(entity_type, entity_id)',
  'CREATE INDEX ix_audit_logs_created_at ON audit_logs(created_at)',
  'CREATE INDEX ix_backup_history_created_at ON backup_history(created_at)',
  'CREATE INDEX ix_calculator_history_created_at ON calculator_history(created_at)',
  'CREATE INDEX ix_saved_reports_report_type ON saved_reports(report_type)',

  // ---------------------------------------------------------------------------
  // Derived read views (never stored totals)
  // ---------------------------------------------------------------------------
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
        MAX(
          w.opening_balance
          + COALESCE(tx.total_expense, 0)
          - COALESCE(tx.total_income, 0)
          + COALESCE(tr.total_outgoing, 0)
          - COALESCE(tr.total_incoming, 0),
          0
        )
      ELSE NULL
    END AS liability_balance,
    CASE
      WHEN w.type = 'credit_card' THEN
        MAX(
          -(
            w.opening_balance
            + COALESCE(tx.total_expense, 0)
            - COALESCE(tx.total_income, 0)
            + COALESCE(tr.total_outgoing, 0)
            - COALESCE(tr.total_incoming, 0)
          ),
          0
        )
      ELSE NULL
    END AS credit_balance,
    CASE
      WHEN w.type = 'credit_card' THEN
        w.credit_limit - MAX(
          w.opening_balance
          + COALESCE(tx.total_expense, 0)
          - COALESCE(tx.total_income, 0)
          + COALESCE(tr.total_outgoing, 0)
          - COALESCE(tr.total_incoming, 0),
          0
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

  '''
  CREATE VIEW v_transaction_totals AS
  SELECT
    currency_code,
    type,
    SUM(amount) AS total_amount,
    COUNT(*) AS transaction_count
  FROM transactions
  WHERE deleted_at IS NULL
  GROUP BY currency_code, type
  ''',

  '''
  CREATE VIEW v_budget_spending AS
  SELECT
    b.id AS budget_id,
    b.name,
    b.amount AS budget_amount,
    b.currency_code,
    b.period_type,
    b.start_date,
    b.end_date,
    b.alert_percentage,
    b.is_active,
    COALESCE(SUM(t.amount), 0) AS spent_amount,
    b.amount - COALESCE(SUM(t.amount), 0) AS remaining_amount
  FROM budgets b
  LEFT JOIN budget_categories bc ON bc.budget_id = b.id
  LEFT JOIN transactions t
    ON t.category_id = bc.category_id
    AND t.type = 'expense'
    AND t.deleted_at IS NULL
    AND t.currency_code = b.currency_code
    AND t.transaction_date >= b.start_date
    AND (b.end_date IS NULL OR t.transaction_date <= b.end_date)
  GROUP BY b.id
  ''',

  '''
  CREATE VIEW v_savings_goal_progress AS
  SELECT
    g.id AS goal_id,
    g.name,
    g.target_amount,
    g.currency_code,
    g.target_date,
    g.status,
    COALESCE(SUM(
      CASE WHEN c.type = 'contribution' THEN c.amount ELSE 0 END
    ), 0) AS total_contributions,
    COALESCE(SUM(
      CASE WHEN c.type = 'withdrawal' THEN c.amount ELSE 0 END
    ), 0) AS total_withdrawals,
    COALESCE(SUM(
      CASE WHEN c.type = 'contribution' THEN c.amount ELSE -c.amount END
    ), 0) AS current_savings,
    g.target_amount - COALESCE(SUM(
      CASE WHEN c.type = 'contribution' THEN c.amount ELSE -c.amount END
    ), 0) AS remaining_to_target
  FROM savings_goals g
  LEFT JOIN savings_contributions c ON c.goal_id = g.id
  GROUP BY g.id
  ''',
];
