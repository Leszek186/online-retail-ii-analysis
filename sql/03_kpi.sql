USE OnlineRetail;
GO

-- 4. Net revenue and headline KPIs (built on v_sales and v_returns)
-- Gross revenue, cancellations (revenue in v_returns is negative), net revenue
-- (expected: gross ~19642692, cancelled ~716426, net ~18926266, cancelled share 3.65%)
WITH k AS (
    SELECT (SELECT SUM(revenue)  FROM dbo.v_sales)   AS gross,
           (SELECT -SUM(revenue) FROM dbo.v_returns) AS cancelled
)
SELECT gross,
       cancelled,
       gross - cancelled                    AS net,
       ROUND(100.0 * cancelled / gross, 2)  AS cancelled_pct
FROM k;

-- Invoices and customers with an ID (expected: 39516 and 5852)
-- COUNT(DISTINCT) ignores NULL customer_id, so guest invoices are not counted as customers
SELECT COUNT(DISTINCT invoice)     AS n_invoices,
       COUNT(DISTINCT customer_id) AS n_customers
FROM dbo.v_sales;
