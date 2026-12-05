USE OnlineRetail;
GO

-- 5. Revenue concentration (Pareto), net revenue = sales + cancellations (negative)
-- Note: SQL Server compares text case-insensitively, so stock codes like 85123a and 85123A
-- are one product (4707 products; a case-sensitive tool such as pandas would count 4877).

-- 5a. How many products make up 80% of net revenue? (expected: 1038 of 4707 = 22.1%)
WITH gross AS (
    SELECT stock_code, SUM(revenue) AS gross_rev
    FROM dbo.v_sales
    GROUP BY stock_code
),
canc AS (
    SELECT stock_code, SUM(revenue) AS canc_rev
    FROM dbo.v_returns
    GROUP BY stock_code
),
net AS (
    SELECT g.stock_code,
           g.gross_rev + COALESCE(c.canc_rev, 0) AS net_rev
    FROM gross g
    LEFT JOIN canc c ON c.stock_code = g.stock_code
),
ranked AS (
    SELECT stock_code,
           net_rev,
           SUM(net_rev) OVER (ORDER BY net_rev DESC
                              ROWS UNBOUNDED PRECEDING) AS cum_rev,
           SUM(net_rev) OVER ()                         AS total_rev
    FROM net
)
SELECT COUNT(*) AS n_products_for_80,
       (SELECT COUNT(*) FROM net) AS n_products_all,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM net), 1) AS pct_of_products
FROM ranked
WHERE cum_rev - net_rev < 0.8 * total_rev;

-- 5b. How many customers make up 80% of net revenue? (expected: 1376 of 5852 = 23.5%)
-- Only invoices with a customer ID are included.
WITH gross AS (
    SELECT customer_id, SUM(revenue) AS gross_rev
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
net AS (
    SELECT g.customer_id,
           g.gross_rev + COALESCE(c.canc_rev, 0) AS net_rev
    FROM gross g
    LEFT JOIN canc c ON c.customer_id = g.customer_id
),
ranked AS (
    SELECT customer_id,
           net_rev,
           SUM(net_rev) OVER (ORDER BY net_rev DESC
                              ROWS UNBOUNDED PRECEDING) AS cum_rev,
           SUM(net_rev) OVER ()                         AS total_rev
    FROM net
)
SELECT COUNT(*) AS n_customers_for_80,
       (SELECT COUNT(*) FROM net) AS n_customers_all,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM net), 1) AS pct_of_customers
FROM ranked
WHERE cum_rev - net_rev < 0.8 * total_rev;

-- 5c. Revenue share of the top 1% and top 10% of customers (expected: 31.2 and 63.2)
WITH gross AS (
    SELECT customer_id, SUM(revenue) AS gross_rev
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
net AS (
    SELECT g.customer_id,
           g.gross_rev + COALESCE(c.canc_rev, 0) AS net_rev
    FROM gross g
    LEFT JOIN canc c ON c.customer_id = g.customer_id
),
ranked AS (
    SELECT customer_id,
           net_rev,
           ROW_NUMBER() OVER (ORDER BY net_rev DESC) AS rn,
           COUNT(*) OVER ()                          AS n_all,
           SUM(net_rev) OVER ()                      AS total_rev
    FROM net
)
SELECT
    ROUND(100.0 * SUM(CASE WHEN rn <= ROUND(0.01 * n_all, 0) THEN net_rev END)
          / MAX(total_rev), 1) AS top_1pct_share,
    ROUND(100.0 * SUM(CASE WHEN rn <= ROUND(0.10 * n_all, 0) THEN net_rev END)
          / MAX(total_rev), 1) AS top_10pct_share
FROM ranked;
