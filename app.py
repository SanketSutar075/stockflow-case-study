from flask import Flask
from product_api import create_product
from low_stock_api import get_low_stock_alerts

app = Flask(__name__)

# -------------------------------
# ROUTES
# -------------------------------

# Create Product API
app.add_url_rule(
    '/api/products',
    'create_product',
    create_product,
    methods=['POST']
)

# Low Stock Alerts API
app.add_url_rule(
    '/api/companies/<int:company_id>/alerts/low-stock',
    'get_low_stock_alerts',
    get_low_stock_alerts,
    methods=['GET']
)

# -------------------------------
# RUN APP
# -------------------------------
if __name__ == "__main__":
    app.run(debug=True)