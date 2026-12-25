-- -- =========================================
-- Q5: ON-TIME DELIVERY PERCENTAGE
-- Compare Day vs Night performance
-- =========================================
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


-- Q6 – Contribution margin per order is calculated. 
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

        (c.gmv - c.discount) * 0.22 + c.delivery_fee AS net_revenue,

        r.rider_cost_per_order AS rider_cost

    FROM cleaned_orders c

    JOIN rider_costs r
        ON HOUR(c.created_at_ist) = r.hour

    WHERE c.status = 'DELIVERED'
      AND c.created_at_ist >= '2026-09-28 00:00:00'
) AS order_costs

GROUP BY time_period;

-- Q7 – City-wise Night Contribution
SELECT
    c.city,
    COUNT(*) AS night_orders,
    ROUND(SUM((c.gmv - c.discount) * 0.22 + c.delivery_fee), 2) AS net_revenue,
    ROUND(SUM(r.rider_cost_per_order), 2) AS rider_cost,
    ROUND(COUNT(*) * 7, 2) AS packaging_cost,
    515200 AS allocated_night_store_cost,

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
ORDER BY contribution_per_order ASC; 

-- Q8 – Night Repeat Rate

SELECT
    COUNT(*) AS total_night_customers,

    SUM(CASE
        WHEN night_orders >= 2 THEN 1
        ELSE 0
    END) AS repeat_night_customers,

    ROUND(
        SUM(CASE WHEN night_orders >= 2 THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*),
        2
    ) AS night_repeat_rate_percentage

FROM (
    SELECT
        customer_id,
        COUNT(*) AS night_orders

    FROM cleaned_orders

    WHERE status = 'DELIVERED'
      AND created_at_ist >= '2026-09-28 00:00:00'
      AND HOUR(created_at_ist) < 4

    GROUP BY customer_id
) AS customer_night_activity;

-- Next: Q9 – Refund Rate (Night vs Day)
WITH refund_summary AS (
    SELECT
        LEFT(order_id, LENGTH(order_id) - 2) AS original_order_id,
        SUM(-gmv) AS refunded_gmv
    FROM cleaned_orders
    WHERE status = 'REFUNDED'
    GROUP BY LEFT(order_id, LENGTH(order_id) - 2)
),

refund_by_period AS (
    SELECT
        CASE
            WHEN HOUR(o.created_at_ist) < 4 THEN 'Night'
            ELSE 'Day'
        END AS time_period,

        SUM(COALESCE(r.refunded_gmv, 0)) AS refunded_gmv,
        SUM(o.gmv) AS original_gmv

    FROM cleaned_orders o

    LEFT JOIN refund_summary r
        ON o.order_id = r.original_order_id

    WHERE o.status = 'DELIVERED'
      AND o.created_at_ist >= '2026-09-28 00:00:00'

    GROUP BY time_period
)

SELECT
    time_period,
    ROUND(refunded_gmv, 2) AS refunded_gmv,
    ROUND(original_gmv, 2) AS original_gmv,
    ROUND(refunded_gmv * 100.0 / original_gmv, 2) AS refund_rate_percentage

FROM refund_by_period;

-- Next: Q10 – Duplicate Rows Removed
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders,
    COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_rows
FROM cleaned_orders_stage; 

-- Next: Q11 – UTC Timestamp Rows 
SELECT
    COUNT(*) AS total_rows,
    SUM(is_utc = 'True') AS utc_timestamp_rows,
    SUM(is_utc = 'False') AS ist_timestamp_rows
FROM cleaned_orders_stage;

-- Next: Q12 – Free-Delivery Experiment
WITH customer_night_orders AS (
    SELECT
        customer_id,
        COUNT(*) AS night_orders
    FROM cleaned_orders
    WHERE status = 'DELIVERED'
      AND created_at_ist >= '2026-09-28 00:00:00'
      AND HOUR(created_at_ist) < 4
    GROUP BY customer_id
),

experiment_summary AS (
    SELECT
        e.experiment_group,
        COUNT(DISTINCT e.customer_id) AS assigned_users,
        SUM(COALESCE(n.night_orders, 0)) AS total_night_orders,

        ROUND(
            SUM(COALESCE(n.night_orders, 0))
            / COUNT(DISTINCT e.customer_id),
            4
        ) AS orders_per_user

    FROM experiment_assignment e

    LEFT JOIN customer_night_orders n
        ON e.customer_id = n.customer_id

    GROUP BY e.experiment_group
)

SELECT
    experiment_group,
    assigned_users,
    total_night_orders,
    orders_per_user
FROM experiment_summary;



DESCRIBE rider_costs;



SELECT
    e.experiment_group,
    COUNT(DISTINCT o.order_id) AS night_delivered_orders,

    ROUND(
        SUM(
            (o.gmv - o.discount) * 0.22
            + o.delivery_fee
            - rc.rider_cost_per_order
            - 7
        ) / COUNT(DISTINCT o.order_id),
        2
    ) AS contribution_per_order

FROM cleaned_orders o

JOIN experiment_assignment e
    ON o.customer_id = e.customer_id

JOIN rider_costs rc
    ON HOUR(o.created_at_ist) = rc.hour

WHERE o.status = 'DELIVERED'
  AND o.created_at_ist >= '2026-09-28 00:00:00'
  AND HOUR(o.created_at_ist) < 4

GROUP BY e.experiment_group;