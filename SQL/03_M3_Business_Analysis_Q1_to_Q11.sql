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
    COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_rows
FROM cleaned_orders_stage;

SELECT DATABASE();

SELECT COUNT(*) AS stage_rows
FROM zippto_analytics.cleaned_orders_stage;

SELECT
    order_id,
    COUNT(*) AS copies
FROM cleaned_orders_stage
GROUP BY order_id
HAVING COUNT(*) > 1
LIMIT 5;

TRUNCATE TABLE cleaned_orders_stage;

SELECT COUNT(*) AS stage_rows


ALTER TABLE cleaned_orders_stage
MODIFY COLUMN order_id VARCHAR(50) NOT NULL,
ADD UNIQUE KEY unique_order_id (order_id);
FROM cleaned_orders_stage;


LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/zippto_cleaned_orders.csv'
IGNORE INTO TABLE cleaned_orders_stage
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
    COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_rows,
    SUM(gmv IS NULL) AS missing_gmv,
    SUM(created_at_ist IS NULL) AS missing_timestamps
FROM cleaned_orders_stage;

SELECT
    COUNT(*) AS existing_rows,
    COUNT(DISTINCT order_id) AS unique_orders
FROM cleaned_orders;

SELECT COUNT(*) AS overlapping_order_ids
FROM cleaned_orders_stage s
INNER JOIN cleaned_orders c
    ON s.order_id = c.order_id;
    
ALTER TABLE cleaned_orders
MODIFY COLUMN order_id VARCHAR(50) NOT NULL,
ADD UNIQUE KEY unique_order_id (order_id);

INSERT IGNORE INTO cleaned_orders (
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
)
SELECT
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
FROM cleaned_orders_stage;


SHOW INDEX FROM cleaned_orders;

INSERT IGNORE INTO cleaned_orders (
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
)
SELECT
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
FROM cleaned_orders_stage;

SELECT
    'cleaned_orders' AS table_name,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders
FROM cleaned_orders

UNION ALL

SELECT
    'cleaned_orders_stage' AS table_name,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders
FROM cleaned_orders_stage;

SELECT
    delivered_minutes,
    COUNT(*) AS records
FROM cleaned_orders_stage
WHERE delivered_minutes IS NOT NULL
  AND TRIM(delivered_minutes) <> ''
  AND TRIM(delivered_minutes) NOT REGEXP '^-?[0-9]+(\\.[0-9]+)?$'
GROUP BY delivered_minutes
LIMIT 20;


SELECT
    COUNT(*) AS total_rows,
    COUNT(delivered_minutes) AS non_null_values,
    MIN(delivered_minutes) AS min_minutes,
    MAX(delivered_minutes) AS max_minutes
FROM cleaned_orders;

SELECT
    status,
    COUNT(*) AS total_orders
FROM cleaned_orders
GROUP BY status
ORDER BY total_orders DESC;



-- Question 1: How many delivered orders are there?
SELECT
    COUNT(*) AS total_delivered_orders
FROM cleaned_orders
WHERE status = 'DELIVERED';


 --  Question 2: What is the net GMV by city since the night-service launch?
 SELECT
    city,
    COUNT(*) AS total_orders,
    ROUND(SUM(gmv), 2) AS total_gmv
FROM cleaned_orders
WHERE status = 'DELIVERED'
  AND created_at_ist >= '2026-09-28 00:00:00'
GROUP BY city
ORDER BY total_gmv DESC;

-- Question 3: What percentage of orders are placed at night?
SELECT
    CASE
        WHEN HOUR(created_at_ist) < 4 THEN 'Night'
        ELSE 'Day'
    END AS time_period,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (),
        2
    ) AS order_percentage
FROM cleaned_orders
WHERE status = 'DELIVERED'
  AND created_at_ist >= '2026-09-28 00:00:00'
GROUP BY time_period; 

--  Question 4: What is the average order value (AOV) for Night vs Day?
SELECT
    CASE
        WHEN HOUR(created_at_ist) < 4 THEN 'Night'
        ELSE 'Day'
    END AS time_period,
    COUNT(*) AS total_orders,
    ROUND(SUM(gmv), 2) AS total_gmv,
    ROUND(AVG(gmv), 2) AS average_order_value
FROM cleaned_orders
WHERE status = 'DELIVERED'
  AND created_at_ist >= '2026-09-28 00:00:00'
GROUP BY time_period;

-- Question 5: What is the on-time delivery percentage for Night vs Day?
SELECT
    CASE
        WHEN HOUR(created_at_ist) < 4 THEN 'Night'
        ELSE 'Day'
    END AS time_period,
    COUNT(*) AS total_orders,
    SUM(
        CASE
            WHEN delivered_minutes <= promised_minutes THEN 1
            ELSE 0
        END
    ) AS on_time_orders,
    ROUND(
        SUM(
            CASE
                WHEN delivered_minutes <= promised_minutes THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*),
        2
    ) AS on_time_percentage
FROM cleaned_orders
WHERE status = 'DELIVERED'
  AND created_at_ist >= '2026-09-28 00:00:00'
GROUP BY time_period; 

SHOW TABLES;

SELECT COUNT(*) AS total_stores
FROM stores;

SELECT COUNT(*) AS total_hour_records
FROM rider_costs;

SELECT
    night_enabled,
    COUNT(*) AS total_stores
FROM stores
GROUP BY night_enabled;

SELECT *
FROM rider_costs
ORDER BY hour;


-- M3 – Q6: Calculate contribution margin in SQL
SELECT
    time_period,
    COUNT(*) AS total_orders,

    ROUND(SUM(net_revenue), 2) AS net_revenue,
    ROUND(SUM(rider_cost), 2) AS total_rider_cost,
    ROUND(COUNT(*) * 7, 2) AS total_packaging_cost,

    CASE
        WHEN time_period = 'Night' THEN 2060800
        ELSE 0
    END AS night_store_cost,

    ROUND(
        SUM(net_revenue)
        - SUM(rider_cost)
        - COUNT(*) * 7
        - CASE
            WHEN time_period = 'Night' THEN 2060800
            ELSE 0
          END,
        2
    ) AS total_contribution,

    ROUND(
        (
            SUM(net_revenue)
            - SUM(rider_cost)
            - COUNT(*) * 7
            - CASE
                WHEN time_period = 'Night' THEN 2060800
                ELSE 0
              END
        ) / COUNT(*),
        2
    ) AS contribution_per_order

FROM (
    SELECT
        CASE
            WHEN HOUR(c.created_at_ist) < 4 THEN 'Night'
            ELSE 'Day'
        END AS time_period,

        (c.gmv - c.discount) * 0.22 + c.delivery_fee
            AS net_revenue,

        r.rider_cost_per_order AS rider_cost

    FROM cleaned_orders c

    JOIN rider_costs r
        ON HOUR(c.created_at_ist) = r.hour

    WHERE c.status = 'DELIVERED'
      AND c.created_at_ist >= '2026-09-28 00:00:00'
) AS order_costs

GROUP BY time_period
ORDER BY time_period;


-- M3 – Q7: City-wise Night Orders
SELECT
    city,
    COUNT(*) AS night_orders
FROM cleaned_orders
WHERE status = 'DELIVERED'
  AND created_at_ist >= '2026-09-28 00:00:00'
  AND HOUR(created_at_ist) < 4
GROUP BY city
ORDER BY night_orders DESC; 

-- Step 2 – Check night-enabled stores by city
SELECT
    city,
    COUNT(*) AS night_enabled_stores,
    COUNT(*) * 2300 AS daily_night_store_cost,
    COUNT(*) * 2300 * 56 AS total_night_store_cost
FROM stores
WHERE night_enabled = 'True'
GROUP BY city
ORDER BY city; 

-- Q7 – Step 3: City-wise contribution margin
SELECT
    c.city,
    COUNT(*) AS night_orders,

    ROUND(
        SUM((c.gmv - c.discount) * 0.22 + c.delivery_fee),
        2
    ) AS net_revenue,

    ROUND(SUM(r.rider_cost_per_order), 2) AS rider_cost,

    ROUND(COUNT(*) * 7, 2) AS packaging_cost,

    515200 AS night_store_cost,

    ROUND(
        SUM((c.gmv - c.discount) * 0.22 + c.delivery_fee)
        - SUM(r.rider_cost_per_order)
        - COUNT(*) * 7
        - 515200,
        2
    ) AS total_contribution,

    ROUND(
        (
            SUM((c.gmv - c.discount) * 0.22 + c.delivery_fee)
            - SUM(r.rider_cost_per_order)
            - COUNT(*) * 7
            - 515200
        ) / COUNT(*),
        2
    ) AS contribution_per_order

FROM cleaned_orders c

JOIN rider_costs r
    ON HOUR(c.created_at_ist) = r.hour

WHERE c.status = 'DELIVERED'
  AND c.created_at_ist >= '2026-09-28 00:00:00'
  AND HOUR(c.created_at_ist) < 4

GROUP BY c.city
ORDER BY contribution_per_order;

-- Q8 – Night Repeat Rate
SELECT
    customer_id,
    COUNT(*) AS night_orders
FROM cleaned_orders
WHERE status = 'DELIVERED'
  AND created_at_ist >= '2026-09-28 00:00:00'
  AND HOUR(created_at_ist) < 4
GROUP BY customer_id
HAVING COUNT(*) > 1
LIMIT 10;

-- Q8 – Step 2: Calculate Night Repeat Rate
SELECT
    COUNT(*) AS total_night_customers,

    SUM(
        CASE
            WHEN night_orders > 1 THEN 1
            ELSE 0
        END
    ) AS repeat_customers,

    SUM(
        CASE
            WHEN night_orders = 1 THEN 1
            ELSE 0
        END
    ) AS one_time_customers,

    ROUND(
        SUM(
            CASE
                WHEN night_orders > 1 THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*),
        2
    ) AS repeat_rate_percentage

FROM (
    SELECT
        customer_id,
        COUNT(*) AS night_orders
    FROM cleaned_orders
    WHERE status = 'DELIVERED'
      AND created_at_ist >= '2026-09-28 00:00:00'
      AND HOUR(created_at_ist) < 4
    GROUP BY customer_id
) AS customer_orders;


 --  Step 1: Verify the refund-to-original-order link
 SELECT
    COUNT(*) AS matched_refund_records,
    COUNT(DISTINCT r.order_id) AS unique_refund_ids,
    SUM(r.gmv < 0) AS negative_refund_records
FROM cleaned_orders r
JOIN cleaned_orders o
    ON o.order_id = LEFT(r.order_id, LENGTH(r.order_id) - 2)
WHERE r.status = 'REFUNDED'
  AND o.status = 'DELIVERED';
  
--  Q9 – Step 2: Calculate Night vs Day Refund Rate
SELECT
    CASE
        WHEN HOUR(o.created_at_ist) < 4 THEN 'Night'
        ELSE 'Day'
    END AS time_period,

    COUNT(r.order_id) AS refunded_orders,

    ROUND(-SUM(r.gmv), 2) AS refunded_gmv,

    ROUND(SUM(o.gmv), 2) AS delivered_gmv,

    ROUND(
        -SUM(r.gmv) * 100.0 / SUM(o.gmv),
        2
    ) AS refund_rate_percentage

FROM cleaned_orders r

JOIN cleaned_orders o
    ON o.order_id = LEFT(r.order_id, LENGTH(r.order_id) - 2)

WHERE r.status = 'REFUNDED'
  AND o.status = 'DELIVERED'
  AND o.created_at_ist >= '2026-09-28 00:00:00'

GROUP BY time_period
ORDER BY time_period; 


-- Q9 – Step 3: Corrected SQL query
WITH refund_summary AS (
    SELECT
        CASE
            WHEN HOUR(o.created_at_ist) < 4 THEN 'Night'
            ELSE 'Day'
        END AS time_period,
        COUNT(r.order_id) AS refunded_orders,
        ROUND(-SUM(r.gmv), 2) AS refunded_gmv
    FROM cleaned_orders r
    JOIN cleaned_orders o
        ON o.order_id = LEFT(r.order_id, LENGTH(r.order_id) - 2)
    WHERE r.status = 'REFUNDED'
      AND o.status = 'DELIVERED'
      AND o.created_at_ist >= '2026-09-28 00:00:00'
    GROUP BY time_period
),

delivered_summary AS (
    SELECT
        CASE
            WHEN HOUR(created_at_ist) < 4 THEN 'Night'
            ELSE 'Day'
        END AS time_period,
        ROUND(SUM(gmv), 2) AS delivered_gmv
    FROM cleaned_orders
    WHERE status = 'DELIVERED'
      AND created_at_ist >= '2026-09-28 00:00:00'
    GROUP BY time_period
)

SELECT
    r.time_period,
    r.refunded_orders,
    r.refunded_gmv,
    d.delivered_gmv,
    ROUND(
        r.refunded_gmv * 100.0 / d.delivered_gmv,
        2
    ) AS refund_rate_percentage
FROM refund_summary r
JOIN delivered_summary d
    ON r.time_period = d.time_period
ORDER BY r.time_period;


-- Q10 – Duplicate Order Rows Removed.

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_order_ids,
    COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_rows
FROM cleaned_orders_stage; 

-- Q11 – Raw Rows with UTC Timestamps.

SELECT
    COUNT(*) AS total_rows,
    SUM(is_utc = 'True') AS utc_timestamp_rows,
    SUM(is_utc = 'False') AS ist_timestamp_rows
FROM cleaned_orders_stage;

SELECT
    source_system,
    COUNT(*) AS total_rows,
    SUM(is_utc = 'True') AS utc_rows,
    SUM(is_utc = 'False') AS ist_rows
FROM cleaned_orders_stage
GROUP BY source_system;

-- Q12 – Free Delivery Experiment Analysis.
