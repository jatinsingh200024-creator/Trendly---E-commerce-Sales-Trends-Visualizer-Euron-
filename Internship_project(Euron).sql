CREATE DATABASE IF NOT EXISTS Trendly_Ecommerce;
USE Trendly_Ecommerce;

CREATE TEMPORARY TABLE temp_data (
    idx INT,
    order_id VARCHAR(50),
    cust_id INT,
    gender VARCHAR(10),
    age INT,
    age_group VARCHAR(20),
    order_date VARCHAR(20),
    order_month VARCHAR(20),
    status VARCHAR(20),
    channel VARCHAR(50),
    sku VARCHAR(60),
    category VARCHAR(50),
    size VARCHAR(10),
    qty INT,
    currency VARCHAR(5),
    amount DECIMAL(10, 2),
    ship_city VARCHAR(100),
    ship_state VARCHAR(60),
    ship_postal_code INT,
    ship_country VARCHAR(5),
    b2b VARCHAR(10)
);

load data infile
'D:\vrinda_store.csv'
into table temp_data
fields terminated by ','
enclosed by '"'
lines terminated by '\n'
ignore 1 rows;

select * from sales;

CREATE TABLE IF NOT EXISTS Sales (
    idx INT PRIMARY KEY,
    order_id VARCHAR(50) NOT NULL,
    cust_id INT NOT NULL,
    order_date date not null,
    order_month VARCHAR(20),
    status VARCHAR(40),
    channel VARCHAR(50),
    qty INT DEFAULT 1,
    amount DECIMAL(10, 2),
    currency VARCHAR(5),
    b2b VARCHAR(10),
    sku VARCHAR(60) Not null,
    CONSTRAINT Sku_product FOREIGN KEY (Sku) REFERENCES products(sku),
    CONSTRAINT fk_customer FOREIGN KEY (cust_id) REFERENCES Customers(cust_id),
    INDEX idx_order_date (order_date),
    INDEX idx_status (status),
    INDEX idx_channel (channel)
);

CREATE TABLE IF NOT EXISTS Products (
    sku VARCHAR(60) PRIMARY KEY,
    category VARCHAR(60) NOT NULL,
    size VARCHAR(20),
    INDEX idx_category (category)
);

CREATE TABLE IF NOT EXISTS Customers (
    cust_id INT PRIMARY KEY,
    gender VARCHAR(10),
    age INT,
    age_group VARCHAR(20),
    ship_city VARCHAR(100),
    ship_state VARCHAR(80),
    ship_postal_code INT,
    ship_country VARCHAR(5),
    INDEX idx_age_group (age_group),
    INDEX idx_state (ship_state)
);

---Insert into Customers table (removing duplicates)
INSERT IGNORE INTO Customers (cust_id, gender, age, age_group, ship_city, ship_state, ship_postal_code, ship_country)
SELECT DISTINCT cust_id, gender, age, age_group, ship_city, ship_state, ship_postal_code, ship_country
FROM temp_data;

-- Insert into Products table (removing duplicates)
INSERT IGNORE INTO Products (sku, category, size)
SELECT DISTINCT sku, category, size
FROM temp_data;

-- Insert into Sales table
INSERT INTO Sales (idx, order_id, cust_id, order_date, order_month, status, channel, qty, amount, currency, b2b,sku)
SELECT 
    idx,
    order_id,
    cust_id,
    STR_TO_DATE(order_date, '%d-%m-%Y') as order_date,
    order_month,
    status,
    channel,
    qty,
    amount,
    currency,
    REPLACE(b2b, '\r', '') as b2b,
    sku
FROM temp_data;

select * from sales;
select * from products;
select * from customers;

DROP TEMPORARY TABLE IF EXISTS temp_data;


SELECT 'Sales Table' as TableName, COUNT(*) as RecordCount FROM Sales
UNION ALL
SELECT 'Products Table', COUNT(*) FROM Products
UNION ALL
SELECT 'Customers Table', COUNT(*) FROM Customers;

[Total records in each table]
SELECT 
    COUNT(DISTINCT order_id) as Total_Orders,
    COUNT(DISTINCT cust_id) as Total_Customers,
    SUM(amount) as Total_Revenue,
    AVG(amount) as Average_Order_Value,
    MIN(order_date) as First_Order_Date,
    MAX(order_date) as Last_Order_Date
FROM Sales
WHERE status = 'Delivered';

[ Check for Null values]
SELECT 
    SUM(CASE WHEN order_id IS NULL THEN 1 ELSE 0 END) as null_order_id,
    SUM(CASE WHEN cust_id IS NULL THEN 1 ELSE 0 END) as null_cust_id,
    SUM(CASE WHEN amount IS NULL THEN 1 ELSE 0 END) as null_amount,
    SUM(CASE WHEN order_date IS NULL THEN 1 ELSE 0 END) as null_date
FROM Sales;

[ Sales Overview]
SELECT 
    channel,
    COUNT(*) as Order_Count,
    SUM(amount) as Total_Sales,
    ROUND(AVG(amount), 2) as Avg_Order_Value
FROM Sales
WHERE status = 'Delivered'
GROUP BY channel
ORDER BY Total_Sales DESC;

[ Sales by channel]
SELECT 
    channel,
    COUNT(*) AS Order_Count,
    SUM(amount) AS Total_Revenue,
    ROUND(AVG(amount), 2) AS Avg_Order_Value
FROM Sales
WHERE status = 'Delivered'
GROUP BY channel
ORDER BY Total_Revenue DESC;


[Top 10 Product Categories by Revenue]
SELECT 
    p.category,
    COUNT(DISTINCT s.order_id) AS Order_Count,
    SUM(s.amount) AS Total_Revenue,
    ROUND(AVG(s.amount), 2) AS Avg_Price
FROM Sales s
JOIN Products p 
  ON s.sku = p.sku        -- Note: agar Sales me sku nahi hai, to yahan actual product key use karein (e.g., product_id)
WHERE s.status = 'Delivered'
GROUP BY p.category
ORDER BY Total_Revenue DESC
LIMIT 10;




[Customer Demographics Analysis]
SELECT 
    age_group,
    gender,
    COUNT(DISTINCT cust_id) as Customer_Count,
    ROUND(COUNT(DISTINCT cust_id) * 100.0 / (SELECT COUNT(DISTINCT cust_id) FROM Customers), 2) as Percentage
FROM Customers
GROUP BY age_group, gender
ORDER BY Customer_Count DESC;

[Top 10 States by Sales]
SELECT 
    c.ship_state,
    COUNT(DISTINCT s.order_id) as Order_Count,
    SUM(s.amount) as Total_Sales,
    COUNT(DISTINCT s.cust_id) as Unique_Customers
FROM Sales s
JOIN Customers c ON s.cust_id = c.cust_id
WHERE s.status = 'Delivered'
GROUP BY c.ship_state
ORDER BY Total_Sales DESC
LIMIT 10;

[Order Status Distribution]
SELECT 
    status,
    COUNT(*) as Order_Count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM Sales), 2) as Percentage,
    SUM(amount) as Total_Amount
FROM Sales
GROUP BY status
ORDER BY Order_Count DESC;

[Daily Sales Trend]
SELECT 
    order_date,
    COUNT(DISTINCT order_id) as Orders,
    SUM(amount) as Revenue,
    COUNT(DISTINCT cust_id) as Unique_Customers
FROM Sales
WHERE status = 'Delivered'
GROUP BY order_date
ORDER BY order_date;

[Customer Segmentation by Total Spend]
SELECT 
    CASE 
        WHEN Total_Spend >= 2000 THEN 'High Value'
        WHEN Total_Spend >= 1000 THEN 'Medium Value'
        ELSE 'Low Value'
    END as Customer_Segment,
    COUNT(*) as Customer_Count,
    ROUND(AVG(Total_Spend), 2) as Avg_Spend,
    SUM(Total_Spend) as Segment_Revenue
FROM (
    SELECT 
        cust_id,
        SUM(amount) as Total_Spend
    FROM Sales
    WHERE status = 'Delivered'
    GROUP BY cust_id
) as customer_totals
GROUP BY Customer_Segment
ORDER BY Segment_Revenue DESC;
----------------------------------------------------------------------------


