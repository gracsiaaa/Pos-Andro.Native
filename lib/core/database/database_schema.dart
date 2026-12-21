import 'package:sqflite/sqflite.dart';

/// Versioned SQLite DDL and non-destructive migration definitions.
abstract final class DatabaseSchema {
  static const int currentVersion = 1;

  static const List<String> createTableStatements = <String>[
    // 1. roles
    '''
CREATE TABLE roles (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE CHECK (name IN ('owner', 'admin', 'cashier')),
  display_name TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
''',
    // 2. users
    '''
CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  role_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE RESTRICT ON UPDATE CASCADE
);
''',
    // 3. categories
    '''
CREATE TABLE categories (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  description TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
''',
    // 4. suppliers
    '''
CREATE TABLE suppliers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  phone TEXT,
  email TEXT,
  address TEXT,
  contact_person TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
''',
    // 5. products
    '''
CREATE TABLE products (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  category_id INTEGER NOT NULL,
  supplier_id INTEGER,
  sku TEXT NOT NULL UNIQUE,
  barcode TEXT UNIQUE,
  name TEXT NOT NULL,
  description TEXT,
  purchase_price INTEGER NOT NULL DEFAULT 0 CHECK (purchase_price >= 0),
  selling_price INTEGER NOT NULL DEFAULT 0 CHECK (selling_price >= 0),
  stock INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0),
  min_stock INTEGER NOT NULL DEFAULT 0 CHECK (min_stock >= 0),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT ON UPDATE CASCADE,
  FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE SET NULL ON UPDATE CASCADE
);
''',
    // 6. stock_movements
    '''
CREATE TABLE stock_movements (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL,
  user_id INTEGER NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('in', 'out', 'adjustment', 'return')),
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  stock_before INTEGER NOT NULL CHECK (stock_before >= 0),
  stock_after INTEGER NOT NULL CHECK (stock_after >= 0),
  reference_type TEXT,
  reference_id INTEGER,
  note TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT ON UPDATE CASCADE
);
''',
    // 7. transactions (includes nullable UNIQUE checkout_key per DEC-020)
    '''
CREATE TABLE transactions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL,
  invoice_number TEXT NOT NULL UNIQUE,
  checkout_key TEXT UNIQUE,
  date TEXT NOT NULL,
  subtotal INTEGER NOT NULL DEFAULT 0 CHECK (subtotal >= 0),
  discount INTEGER NOT NULL DEFAULT 0 CHECK (discount >= 0),
  tax INTEGER NOT NULL DEFAULT 0 CHECK (tax >= 0),
  total INTEGER NOT NULL DEFAULT 0 CHECK (total >= 0),
  paid_amount INTEGER NOT NULL DEFAULT 0 CHECK (paid_amount >= 0),
  change_amount INTEGER NOT NULL DEFAULT 0 CHECK (change_amount >= 0),
  payment_method TEXT NOT NULL DEFAULT 'cash' CHECK (payment_method IN ('cash', 'debit', 'credit', 'qris')),
  status TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('completed', 'voided', 'pending')),
  note TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT ON UPDATE CASCADE
);
''',
    // 8. transaction_details
    '''
CREATE TABLE transaction_details (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  transaction_id INTEGER NOT NULL,
  product_id INTEGER NOT NULL,
  product_name TEXT NOT NULL,
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  unit_price INTEGER NOT NULL DEFAULT 0 CHECK (unit_price >= 0),
  purchase_price INTEGER NOT NULL DEFAULT 0 CHECK (purchase_price >= 0),
  discount INTEGER NOT NULL DEFAULT 0 CHECK (discount >= 0),
  subtotal INTEGER NOT NULL CHECK (subtotal >= 0),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE RESTRICT ON UPDATE CASCADE
);
''',
    // 9. cash_transactions
    '''
CREATE TABLE cash_transactions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('in', 'out')),
  amount INTEGER NOT NULL CHECK (amount > 0),
  description TEXT NOT NULL,
  reference_type TEXT,
  reference_id INTEGER,
  date TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT ON UPDATE CASCADE
);
''',
  ];

  static const List<String> createIndexStatements = <String>[
    'CREATE INDEX idx_users_role_id ON users(role_id);',
    'CREATE INDEX idx_suppliers_name ON suppliers(name);',
    'CREATE INDEX idx_products_category_id ON products(category_id);',
    'CREATE INDEX idx_products_supplier_id ON products(supplier_id);',
    'CREATE INDEX idx_products_name ON products(name);',
    'CREATE INDEX idx_stock_movements_product_id ON stock_movements(product_id);',
    'CREATE INDEX idx_stock_movements_user_id ON stock_movements(user_id);',
    'CREATE INDEX idx_stock_movements_type ON stock_movements(type);',
    'CREATE INDEX idx_stock_movements_created_at ON stock_movements(created_at);',
    'CREATE INDEX idx_stock_movements_ref ON stock_movements(reference_type, reference_id);',
    'CREATE INDEX idx_transactions_user_id ON transactions(user_id);',
    'CREATE INDEX idx_transactions_date ON transactions(date);',
    'CREATE INDEX idx_transactions_status ON transactions(status);',
    'CREATE INDEX idx_transaction_details_transaction_id ON transaction_details(transaction_id);',
    'CREATE INDEX idx_transaction_details_product_id ON transaction_details(product_id);',
    'CREATE INDEX idx_cash_transactions_user_id ON cash_transactions(user_id);',
    'CREATE INDEX idx_cash_transactions_type ON cash_transactions(type);',
    'CREATE INDEX idx_cash_transactions_date ON cash_transactions(date);',
  ];

  static Future<void> createAll(DatabaseExecutor db) async {
    for (final stmt in createTableStatements) {
      await db.execute(stmt);
    }
    for (final idx in createIndexStatements) {
      await db.execute(idx);
    }
  }

  /// Non-destructive versioned migration hook.
  static Future<void> upgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Future schema upgrades (v2+) run incrementally without dropping user data.
  }
}
