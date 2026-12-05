-- 7. RFM segmentation as a view (reference date 2011-12-09 = last day in the data)
-- R, F, M scores 1-5 with NTILE; segments: Champions, Loyal, Recent low frequency, At risk, Lapsed
-- Expected: Champions 1463 customers (25.0%) = 70.1% of customer revenue

USE OnlineRetail;
GO

CREATE VIEW dbo.v_rfm AS
WITH last_buy AS (
    SELECT customer_id,
           MAX(invoice_date)       AS last_dt,
           COUNT(DISTINCT invoice) AS frequency,
           SUM(revenue)            AS gross_rev
    FROM dbo.v_sales
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
canc AS (
    SELECT customer_id, SUM(revenue) AS canc_rev
    FROM dbo.v_returns
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
base AS (
    SELECT l.customer_id,
           DATEDIFF(day, CAST(l.last_dt AS date), '2011-12-09')  AS recency_days,
           l.frequency,
           l.gross_rev + COALESCE(c.canc_rev, 0)                 AS monetary
    FROM last_buy l
    LEFT JOIN canc c ON c.customer_id = l.customer_id
),
scored AS (
    SELECT customer_id, recency_days, frequency, monetary,
           NTILE(5) OVER (ORDER BY recency_days DESC, customer_id) AS R,
           NTILE(5) OVER (ORDER BY frequency,        customer_id) AS F,
           NTILE(5) OVER (ORDER BY monetary,         customer_id) AS M
    FROM base
)
SELECT *,
       CASE WHEN R >= 4 AND F >= 4 THEN 'Champions'
            WHEN R >= 3 AND F >= 3 THEN 'Loyal'
            WHEN R >= 4 AND F <= 2 THEN 'Recent, low frequency'
            WHEN R <= 2 AND F >= 3 THEN 'At risk'
            ELSE 'Lapsed, low frequency'
       END AS segment
FROM scored;
GO

-- Check: customers and revenue per segment
SELECT segment,
       COUNT(*)                                                       AS n_customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)             AS customer_pct,
       ROUND(SUM(monetary), 0)                                        AS revenue,
       ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1)   AS revenue_pct
FROM dbo.v_rfm
GROUP BY segment
ORDER BY revenue DESC;
