-- ==========================
-- Carmen Sandiego: SQL Clues 
-- Tables: countries, cities, countrylanguages
-- ==========================


\pset pager off
\set ECHO none

-- Clue #1: We recently got word that someone fitting Carmen Sandiego's description has been traveling through Southern Europe. She's most likely traveling someplace where she won't be noticed, so find the least populated country in Southern Europe, and we'll start looking for her there.
 
-- Write SQL query here
\echo 'Clue 1 — least populated country in Southern Europe'
WITH smallest_country AS (
  SELECT code, name, population
  FROM countries
  WHERE region = 'Southern Europe'
  ORDER BY population ASC
  LIMIT 1
)
SELECT name, population
FROM smallest_country;

returns:

Clue 1 — least populated country in Southern Europe
             name              | population 
-------------------------------+------------
 Holy See (Vatican City State) |       1000


-- Clue #2: Now that we're here, we have insight that Carmen was seen attending language classes in this country's officially recognized language. Check our databases and find out what language is spoken in this country, so we can call in a translator to work with you.

-- Write SQL query here

\echo 'Clue 2 — official language(s) of that country'
WITH smallest_country AS (
  SELECT code, name
  FROM countries
  WHERE region = 'Southern Europe'
  ORDER BY population ASC
  LIMIT 1
)
SELECT s.name AS country, cl.language, cl.isofficial, cl.percentage
FROM countrylanguages cl
JOIN smallest_country s ON s.code = cl.countrycode
WHERE cl.isofficial = true
ORDER BY cl.percentage DESC;

returns:

Clue 2 — official language(s) of that country
            country            | language | isofficial | percentage 
-------------------------------+----------+------------+------------
 Holy See (Vatican City State) | Italian  | t          |          0


-- Clue #3: We have new news on the classes Carmen attended – our gumshoes tell us she's moved on to a different country, a country where people speak only the language she was learning. Find out which nearby country speaks nothing but that language.

-- Write SQL query here
\echo 'Clue 3 — Southern Europe country where 100% speak that language'
WITH smallest_country AS (
  SELECT code
  FROM countries
  WHERE region = 'Southern Europe'
  ORDER BY population ASC
  LIMIT 1
),
toplang AS (
  SELECT cl.language
  FROM countrylanguages cl
  JOIN smallest_country s ON s.code = cl.countrycode
  ORDER BY cl.percentage DESC
  LIMIT 1
)
SELECT c.name AS country, cl.language, cl.percentage
FROM countries c
JOIN countrylanguages cl ON cl.countrycode = c.code
WHERE c.region = 'Southern Europe'
  AND cl.language = (SELECT language FROM toplang)
  AND cl.percentage = 100;

returns:
Clue 3 — Southern Europe country where 100% speak that language
country   | language | percentage 
------------+----------+------------
 San Marino | Italian  |        100
-- Clue #4: We're booking the first flight out – maybe we've actually got a chance to catch her this time. There are only two cities she could be flying to in the country. One is named the same as the country – that would be too obvious. We're following our gut on this one; find out what other city in that country she might be flying to.

-- Write SQL query here

\echo 'Clue 4 — the other city in that country (not the one named the same as the country)'
WITH smallest_country AS (
  SELECT code
  FROM countries
  WHERE region = 'Southern Europe'
  ORDER BY population ASC
  LIMIT 1
),
toplang AS (
  SELECT cl.language
  FROM countrylanguages cl
  JOIN smallest_country s ON s.code = cl.countrycode
  ORDER BY cl.percentage DESC
  LIMIT 1
),
target_country AS (
  SELECT DISTINCT c.code, c.name
  FROM countries c
  JOIN countrylanguages cl ON cl.countrycode = c.code
  WHERE c.region = 'Southern Europe'
    AND cl.language = (SELECT language FROM toplang)
    AND cl.percentage = 100
)
SELECT ci.name AS other_city, ci.population
FROM cities ci
JOIN target_country tc ON tc.code = ci.countrycode
WHERE ci.name <> tc.name
ORDER BY ci.population DESC;

returns:
Clue 4 — the other city in that country (not the one named the same as the country)
 other_city | population 
------------+------------
 Serravalle |       4802

-- Clue #5: Oh no, she pulled a switch – there are two cities with very similar names, but in totally different parts of the globe! She's headed to South America as we speak; go find a city whose name is like the one we were headed to, but doesn't end the same. Find out the city, and do another search for what country it's in. Hurry!

-- Write SQL query here

\echo 'Clue 5 — South American city with similar name-start to the other city'
WITH smallest_country AS (
  SELECT code
  FROM countries
  WHERE region = 'Southern Europe'
  ORDER BY population ASC
  LIMIT 1
),
toplang AS (
  SELECT cl.language
  FROM countrylanguages cl
  JOIN smallest_country s ON s.code = cl.countrycode
  ORDER BY cl.percentage DESC
  LIMIT 1
),
target_country AS (
  SELECT DISTINCT c.code, c.name
  FROM countries c
  JOIN countrylanguages cl ON cl.countrycode = c.code
  WHERE c.region = 'Southern Europe'
    AND cl.language = (SELECT language FROM toplang)
    AND cl.percentage = 100
),
other_city AS (
  -- the "other" city we found in Clue 4 (e.g., Serravalle)
  SELECT ci.name
  FROM cities ci
  JOIN target_country tc ON tc.code = ci.countrycode
  WHERE ci.name <> tc.name
  ORDER BY ci.population DESC
  LIMIT 1
),
prefix AS (
  -- take the first 4 characters of that city (adjustable)
  SELECT lower(left(name,4)) AS p FROM other_city
)
SELECT ci.name AS possible_match, co.name AS country, ci.population
FROM cities ci
JOIN countries co ON co.code = ci.countrycode
WHERE co.continent = 'South America'
  AND lower(ci.name) LIKE (SELECT p || '%' FROM prefix)
  AND lower(ci.name) <> (SELECT lower(name) FROM other_city)
ORDER BY ci.population DESC
LIMIT 5;

returns:
Clue 5 — South American city with similar name-start to the other city
 possible_match | country | population 
----------------+---------+------------
 Serra          | Brazil  |     302666

-- Clue #6: We're close! Our South American agent says she just got a taxi at the airport, and is headed towards
-- the capital! Look up the country's capital, and get there pronto! Send us the name of where you're headed and we'll
-- follow right behind you!

-- Write SQL query here

\echo 'Clue 6 — capital of the country that contains that South American city'
WITH candidate_city AS (
  WITH smallest_country AS (
    SELECT code
    FROM countries
    WHERE region = 'Southern Europe'
    ORDER BY population ASC
    LIMIT 1
  ),
  toplang AS (
    SELECT cl.language
    FROM countrylanguages cl
    JOIN smallest_country s ON s.code = cl.countrycode
    ORDER BY cl.percentage DESC
    LIMIT 1
  ),
  target_country AS (
    SELECT DISTINCT c.code, c.name
    FROM countries c
    JOIN countrylanguages cl ON cl.countrycode = c.code
    WHERE c.region = 'Southern Europe'
      AND cl.language = (SELECT language FROM toplang)
      AND cl.percentage = 100
  ),
  other_city AS (
    SELECT ci.name
    FROM cities ci
    JOIN target_country tc ON tc.code = ci.countrycode
    WHERE ci.name <> tc.name
    ORDER BY ci.population DESC
    LIMIT 1
  ),
  prefix AS (
    SELECT lower(left(name,4)) AS p FROM other_city
  )
  SELECT ci.*, co.name AS country_name
  FROM cities ci
  JOIN countries co ON co.code = ci.countrycode
  WHERE co.continent = 'South America'
    AND lower(ci.name) LIKE (SELECT p || '%' FROM prefix)
    AND lower(ci.name) <> (SELECT lower(name) FROM other_city)
  ORDER BY ci.population DESC
  LIMIT 1
)
SELECT cand.name AS matched_city,
       cand.countrycode,
       ctry.name AS country,
       cap.name AS capital_name,
       cap.id AS capital_city_id
FROM candidate_city cand
JOIN countries ctry ON ctry.code = cand.countrycode
LEFT JOIN cities cap ON cap.id = ctry.capital;

returns:
Clue 6 — capital of the country that contains that South American city
 matched_city | countrycode | country | capital_name | capital_city_id 
--------------+-------------+---------+--------------+-----------------
 Serra        | BRA         | Brazil  | Brasília     |             211

-- Clue #7: She knows we're on to her – her taxi dropped her off at the international airport, and she beat us to the boarding gates. We have one chance to catch her, we just have to know where she's heading and beat her to the landing dock. Lucky for us, she's getting cocky. She left us a note (below), and I'm sure she thinks she's very clever, but if we can crack it, we can finally put her where she belongs – behind bars.


--               Our playdate of late has been unusually fun –
--               As an agent, I'll say, you've been a joy to outrun.
--               And while the food here is great, and the people – so nice!
--               I need a little more sunshine with my slice of life.
--               So I'm off to add one to the population I find
--               In a city of ninety-one thousand and now, eighty five.


-- We're counting on you, gumshoe. Find out where she's headed, send us the info, and we'll be sure to meet her at the gates with bells on.

\echo 'Clue 7 — city with population ~91,085 and what population+1 would be'
SELECT name, countrycode, population, population + 1 AS population_plus_one
FROM cities
WHERE population BETWEEN 91080 AND 91090
ORDER BY population DESC;

returns:
Clue 7 — city with population ~91,085 and what population+1 would be
     name     | countrycode | population | population_plus_one 
--------------+-------------+------------+---------------------
 Santa Monica | USA         |      91084 |               91085
 Idlib        | SYR         |      91081 |               91082