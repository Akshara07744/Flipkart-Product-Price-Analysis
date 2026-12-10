USE Flipkart;

SELECT * from dbo.fk;

-- Total data available
SELECT count(*) from fk;

-- main categories in data
SELECT main_category from fk;

-- Brands available in data
SELECT brand from fk;

-- Highest and Lowest Price Product

-- Cheapest
SELECT TOP 1 
       product_name,main_category,retail_price
FROM fk
ORDER BY 3 ASC;


-- Expensive
SELECT TOP 1 
       product_name,main_category,retail_price
FROM fk
ORDER BY 3 DESC;

-- What are the average retail price and average discounted price?

SELECT avg(retail_price) as "Avg_retailPrice",
       avg(discounted_price) as "Avg_DiscountedlPrice"
FROM fk;


-- What is the average discount percentage?
SELECT round(avg(discount_pct),2) 
from fk;

--  How many products are FK Advantage and how many are not?

SELECT is_FK_Advantage_product,count(*) AS "Product_count"
from fk
group by is_FK_Advantage_product;

-- How many products have a NULL rating, and how many have a rating of 0?

SELECT 
SUM(CASE WHEn product_rating IS NULL THEN 1 ELSE 0 END) AS "NO Ratings",
SUM(CASE WHEn product_rating =0 THEN 1 ELSE 0 END) AS "Zero Ratings"
FROM fk; 

-- How many products have brand Unknown?
SELECT count(product_name) AS "Num of Products"
FROM fk
WHERE brand = 'Unknown';

SELECT brand from fk;


-- How many products have sub_category_1 = Not Specified?
SELECT count(product_name) AS "Num of Products"
from fk
WHERE sub_category_1 = 'Not Specified';

--  Does any pid repeat?

SELECT pid,count(*) AS "Duplicate_Count"
from fk
group by pid
having count(*)>1;  -- No duplicate pid

-- How many products are in each category, largest first?

SELECT 
       main_category,
      count(product_name) AS "Product_Count"
FROM fk
GROUP BY main_category
ORDER BY 2 DESC;

-- What are the average price and average discount per category?
SELECT 
    main_category,
    round(avg(retail_price),2) AS "Average Price",
    round(avg(discounted_price),2) AS "Average Discount"
FROM fk
GROUP BY main_category;

SELECT main_Category,product_name from fk;



-- Which categories average more than 50% discount (with at least 100 products)?

SELECT main_category, 
       round(avg(discount_pct),2) AS "avg_discount_pct",
       count(DISTINCT pid) AS "no_of_products"
from fk
group by main_category
having avg(discount_pct)>50 AND count(DISTINCT pid) >=100;

-- What are the 3 most expensive products in each category?
SELECT sub_category_1,retail_price,rnk
from(
SELECT sub_category_1,retail_price,
rank() over(Partition by sub_category_1 order by retail_price DESC) AS rnk
from fk ) AS ranked_product
where rnk <=3
order by rnk ASC;

--  Who are the top 10 brands by product count (excluding Unknown)

SELECT 
        TOP 10 
        brand,
        count(DISTINCT pid) as "Product_Count"
from fk
where brand <> 'Unknown'
group by brand
order by 2 DESC;


-- Which brands have the highest average discount (with at least 20 products)?

SELECT brand,round(avg(discount_pct),2) as "avg_discount" ,count(DISTINCT pid) as "count_of_products"
from fk
group by brand
having count(DISTINCT pid) >=3
order by 2 DESC;

-- How many products have no discount (0%)?

SELECT count(DISTINCT pid) as "no_of_products"
from fk
where discount_pct = 0;

-- How many products fall in each discount slab (0%, 1-25%, 26-50%, 51-75%, 75%+)?
SELECT
  SUM(CASE WHEN discount_pct = 0  THEN 1 ELSE 0 END) AS "Discount 0%",
  SUM(CASE WHEN discount_pct > 0  AND discount_pct <= 25 THEN 1 ELSE 0 END) AS "Discount 1-25%",
  SUM(CASE WHEN discount_pct > 25 AND discount_pct <= 50 THEN 1 ELSE 0 END) AS "Discount 26-50%",
  SUM(CASE WHEN discount_pct > 50 AND discount_pct <= 75 THEN 1 ELSE 0 END) AS "Discount 51-75%",
  SUM(CASE WHEN discount_pct > 75 THEN 1 ELSE 0 END) AS "Discount 75%+"
FROM fk;


--  How many Budget (under 500), Mid (500-2000) and Premium (2000+) products are there, and what is each bucket's average discount?

SELECT Bucket,
       count(DISTINCT pid) AS "no_of_products",
       round(avg(discount_pct),2) AS "Avg_discount"
FROM (SELECT 
    pid,
    discount_pct,
    CASE 
       WHEN discounted_price<500 THEN 'Budget'
       WHEN discounted_price>=500 AND discounted_price<2000 THEN 'Medium'
       ELSE 'Premium'
    END AS Bucket
FROM fk) AS labeled
GROUP BY Bucket;


-- What is the average rating, counting rated products only?


select count(DISTINCT pid) as "count_of_products",
       avg(product_rating) as "avg_rating"
from fk
where product_rating IS NOT NULL; 

-- What percentage of products are rated, by category?

SELECT main_category AS 'Category',
       count(DISTINCT pid) AS 'Total',
       round(CAST(count(DISTINCT CASE WHEN product_rating IS NOT NULL THEN pid END)AS FLOAT)/count(DISTINCT pid)*100,2) AS 'Rated_Products'  
FROM fk 
GROUP BY main_category
ORDER BY 3 DESC;

-- Which category has the highest average rating (with at least 30 rated products)?
SELECT 
     main_category as "Category",
     round(avg(product_rating),2) as "avg_rating",
     COUNT(DISTINCT CASE WHEN product_rating IS NOT NULL THEN pid END) AS 'Rated_Products'
from fk
group by main_category
HAVING COUNT(DISTINCT CASE WHEN product_rating IS NOT NULL THEN pid END) >= 30
ORDER BY 2,3 ASC; 


