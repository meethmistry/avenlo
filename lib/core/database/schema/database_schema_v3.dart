/// Schema version 3: category descriptions and seeded default categories.
///
/// The default category rows are inserted by [DatabaseMigrations] through the
/// idempotent seed after this column exists.
final List<String> schemaStatementsV3 = <String>[
  'ALTER TABLE categories ADD COLUMN description TEXT',
];
