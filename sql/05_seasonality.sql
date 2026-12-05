USE OnlineRetail;
GO

-- 6. Seasonality: monthly net revenue, seasonal index, year over year, weekday, hour

-- 6a. Net revenue per month (expected: 25 rows; 2009-12 ~778180, 2010-11 ~1394454, 2011-11 ~1427121)
-- Revenue in v_returns is negative, so a plain SUM over both views gives net revenue.
-- Dec 2011 is incomplete (data ends 9 Dec 2011), so it is excluded from steps 6b-6c.
WITH m AS (
    SELECT DATEFROMPARTS(YEAR(invoice_date), MONTH(invoice_date), 1) AS month_start, revenue
    FROM dbo.v_sales
    UNION ALL
    SELECT DATEFROMPARTS(YEAR(invoice_date), MONTH(invoice_date), 1), revenue
    FROM dbo.v_returns
)
SELECT month_start,
       ROUND(SUM(revenue), 0) AS net_rev
FROM m
GROUP BY month_start
ORDER BY month_start;

-- 6b. Seasonal index = month revenue / average month of the same year,
-- averaged over 2010 and 2011, Jan-Nov only (expected: Nov 1.83, Oct 1.38, Sep 1.20, Feb 0.67)
WITH m AS (
    SELECT DATEFROMPARTS(YEAR(invoice_date), MONTH(invoice_date), 1) AS month_start, revenue
    FROM dbo.v_sales
    UNION ALL
    SELECT DATEFROMPARTS(YEAR(invoice_date), MONTH(invoice_date), 1), revenue
    FROM dbo.v_returns
),
monthly AS (
    SELECT month_start, SUM(revenue) AS net_rev
    FROM m
    WHERE month_start >= '2010-01-01' AND month_start <= '2011-11-01'   -- Jan 2010 .. Nov 2011
      AND MONTH(month_start) <= 11                                      -- months present in both years
    GROUP BY month_start
),
indexed AS (
    SELECT YEAR(month_start)  AS yr,
           MONTH(month_start) AS mth,
           net_rev / AVG(net_rev) OVER (PARTITION BY YEAR(month_start)) AS idx
    FROM monthly
)
SELECT mth,
       ROUND(AVG(idx), 2) AS seasonal_index
FROM indexed
GROUP BY mth
ORDER BY mth;

-- 6c. Year over year, Jan-Nov (expected: 2010 ~8377167, 2011 ~8572499, growth ~ +2.3%)
WITH m AS (
    SELECT DATEFROMPARTS(YEAR(invoice_date), MONTH(invoice_date), 1) AS month_start, revenue
    FROM dbo.v_sales
    UNION ALL
    SELECT DATEFROMPARTS(YEAR(invoice_date), MONTH(invoice_date), 1), revenue
    FROM dbo.v_returns
),
monthly AS (
    SELECT month_start, SUM(revenue) AS net_rev
    FROM m
    WHERE month_start >= '2010-01-01' AND month_start <= '2011-11-01'
      AND MONTH(month_start) <= 11
    GROUP BY month_start
)
SELECT YEAR(month_start)       AS yr,
       ROUND(SUM(net_rev), 0)  AS net_rev_jan_nov
FROM monthly
GROUP BY YEAR(month_start)
ORDER BY yr;

-- 6d. Gross sales by weekday (0 = Monday; 1 Jan 1900 was a Monday, so this does not depend on language settings)
-- Expected: Thu highest (~4010017), Sat almost zero (~9803)
SELECT DATEDIFF(day, '19000101', invoice_date) % 7 AS weekday_no,
       ROUND(SUM(revenue), 0)                       AS gross_rev
FROM dbo.v_sales
GROUP BY DATEDIFF(day, '19000101', invoice_date) % 7
ORDER BY weekday_no;

-- 6e. Gross sales by hour (expected: 15 rows, peak at 12:00 ~2785112)
SELECT DATEPART(hour, invoice_date) AS hour_of_day,
       ROUND(SUM(revenue), 0)       AS gross_rev
FROM dbo.v_sales
GROUP BY DATEPART(hour, invoice_date)
ORDER BY hour_of_day;
