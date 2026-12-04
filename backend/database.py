
import sqlite3
from pathlib import Path

DB_PATH = Path(__file__).resolve().parent / "collection_store.db"


def connect_db():
    connection = sqlite3.connect(DB_PATH)
    connection.row_factory = sqlite3.Row
    return connection


def create_tables():
    connection = connect_db()

    try:
        connection.execute("""
            CREATE TABLE IF NOT EXISTS products (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                category TEXT NOT NULL,
                description TEXT,
                price INTEGER NOT NULL,
                quantity INTEGER DEFAULT 0,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        """)

        user_columns = connection.execute(
            "PRAGMA table_info(users)"
        ).fetchall()

        existing_columns = [
            column["name"] for column in user_columns
        ]

        if user_columns and "phone_number" not in existing_columns:
            user_count = connection.execute(
                "SELECT COUNT(*) FROM users"
            ).fetchone()[0]

            if user_count > 0:
                raise RuntimeError(
                    "جدول کاربران قدیمی دارای اطلاعات است. "
                    "قبل از تغییر باید اطلاعات آن مهاجرت داده شود."
                )

            connection.execute("DROP TABLE users")

        connection.execute("""
            CREATE TABLE IF NOT EXISTS users (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                phone_number TEXT NOT NULL UNIQUE,
                full_name TEXT NOT NULL,
                role TEXT NOT NULL DEFAULT 'customer'
                    CHECK(role IN ('customer', 'admin')),
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        """)

        user_columns = connection.execute(
            "PRAGMA table_info(users)"
        ).fetchall()

        existing_columns = [
            column["name"] for column in user_columns
        ]

        if "password_hash" not in existing_columns:
            connection.execute("""
                ALTER TABLE users
                ADD COLUMN password_hash TEXT
            """)

        connection.execute("""
            CREATE TABLE IF NOT EXISTS orders (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id INTEGER NOT NULL,
                total_price INTEGER NOT NULL,
                status TEXT NOT NULL DEFAULT 'pending',
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (user_id) REFERENCES users(id)
            )
        """)

        connection.execute("""
            CREATE TABLE IF NOT EXISTS order_items (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                order_id INTEGER NOT NULL,
                product_id INTEGER NOT NULL,
                product_name TEXT NOT NULL,
                quantity INTEGER NOT NULL,
                unit_price INTEGER NOT NULL,
                total_price INTEGER NOT NULL,
                FOREIGN KEY (order_id) REFERENCES orders(id),
                FOREIGN KEY (product_id) REFERENCES products(id)
            )
        """)

        connection.execute("""
            CREATE TABLE IF NOT EXISTS favorites (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id INTEGER NOT NULL,
                product_id INTEGER NOT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (user_id) REFERENCES users(id),
                FOREIGN KEY (product_id) REFERENCES products(id),
                UNIQUE(user_id, product_id)
            )
        """)

        connection.commit()

    finally:
        connection.close()


def add_product(name, category, description, price, quantity):
    connection = connect_db()

    try:
        cursor = connection.execute("""
            INSERT INTO products
            (name, category, description, price, quantity)
            VALUES (?, ?, ?, ?, ?)
        """, (name, category, description, price, quantity))

        product_id = cursor.lastrowid
        connection.commit()

        return product_id

    finally:
        connection.close()


def get_products():
    connection = connect_db()

    try:
        products = connection.execute("""
            SELECT * FROM products
            ORDER BY id DESC
        """).fetchall()

        return [dict(product) for product in products]

    finally:
        connection.close()


def get_product_by_id(product_id):
    connection = connect_db()

    try:
        product = connection.execute("""
            SELECT * FROM products
            WHERE id = ?
        """, (product_id,)).fetchone()

        return dict(product) if product else None

    finally:
        connection.close()


def update_product(
    product_id,
    name,
    category,
    description,
    price,
    quantity
):
    connection = connect_db()

    try:
        cursor = connection.execute("""
            UPDATE products
            SET name = ?,
                category = ?,
                description = ?,
                price = ?,
                quantity = ?
            WHERE id = ?
        """, (
            name,
            category,
            description,
            price,
            quantity,
            product_id
        ))

        connection.commit()

        return cursor.rowcount > 0

    finally:
        connection.close()


def delete_product(product_id):
    connection = connect_db()

    try:
        cursor = connection.execute("""
            DELETE FROM products
            WHERE id = ?
        """, (product_id,))

        connection.commit()

        return cursor.rowcount > 0

    finally:
        connection.close()


def add_user(phone_number, full_name):
    connection = connect_db()

    try:
        cursor = connection.execute("""
            INSERT INTO users
            (phone_number, full_name, role)
            VALUES (?, ?, 'customer')
        """, (phone_number, full_name))

        user_id = cursor.lastrowid
        connection.commit()

        return user_id

    finally:
        connection.close()


def get_user_by_phone(phone_number):
    connection = connect_db()

    try:
        user = connection.execute("""
            SELECT * FROM users
            WHERE phone_number = ?
        """, (phone_number,)).fetchone()

        return dict(user) if user else None

    finally:
        connection.close()


def get_user_by_id(user_id):
    connection = connect_db()

    try:
        user = connection.execute("""
            SELECT * FROM users
            WHERE id = ?
        """, (user_id,)).fetchone()

        return dict(user) if user else None

    finally:
        connection.close()


def set_user_password(user_id, password_hash):
    connection = connect_db()

    try:
        cursor = connection.execute("""
            UPDATE users
            SET password_hash = ?
            WHERE id = ?
        """, (password_hash, user_id))

        connection.commit()

        return cursor.rowcount > 0

    finally:
        connection.close()


def get_user_password_hash(phone_number):
    connection = connect_db()

    try:
        user = connection.execute("""
            SELECT password_hash
            FROM users
            WHERE phone_number = ?
        """, (phone_number,)).fetchone()

        if not user:
            return None

        return user["password_hash"]

    finally:
        connection.close()


def get_database_stats():
    connection = connect_db()

    try:
        product_count = connection.execute(
            "SELECT COUNT(*) FROM products"
        ).fetchone()[0]

        user_count = connection.execute(
            "SELECT COUNT(*) FROM users"
        ).fetchone()[0]

        return {
            "products": product_count,
            "users": user_count
        }

    finally:
        connection.close()


def add_favorite(user_id, product_id):
    connection = connect_db()

    try:
        user = connection.execute("""
            SELECT id FROM users
            WHERE id = ?
        """, (user_id,)).fetchone()

        if not user:
            raise ValueError("کاربر پیدا نشد.")

        product = connection.execute("""
            SELECT id FROM products
            WHERE id = ?
        """, (product_id,)).fetchone()

        if not product:
            raise ValueError("محصول پیدا نشد.")

        connection.execute("""
            INSERT OR IGNORE INTO favorites
            (user_id, product_id)
            VALUES (?, ?)
        """, (user_id, product_id))

        connection.commit()

        return True

    except Exception:
        connection.rollback()
        raise

    finally:
        connection.close()


def remove_favorite(user_id, product_id):
    connection = connect_db()

    try:
        cursor = connection.execute("""
            DELETE FROM favorites
            WHERE user_id = ? AND product_id = ?
        """, (user_id, product_id))

        connection.commit()

        return cursor.rowcount > 0

    except Exception:
        connection.rollback()
        raise

    finally:
        connection.close()


def get_user_favorites(user_id):
    connection = connect_db()

    try:
        favorites = connection.execute("""
            SELECT
                products.*,
                favorites.id AS favorite_id,
                favorites.created_at AS favorite_created_at
            FROM favorites
            INNER JOIN products
                ON products.id = favorites.product_id
            WHERE favorites.user_id = ?
            ORDER BY favorites.created_at DESC
        """, (user_id,)).fetchall()

        return [dict(product) for product in favorites]

    finally:
        connection.close()


def create_order(user_id, items):
    connection = connect_db()

    try:
        user = connection.execute(
            "SELECT id FROM users WHERE id = ?",
            (user_id,)
        ).fetchone()

        if not user:
            raise ValueError("کاربر پیدا نشد.")

        total_price = 0
        order_products = []

        for item in items:
            product_id = item["product_id"]
            quantity = item["quantity"]

            if quantity <= 0:
                raise ValueError(
                    "تعداد محصول باید بیشتر از صفر باشد."
                )

            product = connection.execute(
                "SELECT * FROM products WHERE id = ?",
                (product_id,)
            ).fetchone()

            if not product:
                raise ValueError(
                    f"محصول با شناسه {product_id} پیدا نشد."
                )

            if product["quantity"] < quantity:
                raise ValueError(
                    f"موجودی محصول {product['name']} کافی نیست."
                )

            unit_price = product["price"]
            item_total = unit_price * quantity
            total_price += item_total

            order_products.append({
                "product_id": product_id,
                "product_name": product["name"],
                "quantity": quantity,
                "unit_price": unit_price,
                "total_price": item_total
            })

        cursor = connection.execute("""
            INSERT INTO orders (user_id, total_price, status)
            VALUES (?, ?, 'pending')
        """, (user_id, total_price))

        order_id = cursor.lastrowid

        for item in order_products:
            connection.execute("""
                INSERT INTO order_items (
                    order_id,
                    product_id,
                    product_name,
                    quantity,
                    unit_price,
                    total_price
                )
                VALUES (?, ?, ?, ?, ?, ?)
            """, (
                order_id,
                item["product_id"],
                item["product_name"],
                item["quantity"],
                item["unit_price"],
                item["total_price"]
            ))

            connection.execute("""
                UPDATE products
                SET quantity = quantity - ?
                WHERE id = ?
            """, (
                item["quantity"],
                item["product_id"]
            ))

        connection.commit()

        return {
            "order_id": order_id,
            "user_id": user_id,
            "total_price": total_price,
            "status": "pending",
            "items": order_products
        }

    except Exception:
        connection.rollback()
        raise

    finally:
        connection.close()


def get_user_orders(user_id):
    connection = connect_db()

    try:
        orders = connection.execute("""
            SELECT
                id,
                user_id,
                total_price,
                status,
                created_at
            FROM orders
            WHERE user_id = ?
            ORDER BY created_at DESC, id DESC
        """, (user_id,)).fetchall()

        result = []

        for order in orders:
            order_data = dict(order)

            items = connection.execute("""
                SELECT
                    product_id,
                    product_name,
                    quantity,
                    unit_price,
                    total_price
                FROM order_items
                WHERE order_id = ?
            """, (order["id"],)).fetchall()

            order_data["items"] = [
                dict(item) for item in items
            ]

            result.append(order_data)

        return result

    finally:
        connection.close()


def get_all_orders():
    connection = connect_db()

    try:
        orders = connection.execute("""
            SELECT
                orders.id,
                orders.user_id,
                users.full_name,
                users.phone_number,
                orders.total_price,
                orders.status,
                orders.created_at
            FROM orders
            JOIN users ON users.id = orders.user_id
            ORDER BY orders.created_at DESC, orders.id DESC
        """).fetchall()

        result = []

        for order in orders:
            order_data = dict(order)

            items = connection.execute("""
                SELECT
                    product_id,
                    product_name,
                    quantity,
                    unit_price,
                    total_price
                FROM order_items
                WHERE order_id = ?
            """, (order["id"],)).fetchall()

            order_data["items"] = [
                dict(item) for item in items
            ]

            result.append(order_data)

        return result

    finally:
        connection.close()


def update_order_status(order_id, status):
    allowed_statuses = [
        "pending",
        "confirmed",
        "shipped",
        "delivered",
        "cancelled"
    ]

    if status not in allowed_statuses:
        raise ValueError("وضعیت سفارش معتبر نیست.")

    connection = connect_db()

    try:
        connection.execute("BEGIN IMMEDIATE")

        order = connection.execute("""
            SELECT id, status
            FROM orders
            WHERE id = ?
        """, (order_id,)).fetchone()

        if not order:
            return False

        old_status = order["status"]

        if old_status == status:
            connection.commit()
            return True

        items = connection.execute("""
            SELECT product_id, quantity
            FROM order_items
            WHERE order_id = ?
        """, (order_id,)).fetchall()

        if old_status != "cancelled" and status == "cancelled":
            for item in items:
                cursor = connection.execute("""
                    UPDATE products
                    SET quantity = quantity + ?
                    WHERE id = ?
                """, (
                    item["quantity"],
                    item["product_id"]
                ))

                if cursor.rowcount == 0:
                    raise ValueError(
                        "یکی از محصولات سفارش در انبار پیدا نشد."
                    )

        elif old_status == "cancelled" and status != "cancelled":
            for item in items:
                cursor = connection.execute("""
                    UPDATE products
                    SET quantity = quantity - ?
                    WHERE id = ? AND quantity >= ?
                """, (
                    item["quantity"],
                    item["product_id"],
                    item["quantity"]
                ))

                if cursor.rowcount == 0:
                    product = connection.execute("""
                        SELECT id FROM products
                        WHERE id = ?
                    """, (item["product_id"],)).fetchone()

                    if not product:
                        raise ValueError(
                            "یکی از محصولات سفارش در انبار پیدا نشد."
                        )

                    raise ValueError(
                        "موجودی یکی از محصولات برای فعال‌سازی سفارش کافی نیست."
                    )

        connection.execute("""
            UPDATE orders
            SET status = ?
            WHERE id = ?
        """, (status, order_id))

        connection.commit()
        return True

    except Exception:
        connection.rollback()
        raise

    finally:
        connection.close()
