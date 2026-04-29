from flask import request, jsonify
from decimal import Decimal, InvalidOperation
from sqlalchemy.exc import IntegrityError


def create_product():
    """
    Create a new product and its initial inventory record.
    Both inserts happen inside a single atomic transaction.
    """

    # ── 1. Validate request body exists ──────────────────────────
    data = request.get_json()
    if not data:
        return jsonify({"error": "Request body is missing or not valid JSON"}), 400

    # ── 2. Validate all required fields are present ───────────────
    required = ['name', 'sku', 'price', 'warehouse_id', 'initial_quantity']
    missing  = [f for f in required if f not in data]
    if missing:
        return jsonify({"error": f"Missing fields: {missing}"}), 400

    # ── 3. Safe type-cast price to Decimal ────────────────────────
    try:
        price = Decimal(str(data['price']))
        if price < 0:
            raise ValueError("Price cannot be negative")
    except (InvalidOperation, ValueError) as e:
        return jsonify({"error": f"Invalid price: {e}"}), 400

    # ── 4. Enforce SKU uniqueness before inserting ────────────────
    if Product.query.filter_by(sku=data['sku']).first():
        return jsonify({"error": f"SKU '{data['sku']}' already exists"}), 409

    # ── 5. Single atomic transaction ──────────────────────────────
    try:
        product = Product(
            name  = data['name'],
            sku   = data['sku'],
            price = price,
        )
        db.session.add(product)
        db.session.flush()

        inventory = Inventory(
            product_id   = product.id,
            warehouse_id = data['warehouse_id'],
            quantity     = int(data['initial_quantity']),
        )
        db.session.add(inventory)

        db.session.commit()

        return jsonify({
            "message":    "Product created successfully",
            "product_id": product.id
        }), 201

    except IntegrityError:
        db.session.rollback()
        return jsonify({"error": "Database integrity error. SKU may already exist."}), 409

    except Exception:
        db.session.rollback()
        return jsonify({"error": "Unexpected server error"}), 500