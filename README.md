# Online Food Ordering System
### Database Management System — Semester Project
**Riphah International University Islamabad | Spring 2026**

---

## 📋 Project Overview

A fully normalized relational database system for managing online food ordering. The system handles customers, restaurants, menus, orders, deliveries, payments, and reviews — all implemented in MySQL.

| Detail        | Info |
|--------       |------|
| **Course**    | Database Management System |
| **Instructor** | Mr. Ihtisham Ullah |
| **University** | Riphah International University, I-14 Islamabad |
| **Session**   | Spring 2026 |

---

## 🗂️ Repository Contents

```
📁 Online-Food-Ordering-System/
├── 📄 food_ordering_mysql.sql   ← Complete database script
├── 📄 README.md                 ← This file
└── 📄 report.pdf                ← Final project report
```

---

## 🛠️ Technologies Used

- **Database:** MySQL 8.0+
- **Tool:** MySQL Workbench
- **Language:** SQL (DDL, DML,)

---

## 🚀 How to Run

### Prerequisites
- MySQL 8.0 or higher installed
- MySQL Workbench (recommended) or any MySQL client

### Steps to run

**1. Open MySQL Workbench** and connect to your local server.

**2. Open the script:**
```
File → Open SQL Script → select food_ordering_mysql.sql
```

**3. Run the script:**

**4. Verify setup:**
```sql
USE food_ordering_db;
SHOW TABLES;
```

You should see 10 tables listed.

---

## 🗃️ Database Schema

The system consists of **10 tables** normalized to **3NF**:

| Table        | Description |
|----------    |-------------|
| `Customer`   | Registered users who place orders |
| `Restaurant` | Food providers on the platform |
| `Category`   | Menu categories per restaurant |
| `MenuItem`   | Individual food items with pricing |
| `Orders`     | Food orders placed by customers |
| `OrderItem`  | Line items within each order |
| `DeliveryAgent` | Personnel handling deliveries |
| `Delivery`   | Delivery assignments and tracking |
| `Payment`    | Payment records per order |
| `Review`     | Customer ratings and comments |

---

## ⚙️ Features Implemented

### ✅ Constraints
- PRIMARY KEY on all tables
- FOREIGN KEY with referential integrity
- UNIQUE on email, phone, transaction_id
- NOT NULL on all critical fields
- CHECK constraints on price, status, rating, quantity

### ✅ Triggers (5)
| Trigger | Event | Purpose |
|---------|-------|---------|
| `trg_calc_subtotal` | BEFORE INSERT on OrderItem | Auto-calculate subtotal |
| `trg_order_total_insert` | AFTER INSERT on OrderItem | Auto-update order total |
| `trg_order_total_delete` | AFTER DELETE on OrderItem | Auto-reduce order total |
| `trg_validate_review` | BEFORE INSERT on Review | Block reviews without delivered order |
| `trg_check_availability` | BEFORE INSERT on OrderItem | Block unavailable items |

### ✅ Stored Procedures (3)
| Procedure | Purpose |
|-----------|---------|
| `sp_place_order` | Place a new order |
| `sp_cancel_order` | Cancel an existing order |
| `sp_assign_delivery` | Assign agent and update statuses |

### ✅ Views (5)
| View | Purpose |
|------|---------|
| `vw_order_history` | Full order history per customer |
| `vw_restaurant_revenue` | Monthly revenue per restaurant |
| `vw_delivery_performance` | Agent performance and avg delivery time |
| `vw_top_menu_items` | Best-selling items ranked by orders |
| `vw_customer_summary` | Total spending and order count per customer |

### ✅ Advanced Queries (15)
- 5-table JOIN for full order details
- Revenue per restaurant with GROUP BY
- Top 5 best-selling items
- Customers who never placed an order (NOT IN subquery)
- Orders above average value (subquery)
- Monthly order trends
- Average delivery time per agent
- Restaurants ranked by rating
- Most expensive item per restaurant (correlated subquery)
- Payment method distribution
- Items never ordered
- Active orders report
- Customer spending report (via view)
- Delivered orders history (via view)
- Delivery performance report (via view)

---

## 📊 Sample Data

| Table | Records |
|-------|---------|
| Customer | 5 |
| Restaurant | 5 |
| DeliveryAgent | 5 |
| Category | 13 |
| MenuItem | 26 |
| Orders | 10 |
| OrderItem | 18 |
| Payment | 6 |
| Delivery | 6 |
| Review | 5 |

---

## 🧪 Quick Test Queries

After running the script, test with:

```sql
-- View all customers
SELECT * FROM Customer;

-- View all orders with customer names
SELECT * FROM vw_order_history;

-- Top selling items
SELECT * FROM vw_top_menu_items LIMIT 5;

-- Revenue per restaurant
SELECT * FROM vw_restaurant_revenue;

-- Test stored procedure
CALL sp_place_order(1, 2, 'Extra sauce', @order_id);
SELECT @order_id;
```

---

## 📁 Normalization Summary

| Normal Form | Applied |
|-------------|---------|
| 1NF | Atomic values, no repeating groups |
| 2NF | No partial dependencies |
| 3NF | No transitive dependencies |

---

## 👤 Author

**Name:** RASHID    
**University:** Riphah International University, Islamabad  
**Semester:** 5th | Spring 2026
