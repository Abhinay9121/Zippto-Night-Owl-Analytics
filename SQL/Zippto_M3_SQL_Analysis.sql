USE zippto_analytics;

SELECT
    COUNT(*) AS total_customers,
    COUNT(DISTINCT customer_id) AS unique_customers,
    SUM(customer_id IS NULL) AS missing_customer_ids
FROM experiment_assignment;

SELECT
    experiment_group,
    COUNT(*) AS assigned_users
FROM experiment_assignment
GROUP BY experiment_group;

-- Step 8: Calculate night orders per assigned user (Q12)
WITH customer_night_orders AS (
    SELECT
        customer_id,
        COUNT(*) AS night_orders
    FROM cleaned_orders
    WHERE status = 'DELIVERED'
      AND created_at_ist >= '2026-09-28 00:00:00'
      AND HOUR(created_at_ist) < 4
    GROUP BY customer_id
    
    
    
-- Step 9: Calculate percentage lift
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
        SUM(COALESCE(n.night_orders, 0)) /
            COUNT(DISTINCT e.customer_id) AS orders_per_user
    FROM experiment_assignment e
    LEFT JOIN customer_night_orders n
        ON e.customer_id = n.customer_id
    GROUP BY e.experiment_group
)

SELECT
    ROUND(MAX(CASE
        WHEN experiment_group = 'control'
        THEN orders_per_user
    END), 6) AS control_orders_per_user,

    ROUND(MAX(CASE
        WHEN experiment_group = 'free_delivery'
        THEN orders_per_user
    END), 6) AS free_delivery_orders_per_user,

    ROUND(
        (
            MAX(CASE WHEN experiment_group = 'free_delivery'
                THEN orders_per_user END)
            -
            MAX(CASE WHEN experiment_group = 'control'
                THEN orders_per_user END)
        )
        /
        MAX(CASE WHEN experiment_group = 'control'
            THEN orders_per_user END) * 100,
        2
    ) AS percentage_lift

FROM experiment_summary;