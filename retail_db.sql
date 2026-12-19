
-- RETAIL SALES FORECASTING AND INVENTORY MANAGEMENT PROJECT

CREATE DATABASE retail_db;

-- Create tables
--1. create table products
CREATE TABLE products (
    item_id VARCHAR(50) PRIMARY KEY,
    category VARCHAR(50),
    department VARCHAR(50),
    price NUMERIC(10,2),
    unit_cost NUMERIC(10,2)
);

SELECT * FROM products;

--2. create table stores
CREATE TABLE stores (
    store_id VARCHAR(20) PRIMARY KEY,
    state VARCHAR(50),
    capacity NUMERIC(10,2)
);

SELECT * FROM stores;

--3. CREATE TABLE SALES
CREATE TABLE sales (
    sale_id SERIAL PRIMARY KEY,
    sale_date DATE,
    store_id VARCHAR(20),
    item_id VARCHAR(50),
    units_sold INT,
    FOREIGN KEY (store_id) REFERENCES stores(store_id),
    FOREIGN KEY (item_id) REFERENCES products(item_id)
);

SELECT * FROM sales;

--4. CREATE TABLE INVENTORY
CREATE TABLE inventory (
    item_id VARCHAR(50),
    store_id VARCHAR(20),
    current_stock INT,
    daily_demand NUMERIC(10,2),
    demand_std NUMERIC(10,2),
    lead_time INT
);

SELECT * FROM inventory;

-- Insert sample products
INSERT INTO products VALUES
	('P001','Food','Grocery',100,70),
	('P002','Drinks','Beverages',50,35),
	('P003','Household','Home',200,140);

-- Insert sample stores
INSERT INTO stores VALUES
	('S001','California',500),
	('S002','Texas',600);

-- Insert sample sales
INSERT INTO sales (sale_date,store_id,item_id,units_sold) VALUES
	('2026-01-01','S001','P001',20),
	('2026-01-01','S001','P002',15),
	('2026-01-02','S001','P001',25),
	('2026-01-02','S002','P003',10),
	('2026-01-03','S002','P001',30);

-- Insert inventory data
INSERT INTO inventory VALUES
	('P001','S001',50,10,3,5),
	('P002','S001',20,5,2,4),
	('P003','S002',15,4,1.5,6);

-- 1. Total sales
SELECT item_id, 
	SUM(units_sold) AS total_sales
	FROM sales
	GROUP BY item_id;

-- 2. Total revenue
SELECT p.item_id, 
	SUM(s.units_sold * p.price) AS revenue
	FROM sales s 
	JOIN products p 
		ON s.item_id = p.item_id
	GROUP BY p.item_id;

-- 3. Store-wise sales
SELECT store_id, 
	SUM(units_sold) AS total_units
	FROM sales
	GROUP BY store_id;

-- 4. Category-wise sales
SELECT p.category,
	SUM(s.units_sold) AS total_units
	FROM sales s 
	JOIN products p 
		ON s.item_id = p.item_id
	GROUP BY p.category;

-- 5. Daily moving average
SELECT sale_date, item_id, units_sold,
	AVG(units_sold)
	OVER (
		PARTITION BY item_id 
		ORDER BY sale_date
		ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
		) AS moving_average
	FROM sales;

-- 6. Monthly sales
SELECT EXTRACT(MONTH FROM sale_date) AS month,
	SUM(units_sold) AS monthly_sales
	FROM sales
	GROUP BY month;

-- 7. Safety stock and reorder point
SELECT item_id, store_id,
	1.645 * demand_std * SQRT(lead_time) AS safety_stock,
	daily_demand * lead_time +
	1.645 * demand_std * SQRT(lead_time) AS reorder_point
	FROM inventory;

-- 8. Stockout risk analysis
SELECT item_id, store_id, current_stock,
	CASE
		WHEN current_stock < daily_demand * lead_time THEN 'HIGH RISK'
		WHEN current_stock < daily_demand * lead_time * 2 THEN 'MEDIUM RISK'
	ELSE 'LOW RISK'
		END AS stockout_risk
	FROM inventory;

-- 9. Suggested purchase quantity
SELECT item_id, store_id,
	GREATEST(0, CEIL(daily_demand * lead_time * 2 - current_stock))
	AS order_quantity
FROM inventory;

-- 10. Final inventory report
SELECT i.item_id, i.store_id, i.current_stock,
	i.daily_demand, i.lead_time,
	p.category, p.price,
	CASE
		WHEN i.current_stock < i.daily_demand * i.lead_time
		THEN 'REORDER NOW'
	ELSE 'STOCK AVAILABLE'
		END AS inventory_status
	FROM inventory i
	JOIN products p 
		ON i.item_id = p.item_id;

-- 11. Total business performance
SELECT
    COUNT(DISTINCT s.item_id) AS total_products,
    SUM(s.units_sold) AS total_units_sold,
    SUM(s.units_sold * p.price) AS total_revenue
FROM sales s
JOIN products p
    ON s.item_id = p.item_id;

-- FROM NOTEBOOK DATA 
DROP TABLE IF EXISTS inventory_policy;

CREATE TABLE inventory_policy (
    store_id  VARCHAR(10),
    item_id   VARCHAR(30),
    cat_id    VARCHAR(20),
    d         NUMERIC(10,3),   -- daily demand forecast (MinT)
    sigma     NUMERIC(10,3),   -- how wrong the forecast usually is
    l         INT,             -- delivery days
    l_std     NUMERIC(10,3),   -- how much delivery time varies
    price     NUMERIC(10,2),
    ss_95 NUMERIC(10,3), rop_95 NUMERIC(10,3),
    ss_99 NUMERIC(10,3), rop_99 NUMERIC(10,3),
    eoq   NUMERIC(10,3), q_95   INT, q_99 INT,
    PRIMARY KEY (store_id, item_id)
);

SELECT * FROM inventory_policy;

-- Recalculate safety stock in SQL and compare it with Python's answer
SELECT store_id, item_id, ss_95 AS python_ss,
       ROUND(1.645 * SQRT(l * sigma^2 + d^2 * l_std^2), 3) AS sql_ss
FROM inventory_policy
WHERE ABS(ss_95 - 1.645 * SQRT(l * sigma^2 + d^2 * l_std^2)) > 0.01;

--safety stock per store
SELECT store_id,
       COUNT(*)              AS products,
       ROUND(SUM(ss_99), 1)  AS total_safety_stock_99,
       ROUND(AVG(q_99), 1)   AS avg_order_size_99
FROM inventory_policy
GROUP BY store_id
ORDER BY total_safety_stock_99 DESC;