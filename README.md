# StockFlow Case Study

## Overview

This project implements a backend system for StockFlow, a multi-tenant inventory management platform.  
The solution focuses on clean architecture, data consistency, and scalability.

---

## Tech Stack

- Python (Flask)
- PostgreSQL (Schema Design)
- SQLAlchemy (assumed ORM)

---

## Project Structure

stockflow-case-study/
├── app.py
├── product_api.py
├── low_stock_api.py
├── schema.sql
├── README.md

---

## Part 1 — Product Creation API

Endpoint:
POST /api/products

Features:
- Input validation
- SKU uniqueness enforcement
- Decimal price handling
- Atomic transaction (product + inventory)
- Proper HTTP status codes

---

## Part 2 — Database Design

The database is designed for a multi-tenant SaaS system.

Key Features:
- Company-based data isolation
- SKU uniqueness per company
- Separate inventory table for multi-warehouse support
- Inventory transaction log for audit and analytics
- Bundle product support

Tables:
- companies
- warehouses
- products
- inventory
- suppliers
- inventory_transactions
- bundle_items

---

## Part 3 — Low Stock Alert API

Endpoint:
GET /api/companies/{company_id}/alerts/low-stock

Features:
- Detects products below threshold
- Uses SQL aggregation for performance
- Calculates average daily sales (last 30 days)
- Estimates days until stockout
- Includes supplier details

---

## Design Decisions

- Modular API structure (separation of concerns)
- Database-first design approach
- Use of SQL for efficient aggregation
- Atomic transactions to maintain consistency

---

## Assumptions

- ORM models (Product, Inventory, Company) are pre-defined
- Database connection is configured externally
- Authentication is out of scope

---

## Conclusion

This solution prioritizes correctness, scalability, and real-world applicability.  
The system is designed to handle multi-warehouse inventory tracking efficiently.