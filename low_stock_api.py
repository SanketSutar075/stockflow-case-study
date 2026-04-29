from flask import jsonify
from sqlalchemy import text
from datetime import datetime, timedelta


def get_low_stock_alerts(company_id):
    """
    GET /api/companies/{company_id}/alerts/low-stock
    """

    # ── Validate company exists ───────────────────────────────────
    company = Company.query.get(company_id)
    if not company:
        return jsonify({"error": "Company not found"}), 404

    thirty_days_ago = datetime.utcnow() - timedelta(days=30)

    # ── Single SQL query — aggregation done in DB ────────────────
    query = text("""
        SELECT
            p.id                    AS product_id,
            p.name                  AS product_name,
            p.sku                   AS sku,
            w.id                    AS warehouse_id,
            w.name                  AS warehouse_name,
            inv.quantity            AS current_stock,
            p.low_stock_threshold   AS threshold,
            s.id                    AS supplier_id,
            s.name                  AS supplier_name,
            s.contact_email         AS supplier_email,

            COALESCE(
                ABS(
                    SUM(
                        CASE
                            WHEN it.transaction_type = 'sale'
                                 AND it.created_at >= :thirty_days_ago
                            THEN it.quantity_change
                            ELSE 0
                        END
                    )
                ) / 30.0,
                0
            ) AS avg_daily_sales

        FROM products p
        JOIN inventory inv ON inv.product_id = p.id
        JOIN warehouses w ON w.id = inv.warehouse_id
        LEFT JOIN suppliers s ON s.id = p.supplier_id
        JOIN inventory_transactions it ON it.inventory_id = inv.id

        WHERE
            p.company_id            = :company_id
            AND p.is_active         = TRUE
            AND w.is_active         = TRUE
            AND inv.quantity        < p.low_stock_threshold
            AND it.transaction_type = 'sale'
            AND it.created_at       >= :thirty_days_ago

        GROUP BY
            p.id, p.name, p.sku,
            w.id, w.name,
            inv.quantity, p.low_stock_threshold,
            s.id, s.name, s.contact_email

        ORDER BY
            (inv.quantity::FLOAT / NULLIF(p.low_stock_threshold, 0)) ASC
    """)

    rows = db.session.execute(query, {
        "company_id": company_id,
        "thirty_days_ago": thirty_days_ago,
    }).fetchall()

    alerts = []
    for row in rows:

        if row.avg_daily_sales and row.avg_daily_sales > 0:
            days_until_stockout = round(row.current_stock / row.avg_daily_sales)
        else:
            days_until_stockout = None

        alerts.append({
            "product_id": row.product_id,
            "product_name": row.product_name,
            "sku": row.sku,
            "warehouse_id": row.warehouse_id,
            "warehouse_name": row.warehouse_name,
            "current_stock": row.current_stock,
            "threshold": row.threshold,
            "days_until_stockout": days_until_stockout,
            "supplier": {
                "id": row.supplier_id,
                "name": row.supplier_name,
                "contact_email": row.supplier_email,
            } if row.supplier_id else None,
        })

    return jsonify({
        "alerts": alerts,
        "total_alerts": len(alerts),
    }), 200