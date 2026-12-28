import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/utils/id_generator.dart';
import 'package:avenlo/features/budgets/data/models/budget_model.dart';
import 'package:avenlo/features/budgets/data/repositories/budget_repository.dart';
import 'package:avenlo/features/categories/data/constants/default_categories.dart';
import 'package:avenlo/features/categories/data/models/category_exceptions.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/data/repositories/category_repository.dart';
import 'package:avenlo/features/categories/presentation/constants/category_strings.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_state.dart';
import 'package:avenlo/features/recurring/data/models/recurring_model.dart';
import 'package:avenlo/features/recurring/data/repositories/recurring_repository.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/data/repositories/transaction_repository.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/repositories/wallet_repository.dart';
import 'package:avenlo/shared/finance/category_visuals.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase database;
  late CategoryRepository categories;
  late WalletRepository wallets;
  late TransactionRepository transactions;
  late RecurringRepository recurring;
  late BudgetRepository budgets;

  const now = 1700000000000;

  setUp(() async {
    database = AppDatabase.forTesting(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    categories = CategoryRepository(database);
    wallets = WalletRepository(database);
    transactions = TransactionRepository(database);
    recurring = RecurringRepository(database);
    budgets = BudgetRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<Wallet> createWallet() => wallets.create(
    Wallet(
      name: 'Cash ${IdGenerator.newId()}',
      type: WalletType.cash,
      openingBalance: 100000,
      currencyCode: 'INR',
    ),
  );

  test('fresh database seeds valid default category trees', () async {
    final all = await categories.getAll(includeInactive: true);
    expect(all, hasLength(DefaultCategories.all.length));
    expect(all, hasLength(24));

    final uuidV4 = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    for (final category in all) {
      expect(uuidV4.hasMatch(category.id), isTrue, reason: category.name);
      expect(category.isDefault, isTrue);
      expect(category.isActive, isTrue);
      expect(category.description, isNull);
      expect(categoryIconOptions.containsKey(category.icon), isTrue);
      expect(
        walletColorHexOptions,
        contains(category.color),
        reason: category.name,
      );
    }

    final expense = await categories.getAll(type: CategoryType.expense);
    expect(expense, hasLength(17));
    final expenseMain = expense.where((c) => c.parentId == null).toList();
    expect(expenseMain, hasLength(11));
    expect(expenseMain.first.name, 'Food & Dining');

    final children = expense
        .where((c) => c.parentId == DefaultCategories.foodAndDiningId)
        .toList();
    expect(
      children.map((c) => c.name),
      ['Restaurants', 'Groceries', 'Coffee'],
    );

    final income = await categories.getAll(type: CategoryType.income);
    expect(income, hasLength(7));
    expect(income.every((c) => c.parentId == null), isTrue);
    expect(income.first.name, 'Salary');
  });

  test('name is trimmed and unique per type and parent, ignoring case', () async {
    final pets = await categories.create(
      Category(
        name: '  Pets  ',
        type: CategoryType.expense,
        description: '  Vet and food  ',
      ),
    );
    expect(pets.name, 'Pets');
    expect(pets.description, 'Vet and food');
    expect(pets.isDefault, isFalse);

    await expectLater(
      categories.create(
        Category(name: 'PETS', type: CategoryType.expense),
      ),
      throwsA(
        isA<CategoryValidationException>().having(
          (e) => e.message,
          'message',
          CategoryStrings.duplicateName,
        ),
      ),
    );

    // Same name is allowed under another type or another parent.
    final incomePets = await categories.create(
      Category(name: 'Pets', type: CategoryType.income),
    );
    expect(incomePets.name, 'Pets');

    final childPets = await categories.create(
      Category(
        name: 'Pets',
        type: CategoryType.expense,
        parentId: DefaultCategories.foodAndDiningId,
      ),
    );
    expect(childPets.parentId, DefaultCategories.foodAndDiningId);

    await expectLater(
      categories.create(
        Category(name: '   ', type: CategoryType.expense),
      ),
      throwsA(
        isA<CategoryValidationException>().having(
          (e) => e.message,
          'message',
          CategoryStrings.nameRequired,
        ),
      ),
    );

    // Uniqueness also ignores case and applies to inactive siblings.
    await categories.setActive(incomePets.id, isActive: false);
    await expectLater(
      categories.create(Category(name: 'pets', type: CategoryType.income)),
      throwsA(isA<CategoryValidationException>()),
    );

    final saved = await categories.getById(pets.id);
    expect(saved?.description, 'Vet and food');
    final noDescription = await categories.update(saved!.copyWith(description: '  '));
    expect(noDescription.description, isNull);
  });

  test('hierarchy rules enforce two levels, main parent and matching type', () async {
    await expectLater(
      categories.create(
        Category(
          name: 'Orphan',
          type: CategoryType.expense,
          parentId: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        ),
      ),
      throwsA(
        isA<CategoryValidationException>().having(
          (e) => e.message,
          'message',
          CategoryStrings.parentNotFound,
        ),
      ),
    );

    await expectLater(
      categories.create(
        Category(
          name: 'Deep Child',
          type: CategoryType.expense,
          parentId: DefaultCategories.restaurantsId,
        ),
      ),
      throwsA(
        isA<CategoryValidationException>().having(
          (e) => e.message,
          'message',
          CategoryStrings.maxTwoLevels,
        ),
      ),
    );

    await expectLater(
      categories.create(
        Category(
          name: 'Wrong Type',
          type: CategoryType.income,
          parentId: DefaultCategories.foodAndDiningId,
        ),
      ),
      throwsA(
        isA<CategoryValidationException>().having(
          (e) => e.message,
          'message',
          CategoryStrings.parentTypeMismatch,
        ),
      ),
    );

    final hobbies = await categories.create(
      Category(name: 'Hobbies', type: CategoryType.expense),
    );
    await categories.create(
      Category(
        name: 'Art Supplies',
        type: CategoryType.expense,
        parentId: hobbies.id,
      ),
    );

    await expectLater(
      categories.update(
        hobbies.copyWith(parentId: DefaultCategories.housingId),
      ),
      throwsA(
        isA<CategoryValidationException>().having(
          (e) => e.message,
          'message',
          CategoryStrings.categoryWithChildrenCannotMove,
        ),
      ),
    );

    await expectLater(
      categories.update(hobbies.copyWith(type: CategoryType.income)),
      throwsA(
        isA<CategoryValidationException>().having(
          (e) => e.message,
          'message',
          CategoryStrings.cannotChangeTypeWithChildren,
        ),
      ),
    );

    final standalone = await categories.create(
      Category(name: 'Garden', type: CategoryType.expense),
    );
    await expectLater(
      categories.update(standalone.copyWith(parentId: standalone.id)),
      throwsA(
        isA<CategoryValidationException>().having(
          (e) => e.message,
          'message',
          CategoryStrings.selfParent,
        ),
      ),
    );
  });

  test('type change is blocked while the category is referenced', () async {
    final wallet = await createWallet();
    final category = await categories.create(
      Category(name: 'Garden', type: CategoryType.expense),
    );
    await transactions.create(
      TransactionRecord(
        type: TransactionType.expense,
        title: 'Seeds',
        amount: 1000,
        currencyCode: 'INR',
        categoryId: category.id,
        walletId: wallet.id,
        paymentMethod: PaymentMethod.cash,
        transactionDate: now,
      ),
    );

    await expectLater(
      categories.update(category.copyWith(type: CategoryType.income)),
      throwsA(
        isA<CategoryValidationException>().having(
          (e) => e.message,
          'message',
          CategoryStrings.cannotChangeTypeUsed,
        ),
      ),
    );
  });

  test('delete blocks defaults, categories with children and any usage', () async {
    await expectLater(
      categories.delete(DefaultCategories.salaryId),
      throwsA(
        isA<CategoryDeletionNotAllowedException>().having(
          (e) => e.reason,
          'reason',
          CategoryDeletionBlockReason.defaultCategory,
        ),
      ),
    );

    final withChild = await categories.create(
      Category(name: 'Hobbies', type: CategoryType.expense),
    );
    final child = await categories.create(
      Category(
        name: 'Art Supplies',
        type: CategoryType.expense,
        parentId: withChild.id,
      ),
    );
    await expectLater(
      categories.delete(withChild.id),
      throwsA(
        isA<CategoryDeletionNotAllowedException>().having(
          (e) => e.reason,
          'reason',
          CategoryDeletionBlockReason.hasChildren,
        ),
      ),
    );
    await categories.delete(child.id);
    final childAfterDelete = await categories.getById(child.id);
    expect(childAfterDelete, isNull);

    final wallet = await createWallet();

    final transactionCategory = await categories.create(
      Category(name: 'Garden', type: CategoryType.expense),
    );
    final transaction = await transactions.create(
      TransactionRecord(
        type: TransactionType.expense,
        title: 'Seeds',
        amount: 1000,
        currencyCode: 'INR',
        categoryId: transactionCategory.id,
        walletId: wallet.id,
        paymentMethod: PaymentMethod.cash,
        transactionDate: now,
      ),
    );
    await transactions.softDelete(transaction.id);
    await expectLater(
      categories.delete(transactionCategory.id),
      throwsA(
        isA<CategoryDeletionNotAllowedException>().having(
          (e) => e.reason,
          'reason',
          CategoryDeletionBlockReason.inUse,
        ),
      ),
    );

    final recurringCategory = await categories.create(
      Category(name: 'Streaming', type: CategoryType.expense),
    );
    await recurring.create(
      RecurringTransaction(
        type: TransactionRecurringType.expense,
        title: 'Streaming',
        amount: 999,
        categoryId: recurringCategory.id,
        walletId: wallet.id,
        frequency: RecurringFrequency.monthly,
        interval: 1,
        startDate: now,
        nextOccurrence: now,
      ),
    );
    await expectLater(
      categories.delete(recurringCategory.id),
      throwsA(
        isA<CategoryDeletionNotAllowedException>().having(
          (e) => e.reason,
          'reason',
          CategoryDeletionBlockReason.inUse,
        ),
      ),
    );

    final budgetCategory = await categories.create(
      Category(name: 'Gym', type: CategoryType.expense),
    );
    final budget = await budgets.create(
      Budget(
        name: 'Fitness',
        amount: 5000,
        currencyCode: 'INR',
        periodType: BudgetPeriodType.monthly,
        startDate: now - 1000,
        endDate: now + 1000,
      ),
    );
    await budgets.addCategory(
      BudgetCategory(budgetId: budget.id, categoryId: budgetCategory.id),
    );
    await expectLater(
      categories.delete(budgetCategory.id),
      throwsA(
        isA<CategoryDeletionNotAllowedException>().having(
          (e) => e.reason,
          'reason',
          CategoryDeletionBlockReason.inUse,
        ),
      ),
    );

    final usage = await categories.getUsageInfo(transactionCategory.id);
    expect(usage.transactionCount, 1);
    expect(usage.isUsed, isTrue);
    final recurringUsage = await categories.getUsageInfo(recurringCategory.id);
    expect(recurringUsage.recurringCount, 1);
    final budgetUsage = await categories.getUsageInfo(budgetCategory.id);
    expect(budgetUsage.budgetCount, 1);

    final unused = await categories.create(
      Category(name: 'Temporary', type: CategoryType.expense),
    );
    await categories.delete(unused.id);
    expect(await categories.getById(unused.id), isNull);
  });

  test('active state and activation name clash checks', () async {
    final coffee = await categories.getById(DefaultCategories.coffeeId);
    expect(coffee, isNotNull);

    await categories.setActive(coffee!.id, isActive: false);
    final activeExpense = await categories.getAll(type: CategoryType.expense);
    expect(activeExpense.any((c) => c.id == coffee.id), isFalse);
    final allExpense = await categories.getAll(
      type: CategoryType.expense,
      includeInactive: true,
    );
    expect(allExpense.any((c) => c.id == coffee.id), isTrue);

    await categories.setActive(coffee.id, isActive: true);
    expect((await categories.getById(coffee.id))?.isActive, isTrue);

    // Simulate a legacy/inactive duplicate sibling allowed by the database
    // index (which only enforces uniqueness for active rows).
    final inactiveDuplicateId = IdGenerator.newId();
    final db = await database.database;
    await db.insert('categories', <String, Object?>{
      'id': inactiveDuplicateId,
      'name': 'Coffee',
      'type': 'expense',
      'parent_id': DefaultCategories.foodAndDiningId,
      'is_default': 0,
      'is_active': 0,
      'sort_order': 99,
      'created_at': now,
      'updated_at': now,
    });

    await expectLater(
      categories.setActive(inactiveDuplicateId, isActive: true),
      throwsA(
        isA<CategoryValidationException>().having(
          (e) => e.message,
          'message',
          CategoryStrings.activeNameClash('Coffee'),
        ),
      ),
    );
    expect(
      (await categories.getById(inactiveDuplicateId))?.isActive,
      isFalse,
    );

    await expectLater(
      categories.setActive(
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        isActive: true,
      ),
      throwsA(isA<CategoryNotFoundException>()),
    );
  });

  test('CategoryCubit emits friendly error messages', () async {
    final cubit = CategoryCubit(categories);
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state, isA<CategoryLoaded>());
    expect((cubit.state as CategoryLoaded).categories, hasLength(24));

    final duplicate = await cubit.create(
      Category(name: 'Shopping', type: CategoryType.expense),
    );
    expect(duplicate, isFalse);
    expect(cubit.state, isA<CategoryError>());
    final duplicateError = cubit.state as CategoryError;
    expect(duplicateError.message, CategoryStrings.duplicateName);
    expect(duplicateError.message, isNot(contains('Exception')));

    await cubit.load();
    final deleted = await cubit.delete(DefaultCategories.salaryId);
    expect(deleted, isFalse);
    expect(cubit.state, isA<CategoryError>());
    expect(
      (cubit.state as CategoryError).message,
      CategoryStrings.cannotDeleteDefault,
    );
  });
}
