/*
---------------------------------------------------------
BIKE RENTAL OPERATIONS & GROWTH ANALYSIS
---------------------------------------------------------
Author: KAONE EDWARD
Database: MySQL 8.0
Description: Comprehensive analysis of 15,000+ rides to 
identify peak usage, user behavior, and growth trends.
---------------------------------------------------------
*/

-- 1. DATA AUDIT & HYGIENE
-- Checking for missing values in critical columns
SELECT
    SUM(CASE WHEN ride_id IS NULL OR ride_id = '' THEN 1 ELSE 0 END) AS null_ride_ids,
    SUM(CASE WHEN user_id IS NULL OR user_id = '' THEN 1 ELSE 0 END) AS null_user_ids,
    SUM(CASE WHEN start_time IS NULL THEN 1 ELSE 0 END) AS null_start_time,
    SUM(CASE WHEN end_time IS NULL THEN 1 ELSE 0 END) AS null_end_time
FROM bike_rentals.rides;

-- Checking for "False Starts" (Trips < 2 mins or 0.1km)
SELECT
    SUM(IF(distance_km <= 0.1, 1, 0)) AS zero_distance_trips,
    SUM(IF(TIMESTAMPDIFF(MINUTE, start_time, end_time) < 2, 1, 0)) AS short_duration_trips
FROM bike_rentals.rides;



-- 2. OPERATIONAL PERFORMANCE
-- Identifying the "Peak Hour" for fleet demand
SELECT
    EXTRACT(HOUR FROM start_time) AS hour_of_day,
    COUNT(*) AS ride_count
FROM bike_rentals.rides
GROUP BY hour_of_day
ORDER BY ride_count DESC
LIMIT 1;

-- Analyzing Station Net Flow (Supply vs Demand)
WITH departures AS (
    SELECT start_station_id, COUNT(*) AS total_departures
    FROM bike_rentals.rides
    GROUP BY 1
),
arrivals AS (
    SELECT end_station_id, COUNT(*) AS total_arrivals
    FROM bike_rentals.rides
    GROUP BY 1
)
SELECT 
    s.station_name,
    d.total_departures,
    a.total_arrivals,
    (a.total_arrivals - d.total_departures) AS net_flow
FROM bike_rentals.stations AS s
JOIN departures d ON s.station_id = d.start_station_id
JOIN arrivals a ON s.station_id = a.end_station_id
ORDER BY net_flow ASC;


-- 3. USER BEHAVIOR & SEGMENTATION
-- Comparing Casual vs Subscriber usage patterns
SELECT 
    u.membership_level,
    COUNT(r.ride_id) AS total_rides,
    ROUND(AVG(r.distance_km), 2) AS avg_distance_km,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, r.start_time, r.end_time)), 2) AS avg_duration_mins
FROM bike_rentals.rides AS r
JOIN bike_rentals.users AS u ON r.user_id = u.user_id
GROUP BY u.membership_level
ORDER BY total_rides DESC;

-- Categorizing trips by duration
SELECT
    CASE
        WHEN TIMESTAMPDIFF(MINUTE, start_time, end_time) <= 10 THEN 'Short (<=10m)'
        WHEN TIMESTAMPDIFF(MINUTE, start_time, end_time) BETWEEN 11 AND 30 THEN 'Medium (11-30m)'
        ELSE 'Long (>30m)'
    END AS ride_category,
    COUNT(*) AS count_of_rides
FROM bike_rentals.rides
GROUP BY ride_category
ORDER BY count_of_rides DESC;


-- 4. GROWTH ANALYTICS
-- Tracking Month-over-Month (MoM) User Acquisition
WITH monthly_signups AS (
    SELECT 
        DATE_FORMAT(created_at, '%Y-%m-01') AS signup_month,
        COUNT(user_id) AS new_user_count
    FROM bike_rentals.users
    GROUP BY signup_month
)
SELECT 
    signup_month,
    new_user_count,
    LAG(new_user_count) OVER (ORDER BY signup_month) AS previous_month_count,
    ROUND((new_user_count - LAG(new_user_count) OVER (ORDER BY signup_month)) / 
    NULLIF(LAG(new_user_count) OVER (ORDER BY signup_month), 0) * 100, 2) AS mom_growth_pct
FROM monthly_signups
ORDER BY signup_month;
