-- =============================================================
--  SOLUTIONS.sql
--  Project  : Telco Project — i2i Systems
--  Database : Oracle XE 21c
--  Author   : <your-name>
-- =============================================================


-- =============================================================
--  QUESTION 1 — Tariff-Based Customer Queries
-- =============================================================

-- ------------------------------------------------------------
--  1.1  List customers subscribed to the 'Kobiye Destek' tariff
-- ------------------------------------------------------------
/*
  EXPLANATION:
  We join CUSTOMERS with TARIFFS on the shared TARIFF_ID column so we can
  filter by tariff name rather than a hardcoded numeric ID, making the query
  more readable and resilient to ID changes.
  The WHERE clause uses the exact tariff name string 'Kobiye Destek' to isolate
  only subscribers on that specific plan.
  The result set returns the customer ID, name, and city to give a full picture
  of who is on this tariff and where they are located.
*/
SELECT
    c.CUSTOMER_ID,
    c.NAME,
    c.CITY
FROM
    CUSTOMERS c
    JOIN TARIFFS t ON c.TARIFF_ID = t.TARIFF_ID
WHERE
    t.NAME = 'Kobiye Destek'
ORDER BY
    c.CUSTOMER_ID;


-- ------------------------------------------------------------
--  1.2  Find the newest customer subscribed to 'Kobiye Destek'
-- ------------------------------------------------------------
/*
  EXPLANATION:
  Building on query 1.1, we further narrow the result to the single customer
  with the most recent SIGNUP_DATE using the MAX() aggregate function.
  The inner subquery computes the maximum signup date among all 'Kobiye Destek'
  subscribers, and the outer query returns the full customer row matching it.
  This approach handles ties correctly — if two customers signed up on the same
  latest date, both rows are returned.
*/
SELECT
    c.CUSTOMER_ID,
    c.NAME,
    c.CITY,
    c.SIGNUP_DATE
FROM
    CUSTOMERS c
    JOIN TARIFFS t ON c.TARIFF_ID = t.TARIFF_ID
WHERE
    t.NAME = 'Kobiye Destek'
    AND c.SIGNUP_DATE = (
        SELECT MAX(c2.SIGNUP_DATE)
        FROM   CUSTOMERS c2
               JOIN TARIFFS t2 ON c2.TARIFF_ID = t2.TARIFF_ID
        WHERE  t2.NAME = 'Kobiye Destek'
    );


-- =============================================================
--  QUESTION 2 — Tariff Distribution
-- =============================================================

-- ------------------------------------------------------------
--  2.1  Distribution of tariffs among customers
-- ------------------------------------------------------------
/*
  EXPLANATION:
  We GROUP BY tariff name after joining CUSTOMERS and TARIFFS so that each
  row in the result represents one tariff plan with its subscriber count.
  The COUNT(*) function tallies how many customers are assigned to each tariff,
  and ROUND with division by the total gives the percentage share.
  ORDER BY customer_count DESC puts the most popular tariff at the top,
  making the distribution immediately easy to read.
*/
SELECT
    t.NAME                                         AS TARIFF_NAME,
    COUNT(c.CUSTOMER_ID)                           AS CUSTOMER_COUNT,
    ROUND(COUNT(c.CUSTOMER_ID) * 100.0
          / (SELECT COUNT(*) FROM CUSTOMERS), 2)   AS PERCENTAGE
FROM
    TARIFFS   t
    LEFT JOIN CUSTOMERS c ON t.TARIFF_ID = c.TARIFF_ID
GROUP BY
    t.NAME
ORDER BY
    CUSTOMER_COUNT DESC;


-- =============================================================
--  QUESTION 3 — Customer Signup Analysis
-- =============================================================

-- ------------------------------------------------------------
--  3.1  Identify the earliest customers to sign up
-- ------------------------------------------------------------
/*
  EXPLANATION:
  The hint warns that the earliest customers may not have the lowest IDs,
  so we must rely on SIGNUP_DATE rather than CUSTOMER_ID to determine seniority.
  We use MIN(SIGNUP_DATE) in a subquery to find the absolute earliest date,
  then return all customers whose SIGNUP_DATE matches that minimum.
  This correctly handles the case where multiple customers share the same
  earliest signup date.
*/
SELECT
    CUSTOMER_ID,
    NAME,
    CITY,
    SIGNUP_DATE
FROM
    CUSTOMERS
WHERE
    SIGNUP_DATE = (SELECT MIN(SIGNUP_DATE) FROM CUSTOMERS)
ORDER BY
    CUSTOMER_ID;


-- ------------------------------------------------------------
--  3.2  City distribution of the earliest customers
-- ------------------------------------------------------------
/*
  EXPLANATION:
  We reuse the MIN(SIGNUP_DATE) subquery to scope the population to only
  the earliest-joining cohort identified in question 3.1.
  Grouping by CITY and counting gives us the geographic spread of that
  founding customer group across Turkish cities.
  Including the total count per city makes it easy to see which cities
  had the highest concentration of early adopters.
*/
SELECT
    CITY,
    COUNT(*) AS CUSTOMER_COUNT
FROM
    CUSTOMERS
WHERE
    SIGNUP_DATE = (SELECT MIN(SIGNUP_DATE) FROM CUSTOMERS)
GROUP BY
    CITY
ORDER BY
    CUSTOMER_COUNT DESC;


-- =============================================================
--  QUESTION 4 — Missing Monthly Records
-- =============================================================

-- ------------------------------------------------------------
--  4.1  Identify customer IDs with missing monthly records
-- ------------------------------------------------------------
/*
  EXPLANATION:
  MONTHLY_STATS is supposed to have exactly one record per customer, but an
  insertion error left some customers without a row in that table.
  We use NOT EXISTS (alternatively NOT IN) to find every CUSTOMER_ID present
  in CUSTOMERS that has no corresponding row in MONTHLY_STATS.
  This is more reliable than a LEFT JOIN / IS NULL approach when the FK column
  could theoretically be NULL, though in this schema it cannot be.
*/
SELECT
    c.CUSTOMER_ID,
    c.NAME,
    c.CITY,
    c.SIGNUP_DATE
FROM
    CUSTOMERS c
WHERE
    NOT EXISTS (
        SELECT 1
        FROM   MONTHLY_STATS ms
        WHERE  ms.CUSTOMER_ID = c.CUSTOMER_ID
    )
ORDER BY
    c.CUSTOMER_ID;


-- ------------------------------------------------------------
--  4.2  City distribution of customers with missing records
-- ------------------------------------------------------------
/*
  EXPLANATION:
  We wrap the same NOT EXISTS logic inside a GROUP BY query to aggregate the
  missing customers by city, revealing whether the insertion error was
  geographically concentrated or spread randomly.
  COUNT(*) gives the number of affected subscribers in each city.
  Ordering by count descending highlights the most impacted cities first.
*/
SELECT
    c.CITY,
    COUNT(*) AS MISSING_COUNT
FROM
    CUSTOMERS c
WHERE
    NOT EXISTS (
        SELECT 1
        FROM   MONTHLY_STATS ms
        WHERE  ms.CUSTOMER_ID = c.CUSTOMER_ID
    )
GROUP BY
    c.CITY
ORDER BY
    MISSING_COUNT DESC;


-- =============================================================
--  QUESTION 5 — Usage Analysis
-- =============================================================

-- ------------------------------------------------------------
--  5.1  Customers who used at least 75% of their data limit
-- ------------------------------------------------------------
/*
  EXPLANATION:
  We join all three tables so we can compare each customer's DATA_USAGE
  (from MONTHLY_STATS) against the DATA_LIMIT of their subscribed tariff.
  The WHERE condition filters to rows where DATA_USAGE is >= 75% of DATA_LIMIT,
  expressed as ms.DATA_USAGE >= t.DATA_LIMIT * 0.75.
  We exclude tariffs with DATA_LIMIT = 0 (unlimited data plans like 'Kurumsal SMS')
  to avoid a division-by-zero and logically irrelevant results.
*/
SELECT
    c.CUSTOMER_ID,
    c.NAME,
    c.CITY,
    t.NAME                                              AS TARIFF_NAME,
    t.DATA_LIMIT                                        AS DATA_LIMIT_MB,
    ms.DATA_USAGE                                       AS DATA_USED_MB,
    ROUND(ms.DATA_USAGE / t.DATA_LIMIT * 100, 2)       AS DATA_USAGE_PCT
FROM
    CUSTOMERS    c
    JOIN TARIFFS       t  ON c.TARIFF_ID    = t.TARIFF_ID
    JOIN MONTHLY_STATS ms ON c.CUSTOMER_ID  = ms.CUSTOMER_ID
WHERE
    t.DATA_LIMIT > 0
    AND ms.DATA_USAGE >= t.DATA_LIMIT * 0.75
ORDER BY
    DATA_USAGE_PCT DESC;


-- ------------------------------------------------------------
--  5.2  Customers who exhausted ALL package limits
--       (data, minutes, AND SMS fully consumed)
-- ------------------------------------------------------------
/*
  EXPLANATION:
  A customer has fully exhausted their package only when their usage equals
  or exceeds the limit for every resource type: data, minutes, and SMS.
  We again exclude plans where a limit is 0 (meaning that resource is not
  included), because exceeding 0 of 0 is not meaningful exhaustion.
  All three conditions are combined with AND so only customers who maxed out
  every single resource on their tariff appear in the results.
*/
SELECT
    c.CUSTOMER_ID,
    c.NAME,
    c.CITY,
    t.NAME          AS TARIFF_NAME,
    ms.DATA_USAGE,
    ms.MINUTE_USAGE,
    ms.SMS_USAGE
FROM
    CUSTOMERS    c
    JOIN TARIFFS       t  ON c.TARIFF_ID   = t.TARIFF_ID
    JOIN MONTHLY_STATS ms ON c.CUSTOMER_ID = ms.CUSTOMER_ID
WHERE
    t.DATA_LIMIT   > 0 AND ms.DATA_USAGE   >= t.DATA_LIMIT
    AND t.MINUTE_LIMIT > 0 AND ms.MINUTE_USAGE >= t.MINUTE_LIMIT
    AND t.SMS_LIMIT    > 0 AND ms.SMS_USAGE    >= t.SMS_LIMIT
ORDER BY
    c.CUSTOMER_ID;


-- =============================================================
--  QUESTION 6 — Payment Analysis
-- =============================================================

-- ------------------------------------------------------------
--  6.1  Customers with unpaid fees
-- ------------------------------------------------------------
/*
  EXPLANATION:
  We filter MONTHLY_STATS to rows where PAYMENT_STATUS = 'UNPAID', then join
  back to CUSTOMERS to retrieve subscriber details for the report.
  The query only returns customers who actually have a MONTHLY_STATS record;
  customers missing from MONTHLY_STATS (Question 4) are excluded here because
  their payment situation is unknown, not unpaid.
  Results are ordered by city to help operations teams prioritise by region.
*/
SELECT
    c.CUSTOMER_ID,
    c.NAME,
    c.CITY,
    t.NAME           AS TARIFF_NAME,
    t.MONTHLY_FEE    AS FEE_DUE
FROM
    CUSTOMERS    c
    JOIN TARIFFS       t  ON c.TARIFF_ID   = t.TARIFF_ID
    JOIN MONTHLY_STATS ms ON c.CUSTOMER_ID = ms.CUSTOMER_ID
WHERE
    ms.PAYMENT_STATUS = 'UNPAID'
ORDER BY
    c.CITY,
    c.CUSTOMER_ID;


-- ------------------------------------------------------------
--  6.2  Distribution of payment statuses across tariffs
-- ------------------------------------------------------------
/*
  EXPLANATION:
  We GROUP BY both tariff name and payment status to produce a cross-tabulation
  showing how many PAID vs UNPAID records exist for each tariff plan.
  This helps identify whether non-payment is evenly distributed or concentrated
  in specific tariff tiers, which could indicate pricing or service issues.
  COUNT(*) tallies each combination, and ordering by tariff name then status
  makes the output easy to scan row by row.
*/
SELECT
    t.NAME              AS TARIFF_NAME,
    ms.PAYMENT_STATUS,
    COUNT(*)            AS CUSTOMER_COUNT
FROM
    MONTHLY_STATS ms
    JOIN CUSTOMERS c ON ms.CUSTOMER_ID = c.CUSTOMER_ID
    JOIN TARIFFS   t ON c.TARIFF_ID    = t.TARIFF_ID
GROUP BY
    t.NAME,
    ms.PAYMENT_STATUS
ORDER BY
    TARIFF_NAME,
    PAYMENT_STATUS;
