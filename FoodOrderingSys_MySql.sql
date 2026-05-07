-- ============================================================
--  ONLINE FOOD ORDERING SYSTEM 
-- ============================================================
--  1: DATABASE SETUP
-- ============================================================

CREATE DATABASE food_ordering_db;
USE food_ordering_db;

-- ============================================================
--  2: CREATE TABLES (Normalized to 3NF)
-- ============================================================

-- -----------------------------------------------
-- 2.1 CUSTOMER
-- -----------------------------------------------
CREATE TABLE Customer (
    customer_id   INT            AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100)   NOT NULL,
    email         VARCHAR(150)   NOT NULL UNIQUE,
    phone         VARCHAR(20)    NOT NULL,
    address       VARCHAR(255)   NOT NULL,
    created_date  DATETIME       DEFAULT NOW(),
    CONSTRAINT chk_cust_email CHECK (email LIKE '%@%.%')
);

-- -----------------------------------------------
-- 2.2 RESTAURANT
-- -----------------------------------------------
CREATE TABLE Restaurant (
    restaurant_id  INT           AUTO_INCREMENT PRIMARY KEY,
    name           VARCHAR(150)  NOT NULL,
    location       VARCHAR(255)  NOT NULL,
    contact        VARCHAR(20)   NOT NULL,
    opening_time   VARCHAR(10)   NOT NULL,
    closing_time   VARCHAR(10)   NOT NULL,
    is_active      CHAR(1)       DEFAULT 'Y' NOT NULL,
    CONSTRAINT chk_rest_active CHECK (is_active IN ('Y', 'N'))
);

-- -----------------------------------------------
-- 2.3 DELIVERYAGENT
-- -----------------------------------------------
CREATE TABLE DeliveryAgent (
    agent_id      INT           AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100)  NOT NULL,
    phone         VARCHAR(20)   NOT NULL UNIQUE,
    vehicle_type  VARCHAR(50)   NOT NULL,
    status        VARCHAR(20)   DEFAULT 'Available' NOT NULL,
    CONSTRAINT chk_agent_status CHECK (status IN ('Available', 'On Delivery', 'Off Duty'))
);

-- -----------------------------------------------
-- 2.4 CATEGORY
-- -----------------------------------------------
CREATE TABLE Category (
    category_id    INT           AUTO_INCREMENT PRIMARY KEY,
    restaurant_id  INT           NOT NULL,
    category_name  VARCHAR(100)  NOT NULL,
    CONSTRAINT fk_cat_restaurant FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant(restaurant_id) ON DELETE CASCADE
);

-- -----------------------------------------------
-- 2.5 MENUITEM
-- -----------------------------------------------
CREATE TABLE MenuItem (
    item_id        INT            AUTO_INCREMENT PRIMARY KEY,
    category_id    INT            NOT NULL,
    restaurant_id  INT            NOT NULL,
    name           VARCHAR(150)   NOT NULL,
    description    VARCHAR(300),
    price          DECIMAL(8,2)   NOT NULL,
    is_available   CHAR(1)        DEFAULT 'Y' NOT NULL,
    CONSTRAINT fk_item_category   FOREIGN KEY (category_id)   REFERENCES Category(category_id),
    CONSTRAINT fk_item_restaurant FOREIGN KEY (restaurant_id) REFERENCES Restaurant(restaurant_id),
    CONSTRAINT chk_item_price     CHECK (price > 0),
    CONSTRAINT chk_item_avail     CHECK (is_available IN ('Y', 'N'))
);

-- -----------------------------------------------
-- 2.6 ORDERS
-- -----------------------------------------------
CREATE TABLE Orders (
    order_id       INT           AUTO_INCREMENT PRIMARY KEY,
    customer_id    INT           NOT NULL,
    restaurant_id  INT           NOT NULL,
    order_date     DATETIME      DEFAULT NOW(),
    status         VARCHAR(30)   DEFAULT 'Pending' NOT NULL,
    total_amount   DECIMAL(10,2) DEFAULT 0 NOT NULL,
    delivery_note  VARCHAR(300),
    CONSTRAINT fk_ord_customer   FOREIGN KEY (customer_id)   REFERENCES Customer(customer_id),
    CONSTRAINT fk_ord_restaurant FOREIGN KEY (restaurant_id) REFERENCES Restaurant(restaurant_id),
    CONSTRAINT chk_ord_status    CHECK (status IN (
        'Pending', 'Confirmed', 'Preparing', 'Out for Delivery', 'Delivered', 'Cancelled'
    )),
    CONSTRAINT chk_ord_amount CHECK (total_amount >= 0)
);

-- -----------------------------------------------
-- 2.7 ORDERITEM
-- -----------------------------------------------
CREATE TABLE OrderItem (
    order_item_id  INT            AUTO_INCREMENT PRIMARY KEY,
    order_id       INT            NOT NULL,
    item_id        INT            NOT NULL,
    quantity       INT            NOT NULL,
    unit_price     DECIMAL(8,2)   NOT NULL,
    subtotal       DECIMAL(10,2)  NOT NULL,
    CONSTRAINT fk_oi_order  FOREIGN KEY (order_id) REFERENCES Orders(order_id) ON DELETE CASCADE,
    CONSTRAINT fk_oi_item   FOREIGN KEY (item_id)  REFERENCES MenuItem(item_id),
    CONSTRAINT chk_oi_qty   CHECK (quantity >= 1),
    CONSTRAINT chk_oi_price CHECK (unit_price > 0),
    CONSTRAINT chk_oi_sub   CHECK (subtotal > 0)
);

-- -----------------------------------------------
-- 2.8 PAYMENT
-- -----------------------------------------------
CREATE TABLE Payment (
    payment_id      INT            AUTO_INCREMENT PRIMARY KEY,
    order_id        INT            NOT NULL UNIQUE,
    payment_method  VARCHAR(30)    NOT NULL,
    amount          DECIMAL(10,2)  NOT NULL,
    transaction_id  VARCHAR(100)   UNIQUE,
    payment_status  VARCHAR(20)    DEFAULT 'Pending' NOT NULL,
    payment_date    DATETIME       DEFAULT NOW(),
    CONSTRAINT fk_pay_order   FOREIGN KEY (order_id) REFERENCES Orders(order_id),
    CONSTRAINT chk_pay_method CHECK (payment_method IN ('Cash', 'Card', 'Wallet')),
    CONSTRAINT chk_pay_status CHECK (payment_status IN ('Pending', 'Completed', 'Failed', 'Refunded')),
    CONSTRAINT chk_pay_amount CHECK (amount > 0)
);

-- -----------------------------------------------
-- 2.9 DELIVERY
-- -----------------------------------------------
CREATE TABLE Delivery (
    delivery_id      INT          AUTO_INCREMENT PRIMARY KEY,
    order_id         INT          NOT NULL UNIQUE,
    agent_id         INT          NOT NULL,
    assigned_time    DATETIME     DEFAULT NOW(),
    delivered_time   DATETIME,
    delivery_status  VARCHAR(30)  DEFAULT 'Assigned' NOT NULL,
    CONSTRAINT fk_del_order FOREIGN KEY (order_id) REFERENCES Orders(order_id),
    CONSTRAINT fk_del_agent FOREIGN KEY (agent_id) REFERENCES DeliveryAgent(agent_id),
    CONSTRAINT chk_del_status CHECK (delivery_status IN (
        'Assigned', 'Picked Up', 'On the Way', 'Delivered', 'Failed'
    ))
);

-- -----------------------------------------------
-- 2.10 REVIEW
-- -----------------------------------------------
CREATE TABLE Review (
    review_id      INT           AUTO_INCREMENT PRIMARY KEY,
    customer_id    INT           NOT NULL,
    restaurant_id  INT           NOT NULL,
    item_id        INT,
    rating         DECIMAL(2,1)  NOT NULL,
    comment        VARCHAR(500),
    review_date    DATETIME      DEFAULT NOW(),
    CONSTRAINT fk_rev_customer   FOREIGN KEY (customer_id)   REFERENCES Customer(customer_id),
    CONSTRAINT fk_rev_restaurant FOREIGN KEY (restaurant_id) REFERENCES Restaurant(restaurant_id),
    CONSTRAINT fk_rev_item       FOREIGN KEY (item_id)       REFERENCES MenuItem(item_id),
    CONSTRAINT chk_rev_rating    CHECK (rating BETWEEN 1 AND 5)
);


-- ============================================================
--  3: TRIGGERS
-- ============================================================

DELIMITER $$

-- -----------------------------------------------
-- 3.1 Auto-calculate subtotal before OrderItem insert
-- -----------------------------------------------
CREATE TRIGGER trg_calc_subtotal
BEFORE INSERT ON OrderItem
FOR EACH ROW
BEGIN
    SET NEW.subtotal = NEW.quantity * NEW.unit_price;
END$$

-- -----------------------------------------------
-- 3.2 Auto-update order total when OrderItem is inserted
-- -----------------------------------------------
CREATE TRIGGER trg_order_total_insert
AFTER INSERT ON OrderItem
FOR EACH ROW
BEGIN
    UPDATE Orders
    SET total_amount = total_amount + NEW.subtotal
    WHERE order_id = NEW.order_id;
END$$

-- -----------------------------------------------
-- 3.3 Auto-update order total when OrderItem is deleted
-- -----------------------------------------------
CREATE TRIGGER trg_order_total_delete
AFTER DELETE ON OrderItem
FOR EACH ROW
BEGIN
    UPDATE Orders
    SET total_amount = total_amount - OLD.subtotal
    WHERE order_id = OLD.order_id;
END$$

-- -----------------------------------------------
-- 3.4 Prevent review if no delivered order exists
-- -----------------------------------------------
CREATE TRIGGER trg_validate_review
BEFORE INSERT ON Review
FOR EACH ROW
BEGIN
    DECLARE v_count INT;
    SELECT COUNT(*) INTO v_count
    FROM Orders
    WHERE customer_id   = NEW.customer_id
      AND restaurant_id = NEW.restaurant_id
      AND status        = 'Delivered';

    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Review not allowed: No delivered order found from this restaurant.';
    END IF;
END$$

-- -----------------------------------------------
-- 3.5 Prevent ordering unavailable menu items
-- -----------------------------------------------
CREATE TRIGGER trg_check_availability
BEFORE INSERT ON OrderItem
FOR EACH ROW
BEGIN
    DECLARE v_avail CHAR(1);
    SELECT is_available INTO v_avail
    FROM MenuItem WHERE item_id = NEW.item_id;

    IF v_avail = 'N' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot add item: Menu item is currently unavailable.';
    END IF;
END$$

DELIMITER ;


-- ============================================================
--  4: STORED PROCEDURES
-- ============================================================

DELIMITER $$

-- -----------------------------------------------
-- 4.1 Place Order
-- -----------------------------------------------
CREATE PROCEDURE sp_place_order (
    IN  p_customer_id   INT,
    IN  p_restaurant_id INT,
    IN  p_note          VARCHAR(300),
    OUT p_order_id      INT
)
BEGIN
    INSERT INTO Orders (customer_id, restaurant_id, delivery_note)
    VALUES (p_customer_id, p_restaurant_id, p_note);
    SET p_order_id = LAST_INSERT_ID();
    SELECT CONCAT('Order placed successfully. Order ID: ', p_order_id) AS message;
END$$

-- -----------------------------------------------
-- 4.2 Cancel Order
-- -----------------------------------------------
CREATE PROCEDURE sp_cancel_order (
    IN p_order_id INT
)
BEGIN
    DECLARE v_status VARCHAR(30);
    SELECT status INTO v_status FROM Orders WHERE order_id = p_order_id;

    IF v_status IN ('Delivered', 'Cancelled') THEN
        SELECT CONCAT('Cannot cancel: Order is already ', v_status) AS message;
    ELSE
        UPDATE Orders SET status = 'Cancelled' WHERE order_id = p_order_id;
        SELECT CONCAT('Order ', p_order_id, ' cancelled successfully.') AS message;
    END IF;
END$$

-- -----------------------------------------------
-- 4.3 Assign Delivery Agent
-- -----------------------------------------------
CREATE PROCEDURE sp_assign_delivery (
    IN  p_order_id    INT,
    IN  p_agent_id    INT,
    OUT p_delivery_id INT
)
BEGIN
    DECLARE v_agent_status VARCHAR(20);
    SELECT status INTO v_agent_status FROM DeliveryAgent WHERE agent_id = p_agent_id;

    IF v_agent_status != 'Available' THEN
        SELECT CONCAT('Agent not available. Status: ', v_agent_status) AS message;
    ELSE
        INSERT INTO Delivery (order_id, agent_id) VALUES (p_order_id, p_agent_id);
        SET p_delivery_id = LAST_INSERT_ID();

        UPDATE DeliveryAgent SET status = 'On Delivery'       WHERE agent_id = p_agent_id;
        UPDATE Orders         SET status = 'Out for Delivery' WHERE order_id = p_order_id;

        SELECT CONCAT('Delivery assigned. Delivery ID: ', p_delivery_id) AS message;
    END IF;
END$$

DELIMITER ;


-- ============================================================
--  5: VIEWS
-- ============================================================

-- -----------------------------------------------
-- 5.1 Customer Order History
-- -----------------------------------------------
CREATE VIEW vw_order_history AS
SELECT
    c.customer_id,
    c.name              AS customer_name,
    c.email,
    o.order_id,
    o.order_date,
    o.status            AS order_status,
    r.name              AS restaurant_name,
    o.total_amount,
    p.payment_method,
    p.payment_status
FROM Customer c
JOIN Orders o       ON c.customer_id   = o.customer_id
JOIN Restaurant r   ON o.restaurant_id = r.restaurant_id
LEFT JOIN Payment p ON o.order_id      = p.order_id;

-- -----------------------------------------------
-- 5.2 Restaurant Monthly Revenue
-- -----------------------------------------------
CREATE VIEW vw_restaurant_revenue AS
SELECT
    r.restaurant_id,
    r.name                              AS restaurant_name,
    DATE_FORMAT(o.order_date, '%Y-%m')  AS month,
    COUNT(o.order_id)                   AS total_orders,
    SUM(o.total_amount)                 AS total_revenue,
    ROUND(AVG(o.total_amount), 2)       AS avg_order_value
FROM Restaurant r
JOIN Orders o ON r.restaurant_id = o.restaurant_id
WHERE o.status = 'Delivered'
GROUP BY r.restaurant_id, r.name, DATE_FORMAT(o.order_date, '%Y-%m');

-- -----------------------------------------------
-- 5.3 Delivery Agent Performance
-- -----------------------------------------------
CREATE VIEW vw_delivery_performance AS
SELECT
    da.agent_id,
    da.name                 AS agent_name,
    da.vehicle_type,
    COUNT(d.delivery_id)    AS total_deliveries,
    SUM(CASE WHEN d.delivery_status = 'Delivered' THEN 1 ELSE 0 END) AS successful,
    SUM(CASE WHEN d.delivery_status = 'Failed'    THEN 1 ELSE 0 END) AS failed,
    ROUND(AVG(
        CASE WHEN d.delivered_time IS NOT NULL
        THEN TIMESTAMPDIFF(MINUTE, d.assigned_time, d.delivered_time)
        END
    ), 2)                   AS avg_delivery_minutes
FROM DeliveryAgent da
LEFT JOIN Delivery d ON da.agent_id = d.agent_id
GROUP BY da.agent_id, da.name, da.vehicle_type;

-- -----------------------------------------------
-- 5.4 Top Menu Items by Orders
-- -----------------------------------------------
CREATE VIEW vw_top_menu_items AS
SELECT
    mi.item_id,
    mi.name                 AS item_name,
    r.name                  AS restaurant_name,
    cat.category_name,
    mi.price,
    COUNT(oi.order_item_id) AS times_ordered,
    SUM(oi.quantity)        AS total_qty_sold,
    SUM(oi.subtotal)        AS total_revenue
FROM MenuItem mi
JOIN Restaurant r       ON mi.restaurant_id = r.restaurant_id
JOIN Category cat       ON mi.category_id   = cat.category_id
LEFT JOIN OrderItem oi  ON mi.item_id       = oi.item_id
GROUP BY mi.item_id, mi.name, r.name, cat.category_name, mi.price
ORDER BY times_ordered DESC;

-- -----------------------------------------------
-- 5.5 Customer Summary
-- -----------------------------------------------
CREATE VIEW vw_customer_summary AS
SELECT
    c.customer_id,
    c.name,
    c.email,
    COUNT(DISTINCT o.order_id)    AS total_orders,
    SUM(o.total_amount)           AS total_spent,
    ROUND(AVG(o.total_amount), 2) AS avg_order_value,
    MAX(o.order_date)             AS last_order_date
FROM Customer c
LEFT JOIN Orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.name, c.email;


-- ============================================================
--  SECTION 6: SAMPLE DATA
-- ============================================================

-- Customers
INSERT INTO Customer (name, email, phone, address) VALUES
('Ali Hassan',    'ali.hassan@gmail.com',    '0311-1234567', 'House 12, Block A, Islamabad'),
('Sara Khan',     'sara.khan@yahoo.com',     '0322-2345678', 'Flat 5, G-10, Islamabad'),
('Usman Tariq',   'usman.tariq@hotmail.com', '0333-3456789', 'Street 7, F-8, Islamabad'),
('Ayesha Noor',   'ayesha.noor@gmail.com',   '0344-4567890', 'House 3, I-8, Islamabad'),
('Bilal Mehmood', 'bilal.mehmood@gmail.com', '0355-5678901', 'Plot 22, G-13, Islamabad');

-- Restaurants
INSERT INTO Restaurant (name, location, contact, opening_time, closing_time) VALUES
('Pizza Palace',    'Blue Area, Islamabad',  '051-1112222', '10:00', '23:00'),
('Burger Barn',     'F-7 Markaz, Islamabad', '051-2223333', '11:00', '00:00'),
('Desi Dhaba',      'I-8 Markaz, Islamabad', '051-3334444', '08:00', '22:00'),
('Sushi Station',   'Centaurus, Islamabad',  '051-4445555', '12:00', '23:00'),
('Roll & Wrap Co.', 'G-11, Islamabad',       '051-5556666', '09:00', '21:00');

-- Delivery Agents
INSERT INTO DeliveryAgent (name, phone, vehicle_type, status) VALUES
('Kamran Ali',    '0311-9991111', 'Bike',    'Available'),
('Shahid Iqbal',  '0322-8882222', 'Bike',    'Available'),
('Zubair Khan',   '0333-7773333', 'Scooter', 'Available'),
('Faisal Raza',   '0344-6664444', 'Bike',    'Off Duty'),
('Nasir Mahmood', '0355-5555555', 'Car',     'Available');

-- Categories
INSERT INTO Category (restaurant_id, category_name) VALUES
(1, 'Pizzas'),   (1, 'Pastas'),  (1, 'Drinks'),
(2, 'Burgers'),  (2, 'Sides'),   (2, 'Drinks'),
(3, 'Karahi'),   (3, 'Biryani'), (3, 'Naan & Bread'),
(4, 'Sushi Rolls'), (4, 'Ramen'),
(5, 'Wraps'),    (5, 'Rolls');

-- Menu Items
INSERT INTO MenuItem (category_id, restaurant_id, name, description, price, is_available) VALUES
-- Pizza Palace
(1, 1, 'Margherita Pizza',    'Classic tomato and cheese',       850,  'Y'),
(1, 1, 'BBQ Chicken Pizza',   'Smoky BBQ with chicken chunks',   1100, 'Y'),
(1, 1, 'Pepperoni Pizza',     'Classic pepperoni slices',        1050, 'Y'),
(2, 1, 'Penne Arrabbiata',    'Spicy tomato penne',              750,  'Y'),
(2, 1, 'Fettuccine Alfredo',  'Creamy white sauce pasta',        800,  'Y'),
(3, 1, 'Soft Drink',          '330ml can',                       120,  'Y'),
-- Burger Barn
(4, 2, 'Classic Burger',      'Beef patty with lettuce',         650,  'Y'),
(4, 2, 'Double Smash Burger', 'Double beef smash patty',         950,  'Y'),
(4, 2, 'Crispy Chicken Burger','Fried chicken fillet',           750,  'Y'),
(5, 2, 'French Fries',        'Crispy salted fries',             300,  'Y'),
(5, 2, 'Onion Rings',         'Battered onion rings',            350,  'Y'),
(6, 2, 'Milkshake',           'Chocolate or vanilla',            400,  'Y'),
-- Desi Dhaba
(7, 3, 'Chicken Karahi',      'Traditional karahi style',        900,  'Y'),
(7, 3, 'Mutton Karahi',       'Slow-cooked mutton',              1400, 'Y'),
(8, 3, 'Chicken Biryani',     'Fragrant basmati biryani',        450,  'Y'),
(8, 3, 'Beef Biryani',        'Rich spiced beef biryani',        500,  'Y'),
(9, 3, 'Garlic Naan',         'Butter garlic naan',              80,   'Y'),
(9, 3, 'Tandoori Roti',       'Clay oven roti',                  40,   'Y'),
-- Sushi Station
(10, 4, 'Dragon Roll',        '8-piece spicy tuna roll',         1200, 'Y'),
(10, 4, 'California Roll',    '8-piece crab & avocado',          1000, 'Y'),
(11, 4, 'Chicken Ramen',      'Rich broth ramen',                900,  'Y'),
(11, 4, 'Miso Ramen',         'Classic miso broth',              850,  'N'),
-- Roll & Wrap Co.
(12, 5, 'Chicken Tikka Wrap', 'Grilled chicken tikka wrap',      550,  'Y'),
(12, 5, 'Beef Seekh Wrap',    'Minced beef seekh wrap',          600,  'Y'),
(13, 5, 'Egg Roll',           'Street-style egg roll',           200,  'Y'),
(13, 5, 'Paneer Roll',        'Spiced paneer roll',              280,  'Y');

-- Orders
INSERT INTO Orders (customer_id, restaurant_id, order_date, status, total_amount, delivery_note) VALUES
(1, 1, DATE_SUB(NOW(), INTERVAL 10 DAY), 'Delivered',        1970, 'Extra napkins please'),
(2, 2, DATE_SUB(NOW(), INTERVAL 8  DAY), 'Delivered',        1300, NULL),
(3, 3, DATE_SUB(NOW(), INTERVAL 6  DAY), 'Delivered',        970,  'No spicy'),
(4, 1, DATE_SUB(NOW(), INTERVAL 5  DAY), 'Delivered',        2150, NULL),
(1, 2, DATE_SUB(NOW(), INTERVAL 4  DAY), 'Delivered',        1450, NULL),
(5, 4, DATE_SUB(NOW(), INTERVAL 3  DAY), 'Out for Delivery', 2200, NULL),
(2, 3, DATE_SUB(NOW(), INTERVAL 2  DAY), 'Preparing',        900,  NULL),
(3, 5, DATE_SUB(NOW(), INTERVAL 1  DAY), 'Confirmed',        750,  NULL),
(4, 2, NOW(),                            'Pending',           0,    NULL),
(5, 1, DATE_SUB(NOW(), INTERVAL 15 DAY), 'Cancelled',         0,   NULL);

-- Order Items (triggers will auto-calc subtotal & update order total)
-- Order 1 — Pizza Palace
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (1, 1,  1, 850,  850);
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (1, 5,  1, 800,  800);
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (1, 6,  2, 120,  240);
-- Order 2 — Burger Barn
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (2, 8,  1, 950,  950);
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (2, 10, 1, 300,  300);
-- Order 3 — Desi Dhaba
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (3, 15, 1, 450,  450);
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (3, 17, 3, 80,   240);
-- Order 4 — Pizza Palace
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (4, 2,  1, 1100, 1100);
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (4, 3,  1, 1050, 1050);
-- Order 5 — Burger Barn
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (5, 9,  1, 750,  750);
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (5, 12, 1, 400,  400);
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (5, 10, 1, 300,  300);
-- Order 6 — Sushi Station
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (6, 19, 1, 1200, 1200);
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (6, 20, 1, 1000, 1000);
-- Order 7 — Desi Dhaba
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (7, 13, 1, 900,  900);
-- Order 8 — Roll & Wrap
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (8, 23, 1, 550,  550);
INSERT INTO OrderItem (order_id, item_id, quantity, unit_price, subtotal) VALUES (8, 25, 1, 200,  200);

-- Payments
INSERT INTO Payment (order_id, payment_method, amount, transaction_id, payment_status, payment_date) VALUES
(1, 'Card',   1970, 'TXN-001-2026', 'Completed', DATE_SUB(NOW(), INTERVAL 10 DAY)),
(2, 'Cash',   1300, NULL,           'Completed', DATE_SUB(NOW(), INTERVAL 8  DAY)),
(3, 'Wallet', 970,  'TXN-003-2026', 'Completed', DATE_SUB(NOW(), INTERVAL 6  DAY)),
(4, 'Card',   2150, 'TXN-004-2026', 'Completed', DATE_SUB(NOW(), INTERVAL 5  DAY)),
(5, 'Card',   1450, 'TXN-005-2026', 'Completed', DATE_SUB(NOW(), INTERVAL 4  DAY)),
(6, 'Wallet', 2200, 'TXN-006-2026', 'Pending',   DATE_SUB(NOW(), INTERVAL 3  DAY));

-- Deliveries
INSERT INTO Delivery (order_id, agent_id, assigned_time, delivered_time, delivery_status) VALUES
(1, 1, DATE_SUB(NOW(), INTERVAL 10 DAY), DATE_SUB(DATE_SUB(NOW(), INTERVAL 10 DAY), INTERVAL -35 MINUTE), 'Delivered'),
(2, 2, DATE_SUB(NOW(), INTERVAL 8  DAY), DATE_SUB(DATE_SUB(NOW(), INTERVAL 8  DAY), INTERVAL -28 MINUTE), 'Delivered'),
(3, 3, DATE_SUB(NOW(), INTERVAL 6  DAY), DATE_SUB(DATE_SUB(NOW(), INTERVAL 6  DAY), INTERVAL -42 MINUTE), 'Delivered'),
(4, 1, DATE_SUB(NOW(), INTERVAL 5  DAY), DATE_SUB(DATE_SUB(NOW(), INTERVAL 5  DAY), INTERVAL -31 MINUTE), 'Delivered'),
(5, 2, DATE_SUB(NOW(), INTERVAL 4  DAY), DATE_SUB(DATE_SUB(NOW(), INTERVAL 4  DAY), INTERVAL -25 MINUTE), 'Delivered'),
(6, 3, DATE_SUB(NOW(), INTERVAL 3  DAY), NULL,                                                             'On the Way');

-- Reviews (only for customers with delivered orders)
INSERT INTO Review (customer_id, restaurant_id, item_id, rating, comment) VALUES
(1, 1, 1,  4.5, 'Great pizza, fast delivery!'),
(2, 2, 8,  4.0, 'Burger was juicy and fresh.'),
(3, 3, 15, 5.0, 'Best biryani in Islamabad!'),
(4, 1, 2,  4.0, 'BBQ pizza was delicious.'),
(1, 2, 9,  3.5, 'Chicken burger was a bit dry.');


-- ============================================================
--  7: ADVANCED SQL QUERIES
-- ============================================================

-- -----------------------------------------------
-- Q1: Full Order Details — 5-table JOIN
-- -----------------------------------------------
SELECT
    c.name            AS customer_name,
    r.name            AS restaurant_name,
    o.order_id,
    o.order_date,
    o.status,
    mi.name           AS item_name,
    oi.quantity,
    oi.unit_price,
    oi.subtotal,
    o.total_amount
FROM Customer c
JOIN Orders    o  ON c.customer_id   = o.customer_id
JOIN Restaurant r ON o.restaurant_id = r.restaurant_id
JOIN OrderItem oi ON o.order_id      = oi.order_id
JOIN MenuItem  mi ON oi.item_id      = mi.item_id
ORDER BY o.order_id, mi.name;

-- -----------------------------------------------
-- Q2: Total Revenue Per Restaurant (Aggregation)
-- -----------------------------------------------
SELECT
    r.name                        AS restaurant_name,
    COUNT(DISTINCT o.order_id)    AS total_orders,
    SUM(o.total_amount)           AS total_revenue,
    ROUND(AVG(o.total_amount), 2) AS avg_order_value,
    MAX(o.total_amount)           AS highest_order
FROM Restaurant r
JOIN Orders o ON r.restaurant_id = o.restaurant_id
WHERE o.status = 'Delivered'
GROUP BY r.restaurant_id, r.name
ORDER BY total_revenue DESC;

-- -----------------------------------------------
-- Q3: Top 5 Best-Selling Menu Items
-- -----------------------------------------------
SELECT
    mi.name                 AS item_name,
    r.name                  AS restaurant_name,
    COUNT(oi.order_item_id) AS times_ordered,
    SUM(oi.quantity)        AS total_qty_sold,
    SUM(oi.subtotal)        AS total_revenue
FROM MenuItem mi
JOIN OrderItem  oi ON mi.item_id       = oi.item_id
JOIN Orders     o  ON oi.order_id      = o.order_id
JOIN Restaurant r  ON mi.restaurant_id = r.restaurant_id
WHERE o.status = 'Delivered'
GROUP BY mi.item_id, mi.name, r.name
ORDER BY times_ordered DESC
LIMIT 5;

-- -----------------------------------------------
-- Q4: Customers Who Have Never Placed an Order (Subquery)
-- -----------------------------------------------
SELECT customer_id, name, email, phone
FROM Customer
WHERE customer_id NOT IN (
    SELECT DISTINCT customer_id FROM Orders
);

-- -----------------------------------------------
-- Q5: Orders with Above-Average Total Amount (Subquery)
-- -----------------------------------------------
SELECT
    o.order_id,
    c.name        AS customer_name,
    r.name        AS restaurant_name,
    o.total_amount,
    o.status
FROM Orders o
JOIN Customer   c ON o.customer_id   = c.customer_id
JOIN Restaurant r ON o.restaurant_id = r.restaurant_id
WHERE o.total_amount > (
    SELECT AVG(total_amount) FROM Orders WHERE status = 'Delivered'
)
ORDER BY o.total_amount DESC;

-- -----------------------------------------------
-- Q6: Monthly Order Volume & Revenue Trend
-- -----------------------------------------------
SELECT
    DATE_FORMAT(order_date, '%Y-%m') AS month,
    COUNT(order_id)                  AS total_orders,
    SUM(total_amount)                AS monthly_revenue,
    ROUND(AVG(total_amount), 2)      AS avg_order_value
FROM Orders
WHERE status = 'Delivered'
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY month;

-- -----------------------------------------------
-- Q7: Average Delivery Time Per Agent
-- -----------------------------------------------
SELECT
    da.name              AS agent_name,
    da.vehicle_type,
    COUNT(d.delivery_id) AS deliveries_done,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, d.assigned_time, d.delivered_time)), 2) AS avg_minutes
FROM DeliveryAgent da
JOIN Delivery d ON da.agent_id = d.agent_id
WHERE d.delivery_status = 'Delivered'
GROUP BY da.agent_id, da.name, da.vehicle_type
ORDER BY avg_minutes ASC;

-- -----------------------------------------------
-- Q8: Restaurants Ranked by Average Customer Rating
-- -----------------------------------------------
SELECT
    r.name               AS restaurant_name,
    COUNT(rv.review_id)  AS total_reviews,
    ROUND(AVG(rv.rating), 2) AS avg_rating,
    MIN(rv.rating)       AS lowest_rating,
    MAX(rv.rating)       AS highest_rating
FROM Restaurant r
LEFT JOIN Review rv ON r.restaurant_id = rv.restaurant_id
GROUP BY r.restaurant_id, r.name
ORDER BY avg_rating DESC;

-- -----------------------------------------------
-- Q9: Most Expensive Item Per Restaurant (Correlated Subquery)
-- -----------------------------------------------
SELECT
    r.name     AS restaurant_name,
    mi.name    AS most_expensive_item,
    mi.price
FROM MenuItem mi
JOIN Restaurant r ON mi.restaurant_id = r.restaurant_id
WHERE mi.price = (
    SELECT MAX(price)
    FROM MenuItem
    WHERE restaurant_id = mi.restaurant_id
)
ORDER BY mi.price DESC;

-- -----------------------------------------------
-- Q10: Payment Method Distribution
-- -----------------------------------------------
SELECT
    payment_method,
    COUNT(*)              AS total_payments,
    SUM(amount)           AS total_collected,
    ROUND(AVG(amount), 2) AS avg_payment,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM Payment), 2) AS pct_share
FROM Payment
WHERE payment_status = 'Completed'
GROUP BY payment_method
ORDER BY total_collected DESC;

-- -----------------------------------------------
-- Q11: Customers with Highest Spending (via View)
-- -----------------------------------------------
SELECT * FROM vw_customer_summary
ORDER BY total_spent DESC;

-- -----------------------------------------------
-- Q12: Delivered Orders History (via View)
-- -----------------------------------------------
SELECT * FROM vw_order_history
WHERE order_status = 'Delivered'
ORDER BY order_date DESC;

-- -----------------------------------------------
-- Q13: Pending / Active Orders Report
-- -----------------------------------------------
SELECT
    o.order_id,
    c.name        AS customer_name,
    c.phone,
    r.name        AS restaurant_name,
    o.status,
    o.order_date,
    o.total_amount
FROM Orders o
JOIN Customer   c ON o.customer_id   = c.customer_id
JOIN Restaurant r ON o.restaurant_id = r.restaurant_id
WHERE o.status NOT IN ('Delivered', 'Cancelled')
ORDER BY o.order_date ASC;

-- -----------------------------------------------
-- Q14: Items Never Ordered (Subquery NOT IN)
-- -----------------------------------------------
SELECT
    mi.name        AS item_name,
    r.name         AS restaurant_name,
    mi.price,
    mi.is_available
FROM MenuItem mi
JOIN Restaurant r ON mi.restaurant_id = r.restaurant_id
WHERE mi.item_id NOT IN (
    SELECT DISTINCT item_id FROM OrderItem
);

-- -----------------------------------------------
-- Q15: Delivery Performance Report (via View)
-- -----------------------------------------------
SELECT * FROM vw_delivery_performance
ORDER BY total_deliveries DESC;


-- ============================================================
--  END OF SCRIPT
-- ============================================================
