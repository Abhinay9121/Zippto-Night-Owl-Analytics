USE zippto_analytics;

CREATE TABLE cleaned_orders_stage LIKE cleaned_orders;

SELECT COUNT(*) AS stage_rows
FROM cleaned_orders_stage;

LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/zippto_cleaned_orders.csv'
INTO TABLE cleaned_orders_stage
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
    order_id,
    customer_id,
    store_id,
    rider_id,
    city,
    created_at,
    source_system,
    status,
    gmv,
    discount,
    delivery_fee,
    promo_code,
    promised_minutes,
    delivered_minutes,
    is_test,
    is_utc,
    created_at_ist
);

DESCRIBE cleaned_orders_stage;

SELECT COUNT(*) AS stage_rows
FROM cleaned_orders_stage;

ALTER TABLE cleaned_orders_stage
MODIFY COLUMN delivered_minutes TEXT;

LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/zippto_cleaned_orders.csv'
INTO TABLE cleaned_orders_stage
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
    order_id,
    customer_id,
    store_id,
    rider_id,
    city,
    created_at,
    source_system,
    status,
    gmv,
    discount,
    delivery_fee,
    promo_code,
    promised_minutes,
    delivered_minutes,
    is_test,
    is_utc,
    created_at_ist
);

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders,
    SUM(gmv IS NULL) AS missing_gmv,
    SUM(created_at_ist IS NULL) AS missing_timestamps
FROM cleaned_orders_stage;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders,
    COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_rows
FROM cleaned_orders_stage;

TRUNCATE TABLE cleaned_orders_stage;

SELECT COUNT(*) AS stage_rows

LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/zippto_cleaned_orders.csv'
INTO TABLE cleaned_orders_stage
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
    order_id,
    customer_id,
    store_id,
    rider_id,
    city,
    created_at,
    source_system,
    status,
    gmv,
    discount,
    delivery_fee,
    promo_code,
    promised_minutes,
    delivered_minutes,
    is_test,
    is_utc,
    created_at_ist
);
FROM cleaned_orders_stage;