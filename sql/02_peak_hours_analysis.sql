#I made research and i found that this dataset stored in UTC so we should covert it from UTC to Austin/chicago !!! But first we check for NuLLS values !!

# Visualizing the data revealed an anomalous 3 AM peak which proved the public dataset stores naive local timestamps under a UTC schema labe so we corrected our extraction to EXTRACT(HOUR FROM start_time) !!

select  
Count (*) AS total_rows,
CountIF(start_time is NULL) AS Null_timestamp , 
CountIF(duration_minutes <= 0) AS invalid_duration,
MIN(start_time) AS oldest_time ,
Max( start_time) AS newest_time
from `bigquery-public-data.austin_bikeshare.bikeshare_trips` ; 
#Total rows : 2916659 ; and we have NO Null Values and no Invalid_Duration !! so we don't need to clean it !!
#CONVERT UTC => AUstin/chicago !!

WITH HOUR_CONV AS(
  SELECT  
    EXTRACT(HOUR from start_time ) AS Hour_day ,
    Count(trip_id) as total_trips , 
    Round(AVG(duration_minutes),2) as avrage_duration_min ,
    ROUND(APPROX_QUANTILES(duration_minutes, 100)[OFFSET(50)], 2) AS median_duration_mins
  from `bigquery-public-data.austin_bikeshare.bikeshare_trips`
  group by Hour_day
)
#SELECT *
#FROM HOUR_CONV
#ORDER BY hour_day;
#now we will add part for % and rank them 
select
hour_day ,
FORMAT("%02d:00=>%02d:59",hour_day,hour_day) AS time_range ,
total_trips ,
ROUND((total_trips * 100)/SUM(total_trips) over(),2) as porcentage_of_trips ,
avrage_duration_min ,
median_duration_mins ,
RANK() over (ORDER BY total_trips DESC) as demand_rank
from HOUR_CONV 
order BY hour_day ASC;
#now i'm ging to compare weekdays vs weekend !!
#BIGQuery sunday => 1 Saturday => 7 
select  
  CASE 
  WHEN EXTRACT(DAYOFWEEK FROM start_time ) IN (1,7) THEN "WEEKEND" 
  else "WEEKDAY"
  End AS day_type ,
  EXTRACT(HOUR FROM DATETIME(start_time, "America/Chicago")) AS hour_of_day,
  COUNT(trip_id) AS total_trips,
  ROUND(AVG(duration_minutes), 2) AS avg_duration_mins 
FROM `bigquery-public-data.austin_bikeshare.bikeshare_trips` 
group by  day_type , hour_of_day 
ORDER BY day_type , hour_of_day;