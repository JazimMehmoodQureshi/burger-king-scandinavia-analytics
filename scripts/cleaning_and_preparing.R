library(readxl)
library(dplyr)
library(stringr)
library(writexl)
library(janitor)
library(tidyverse)
library(stringdist)
library(tidyr)


# 1. CLEANING LOCATION DATA

# the file was obtained to figure out exactly what city each store is in, so we can append these cities to the store IDs in the sales data file.
# however the locations file is unclean and unstructured.

#### basic inspection ####

location_data <- read_excel("locations.xlsx", col_names = TRUE)

loc_data <- location_data %>%
  filter(Location != "Burger King") %>%
  mutate(
    country = Group %>%
      str_remove("^BK\\s*") %>%
      str_squish(),
    code = str_extract(Location, "\\b\\d{4}\\b"),
    city = Location %>%
      str_remove("^BK\\s*") %>%
      str_remove("\\b\\d{4}\\b") %>%
      str_replace_all("-", " ") %>%
      str_squish()
  ) %>%
  select(country, code, city)

View(loc_data)

## This is the initial cleaning where we gave a structure to our location data.
## The data has been divided into three columns, city and code are the most important ones.
## The initial cleaning included:
##    1. Removing the BK suffixes from country column
##    2. Extracting 4 Digit code from the location and assigning it a separate column (there was no standard form on how the data was saved, code could be at start end or mid)
##    3. Remove the extra characters like dashes and extra spaces

# basic glimpse
glimpse(loc_data)

# counts and NAs
loc_data %>% summarise(
  n = n(),
  countries = n_distinct(country),
  codes_unique = n_distinct(code),
  cities_unique = n_distinct(city),
  code_na = sum(is.na(code) | str_trim(code) == "" | tolower(code) == "na"),
  city_na = sum(is.na(city) | str_trim(city) == "" | tolower(city) == "na")
)

# Null values clearly exist and they'll need to be handled.

# frequency table of country and code counts
loc_data %>% tabyl(country) %>% arrange(desc(n))
loc_data %>% tabyl(code) %>% arrange(desc(n)) %>% slice(1:40)



loc_clean <- loc_data %>%
  # ensure columns exist
  rename_with(~ c("country","code","city")[1:length(.)]) %>%
  mutate(
    country = na_if(str_trim(country), ""),
    country = if_else(tolower(country) %in% c("na","n/a","none","unknown","unk"), NA_character_, country),
    code = na_if(str_trim(code), ""),
    code = if_else(tolower(code) %in% c("na","n/a","none","unknown","unk"), NA_character_, code),
    city = na_if(str_squish(str_trim(city)), ""),
    city = if_else(tolower(city) %in% c("na","n/a","none","unknown","shop","store","branch"), NA_character_, city)
  )

loc_clean <- loc_clean %>%
  mutate(code_orig = code) %>%
  # remove commas/spaces and keep digits only where appropriate
  mutate(code = str_extract(code, "\\d+")) %>%
  mutate(code_num = as.integer(code))   # NA if non-numeric



# standardizing city names


clean_city <- function(x){
  x %>%
    str_replace_all("[[:punct:]]+", " ") %>%    # replace punctuation with space
    str_squish() %>%
    str_to_lower() %>%
    str_replace_all("\\b(iy|ii)\\b", "") %>%
    str_to_title()
}

loc_clean <- loc_clean %>%
  mutate(city_clean = if_else(is.na(city), NA_character_, clean_city(city)))

View(loc_clean)

levels(as.factor(loc_clean$city_clean))



# City Names Validity Check

valid_StoreNames <- c(
  "Aabybro", "Aeter", "Alesund Moa", "Ålesund Storsenter", "Algard", "Alslev",
  "Arendal", "Arsta", "Årsta", "Avd Trøjborg", "Barkarby", "Bergen Horisont",
  "Bergen Storsenter", "Bergen Strandgaten", "Bk Slagelse", "Bodo City Nord",
  "Borlange", "Brande", "Brokelandsheia", "Brøndby", "Brotorvet",
  "Burger Kind Mjölby", "Burger King Esbjerg Gjesing", "Burger King Haninge",
  "Burger King Motala", "Burger King Ørestad", "Burger King Rosersberg",
  "Burlov", "Buskerud", "Copenhagen Fields", "Delsjomotet", "Delsjömotet",
  "Digerneset", "Elverum", "Esbjerg Broen", "Farmanstredet", "Farsund",
  "Finnsnes Storsenter", "Flekkefjord", "Flemingsberg", "Florø", "Førde",
  "Frederikshavn", "Fredrikstad", "Galten", "Ganddal", "Gislaved", "Gjøvik",
  "Gol", "Granby", "Grenlandsporten", "Guldborgsund", "Haderslev", "Halden",
  "Halmstad", "Hamar Stadion", "Harstad", "Haverslev", "Hjorring",
  "Holmestrand", "Hønefoss", "Horten Linden Park", "Hudiksvall", "Hvam",
  "Innlandsporten", "Ishoj", "Jærhagen", "Jessheim", "Jonkoping",
  "Jyllingevej", "Karlskoga", "Karmsund", "Katrineholm", "Kilen", "Kiruna",
  "Kleppesto", "Klofta", "Knarvik", "Kolding Dt", "Kolding Syd", "Kristiansund",
  "Kristinehamn", "Kungsbacka", "Lagunen", "Laksevag", "Langnes Tromsø",
  "Langronningen", "Laxa", "Lekness Nets", "Levanger", "Lidkoping",
  "Lier Syd", "Lillehammer", "Lillestrom Nets", "Linkoping",
  "Lorenskog Triaden", "Lyngby", "Lystrup", "Mandal", "Manglerud",
  "Mariestad", "Medborgarplatsen", "Metro", "Middelfart", "Molde", "Namsos",
  "Narvik", "Nordstan", "Notodden", "Nyborg", "Oppdal", "Örebro City",
  "Orebro Eurostop", "Orebro Marieberg", "Orestad", "Örestad", "Ornskoldsvik",
  "Oskarshamn", "Oslo City", "Oslo Klingenberg", "Oslo Majorstua",
  "Oslo Mortensrud Senter", "Oslo S", "Oslo Storgata", "Oslo Stovner",
  "Randers 2", "Revetal", "Ribe", "Ringdalsskogen", "Ringsaker E6",
  "Ringsted", "Rödekro", "Rosersberg", "Rygge", "Salen", "Sandefjord",
  "Sandnes Kvadrat", "Sandnes Lura", "Sandvika", "Sartor", "Silkeborg",
  "Sisimiut Greenland", "Skarholmen", "Skärholmen", "Skedsmo",
  "Skien Myren", "Skovde", "Slagelse", "Slependen", "Sodertalje Vasa",
  "Solli", "Solna", "Sorlandsparken", "Sørlandssenteret", "Sortland",
  "Stavanger", "Steinkjer", "Stenhagen", "Stenungsund", "Stjørdal",
  "Stord", "Strømmen", "Sveberg", "Svenstrup", "Tananger", "Telemarksporten",
  "Tiller", "Tocksfors", "Tønder", "Torshavn Faroe Islands", "Troborg",
  "Tromsø Storgata", "Trondheim City Syd", "Trondheim Lade",
  "Trondheim Tunga", "Tyreso", "Ulleval", "Umea", "Uppsala E4",
  "Vågsbygd", "Vanlose", "Värnamo", "Vasterleden Eskilstuna", "Vejle",
  "Vestby", "Vestby Nord", "Viborg", "Vinstra", "Vinterbro", "Volda",
  "Voss Nets"
)



# Keeping only records whose city_clean value is in validated list
loc_clean_filtered <- loc_clean %>%
  dplyr::filter(city_clean %in% valid_StoreNames)

n_before <- nrow(loc_clean)
n_after  <- nrow(loc_clean_filtered)
removed  <- n_before - n_after

cat("Rows before:", n_before, "\n")
cat("Rows after:", n_after, "\n")
cat("Removed:", removed, "\n") #143 "cities" removed

View(loc_clean_filtered)

loc_clean_filtered <- loc_clean_filtered %>%
  mutate(city_clean = word(city_clean, 1))

length(unique(loc_clean_filtered$city_clean))

loc_clean_filtered %>% summarise(
  n = n(),
  countries = n_distinct(country),
  codes_unique = n_distinct(code),
  cities_unique = n_distinct(city),
  code_na = sum(is.na(code) | str_trim(code) == "" | tolower(code) == "na"),
  city_na = sum(is.na(city) | str_trim(city) == "" | tolower(city) == "na")
)

# additional store IDs that were in sales data but not in the location df, they were identified via company reachout

new_records <- data.frame(
  country = c(
    "Sweden","Sweden","Sweden","Sweden","Sweden","Sweden","Sweden","Sweden",
    "Sweden","Sweden","Sweden","Sweden","Norway","Norway","Norway","Norway","Norway",
    "Norway","Denmark","Denmark","Denmark","Denmark","Denmark","Denmark"
  ),
  code = as.character(c(
    6619,6610,6609,6608,6601,6058,6057,6053,6046,6034,6008,6005,
    5525,5511,5094,5076,5018,5004,3307,3304,3303,3034,3020,3018
  )),
  city = c(
    "Sollentuna","Avesta","Haninge","Erikslund","Eksjo","Motala","Mjolby","Svinesund",
    "Vastervik","Kongahalla","Uppsala","Jarna","Leira","Oslo","Drammen","Gyldenloves",
    "Munkegata","Trondheim","Torshavn","Jyllingevej","Hillerod","Frederikshavn",
    "Gjesing","Sillebroen"
  ),
  stringsAsFactors = FALSE
)

library(stringr)
new_records$city_clean <- word(new_records$city, 1)

loc_clean_final <- loc_clean_filtered %>%
  dplyr::select(country, code, city_clean)
loc_clean_final <- dplyr::bind_rows(loc_clean_final, 
                                    new_records %>% select(country, code, city_clean))

str(loc_clean_final)
head(loc_clean_final)
tail(loc_clean_final)

View(loc_clean_final)

any(is.na(loc_clean_final))

# additional nulls found in the city column that need to be addressed
# because their corresponding store IDs do exist in the sales file
# specific store IDs found via company reachout


# creating lookup table

lookup <- data.frame(
  code = c(3018,3020,3034,3303,3304,3307,5004,5018,5076,5094,
           5511,5525,6005,6008,6034,6046,6053,6057,6058,6601,
           6608,6609,6610,6619),

    city_raw = c(
    "Sillebroen",
    "Esbjerq GI Vardevej",
    "Fredikshavn",
    "Hillerod",
    "jyllingevej",
    "Torshavn",
    "Trondheim OT",
    "Munkegata",
    "Gyldenloves qate",
    "CC Drammen",
    "Oslo Torggata",
    "Leira",
    "Jarna",
    "Uppsala E4 DT",
    "Kongahalla",
    "Vastervik",
    "Svinesund",
    "Mjolby",
    "Motala",
    "Eksjo",
    "Erikslund Vasteras",
    "Haninge",
    "Avesta",
    "Sollentuna Centrum")
)

# converting to character for joining
lookup$code <- as.character(lookup$code)

# extracting first word
lookup$city_clean_fixed <- sub(" .*", "", lookup$city_raw)

# joining and overwriting city_clean
loc_clean_final <- loc_clean_final |>
  left_join(lookup |> select(code, city_clean_fixed), by = "code") |>
  mutate(city_clean = ifelse(!is.na(city_clean_fixed),
                             city_clean_fixed,
                             city_clean)) |>
  select(-city_clean_fixed)

View(loc_clean_final)
any(is.na(loc_clean_final)) #found that nulls still exist, but not in cities anymore


# checking where exactly the nulls exist
na_rows <- loc_clean_final[rowSums(is.na(loc_clean_final)) > 0,]
na_rows

#the nulls dont affect us, as store ID does exist in other rows for the same cities/location
loc_clean_final <- na.omit(loc_clean_final)
loc_clean_final
any(is.na(loc_clean_final))
levels(as.factor(loc_clean_final$code))
loc_clean_final<-loc_clean_final %>% 
  mutate(
    code = as.factor(code),
    city = as.factor(city_clean),
    country = as.factor(country)
  ) %>% 
  select(-city_clean)





# SALES DATA CLEANING



sales <- read_excel("sales.xlsx")   # adjust name if needed

glimpse(sales)
summary(sales)
nrow(sales)
ncol(sales)
str(sales)

# Unique store count
length(unique(sales$store))

# MISSING VALUES CHECK
sales %>% 
  summarise(across(everything(), ~ sum(is.na(.)))) %>%
  t()

# Missing percentages
sales %>%
  summarise(across(everything(), ~ mean(is.na(.))*100)) %>%
  t()


# EMPTY STRINGS / "NULL-LIKE" VALUES CHECK

null_like <- c("", " ", "na", "NA", "N/A", "null", "Null", "NULL", "unknown")

sales_null_summary <- sales %>%
  summarise(across(where(is.character),
                   ~ sum(tolower(trimws(.)) %in% null_like)))

sales_null_summary

# CHECKING FOR NEGATIVE OR STRANGE VALUES IN NUMERIC COLUMNS

numeric_cols <- c("gross sales", "net sales", "disc amount",
                  "gross sales b4 disc", "net sales b4 disc")

sales %>% 
  summarise(across(all_of(numeric_cols),
                   list(min = min, max = max, mean = mean),
                   na.rm = TRUE))

# Checking rows where gross or net sales are negative
neg_sales <- sales %>% 
  filter(`gross sales` < 0 | `net sales` < 0)

nrow(neg_sales)
head(neg_sales)

# we're seeing negative values in gross sales columns, which shouldnt be the case

# check for negative values (exclude disc amount)
numeric_check_cols <- c("gross sales",
                        "net sales",
                        "gross sales b4 disc",
                        "net sales b4 disc")


# filter rows where ANY of these columns is negative
neg_rows <- sales %>%
  filter(if_any(all_of(numeric_check_cols), ~ .x < 0))

# View the rows
View(neg_rows)

# Count how many rows have issues
nrow(neg_rows)

# we probed into these rows, and inquired about these negative sales $ values to the company
# some of these exist for the meals served to staff, which is a cost incurred and is ultimately given free of charge
# for other values, these are gift vouchers or items given for free along with other food categories
# for further analysis and our purposes, we will be turning these values into 0,


# Since our analysis focuses on POSITIVE sales performance and store trends,
# setting these negative anomalies to 0 prevents distortion of:
#   - revenue totals
#   - averages
#   - per-store comparisons
#   - forecasting models
# Without removing the rows entirely (to preserve transaction counts).

numeric_fix_cols <- c("gross sales",
                      "net sales",
                      "gross sales b4 disc",
                      "net sales b4 disc")

sales <- sales %>%
  mutate(across(all_of(numeric_fix_cols),
                ~ ifelse(.x < 0, 0, .x)))


# Fixing Discount Values (Making All Discounts Positive)

# Justification:
# Discount values appear as negative numbers in the raw POS export 
# because they reduce the total bill. For analysis, it is more 
# intuitive and industry-standard to represent discounts as positive 
# amounts (i.e., "customer received a discount of X"). 
# Converting all discount values to absolute values improves:
#   - clarity in reporting,
#   - consistency across calculations,
#   - correct aggregation of total discount amounts.


sales <- sales %>%
  mutate(`disc amount` = abs(`disc amount`))



# DATE CHECK RANGE, NAs, DUPLICATE DATES

summary(sales$date)

# Unique dates
length(unique(sales$date))





# VALIDATING CATEGORY COLUMNS (order type, major group, family group)

sales %>% count(`order type`)
sales %>% count(`Order Type Number`)
sales %>% count(`major group`)
sales %>% count(`Major Group Number`)
sales %>% count(`family group`)
sales %>% count(`Family Group Number`)



# BASIC CLEANING (converting types)


sales <- sales %>%
  mutate(
    date = as.Date(date),
    `Order Type Number` = as.factor(`Order Type Number`),
    `Major Group Number` = as.factor(`Major Group Number`),
    `Family Group Number` = as.factor(`Family Group Number`),
    store = as.factor(store)
  )

sales <- sales %>%
  select(
    date,
    store,
    `order type`,
    `major group`,
    `family group`,
    `gross sales`,
    `net sales`,
    `disc amount`,
    `gross sales b4 disc`,
    `net sales b4 disc`
  )

    # Dropped columns:
  # OT                   # always same value, no analytical relevance
  # source_file          # only indicates import source, irrelevant for analytics
  # Order Type Number    # duplicate numeric version of 'order type', redundant
  # Major Group Number   # numeric code without meaning; 'major group' text is clearer
  # Family Group Number  # same reason as above; coded hierarchy not needed
  


# we previously found null values in order type
# those only accounted for roughly 1% of our data, we drop those


# Removing rows where order type is missing or invalid


null_like <- c("", " ", "na", "n/a", "null", "unknown")

sales <- sales %>%
  filter(
    !is.na(`order type`),                      # remove real NA
    !(tolower(trimws(`order type`)) %in% null_like)   # remove blank/null-like values
  )

any(is.na(sales))

loc_clean_final


# Adding the city names in the sales data frame, using our clean loc file


sales <- sales %>%
  mutate(store = as.character(store))

loc_clean_final <- loc_clean_final %>%
  mutate(code = as.character(code))
loc_clean_single <- loc_clean_final %>%
  distinct(code, .keep_all = TRUE)


sales_withcity <- sales %>%
  left_join(loc_clean_single, by = c("store" = "code"))


# checking results and nulls

sum(is.na(sales_withcity$city))

sales_withcity %>% filter(is.na(city)) %>% distinct(store)
# checking where the nulls are.
# one 3012 store, the corresponding data did not exist
# the other 4 stores start with the prefix of 9, those stores simply do not exist, these are test stores



# Removing rows where store has no matching city in location file

stores_to_drop <- c("3012", "9921", "9945", "9470", "9946")

sales_withcity <- sales_withcity %>%
  filter(!(store %in% stores_to_drop))

sum(is.na(sales_withcity$city))
sum(is.na(sales_withcity))



# Weather Data


weather_data <- read_excel("weather_data.xlsx")
weather_data
View(weather_data)


# Ensuring matching data types

sales_withcity <- sales_withcity %>%
  mutate(
    date = as.Date(date),
    city = as.character(city)
  )

weather_data <- weather_data %>%
  mutate(
    date = as.Date(date),
    city = as.character(city)
  )


weather_data %>%
  count(date, city) %>%
  filter(n > 1)

weather_daily <- weather_data %>%
  group_by(date, city) %>%
  summarise(
    temp_max = max(temp_max, na.rm = TRUE),
    temp_min = min(temp_min, na.rm = TRUE),
    temp_mean = mean(temp_mean, na.rm = TRUE),
    precipitation = sum(precipitation, na.rm = TRUE),
    rain_binary = max(rain_binary, na.rm = TRUE),
    snow_binary = max(snow_binary, na.rm = TRUE),
    weathercode = first(weathercode),
    .groups = "drop"
  )

sales_weather <- sales_withcity %>%
  left_join(weather_daily, by = c("date", "city"))

nrow(sales_weather)
nrow(sales_withcity)

colSums(is.na(sales_weather))

sales_weather %>%
  filter(is.na(temp_max)) %>%
  distinct(city)



# we are dropping these cities as data for these do not exist in the mateo database called through an API (jupyter notebook attached).

sales_Final <- sales_weather %>%
  filter(!is.na(temp_max))

sales_Final %>%
  filter(is.na(temp_max)) %>%
  distinct(city)

colSums(is.na(sales_Final))


# making column names more sensible
colnames(sales_Final)
sales_Final <- sales_Final %>%
  rename(
    date                   = date,
    store_id               = store,
    order_type             = `order type`,
    major_group            = `major group`,
    family_group           = `family group`,
    gross_sales            = `gross sales`,
    net_sales              = `net sales`,
    discount_amount        = `disc amount`,
    gross_sales_before_disc = `gross sales b4 disc`,
    net_sales_before_disc   = `net sales b4 disc`,
    country                = country,
    city                   = city,
    temp_max               = temp_max,
    temp_min               = temp_min,
    temp_mean              = temp_mean,
    precipitation          = precipitation,
    rain_binary            = rain_binary,
    snow_binary            = snow_binary,
    weather_code           = weathercode
  )


# Fuel price data


# Read the weekly fuel prices file

df <- read.csv("prices_df.csv")

# structure check shows weekly data, we will need daily extrapolation

head(df)

# Adding proper country names

df$country <- dplyr::case_when(
  df$country_code == "SE" ~ "Sweden",
  df$country_code == "DK" ~ "Denmark",
  df$country_code == "NO" ~ "Norway"
)

# Converting date to Date type

df$date <- as.Date(df$date, format = "%m/%d/%Y")

# Checking for missing values before imputation

colSums(is.na(df))   # just to show why we're imputing
is.na(df) # exist in final two rows of Norway

# Imputing missing Norway diesel prices using Norway average

nor_avg <- mean(df$diesel[df$country_code == "NO"], na.rm = TRUE)
df$diesel[df$country_code == "NO" & is.na(df$diesel)] <- nor_avg

# Norway values are in USD, converting to EUR (rate used: 1 USD = 0.85 EUR)
df$diesel[df$country_code == "NO"] <- df$diesel[df$country_code == "NO"] * 0.85

# Creating full daily date range (Aug + Sep 2025)
full_dates <- seq.Date(from = as.Date("2025-07-28"),
                       to   = as.Date("2025-09-30"),
                       by = "day")

# Expanding data to daily for each country


dailyFuel <- df |>
  complete(country_code, date = full_dates) |>   # creates missing days for each country
  arrange(country_code, date) |>
  group_by(country_code) |>
  tidyr::fill(diesel, .direction = "down") |>     # weekly updates → carry last known forward
  tidyr::fill(diesel, .direction = "up") |>       # fill initial gaps (e.g., before Aug 4)
  ungroup()

# Adding country names again after expansion
dailyFuel$country <- dplyr::case_when(
  dailyFuel$country_code == "SE" ~ "Sweden",
  dailyFuel$country_code == "DK" ~ "Denmark",
  dailyFuel$country_code == "NO" ~ "Norway"
)

# final check
head(dailyFuel)
tail(dailyFuel)

# Joining the prices with the df

sales_Final <- sales_Final %>%
  left_join(dailyFuel, by = c("date", "country"))


view(sales_Final)



# adding weekend variable

sales_Final <- sales_Final %>%
  mutate(
    date = as.Date(date),
    weekend = ifelse(wday(date, week_start = 1) >= 5, 1, 0)
  )




view(sales_Final)


table(colSums(is.na(sales_Final)))
colSums(is.na(sales_Final))



# write_xlsx(sales_Final, "final_df.xlsx")











