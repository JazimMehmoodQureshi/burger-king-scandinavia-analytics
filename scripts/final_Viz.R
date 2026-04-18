library(ggplot2)      
library(dplyr)        
library(scales)       
library(viridis)      
library(rnaturalearth)
library(rnaturalearthdata)
library(sf)             
library(readxl)         
library(lubridate)
library(maps)



final_df <- read_excel("final_df.xlsx")

# View the first few rows
head(final_df)
str(df)
summary(final_df)
final_df<-final_df %>% 
rename(fuel_price=price)



# VISUALISATIONS SECTION A

numeric_summary <- final_df %>%
  select(gross_sales, net_sales,
         fuel_price) %>%
  summarise(across(everything(),
                   list(mean = mean, median = median,
                        sd = sd, min = min, max = max),
                   na.rm = TRUE))
numeric_summary<-t(numeric_summary)
numeric_summary
View(numeric_summary)

# ---------------------------------------------------------
# 1. PREPARE DATA
# ---------------------------------------------------------

df_plot <- final_df %>% 
  mutate(
    date = as.Date(date),
    day = weekdays(date),
    day = factor(day, 
                 levels = c("Monday","Tuesday","Wednesday","Thursday","Friday","Saturday","Sunday"),
                 labels = c("Mon","Tue","Wed","Thu","Fri","Sat","Sun"))
  ) %>%
  group_by(country, day) %>%
  summarise(total_sales = sum(net_sales, na.rm = TRUE), .groups = "drop") %>%
  group_by(country) %>%
  mutate(share = total_sales / sum(total_sales)) %>%
  ungroup()

# ---------------------------------------------------------
# 2. COLOR PALETTE (MATCHING PROVIDED VISUAL EXACTLY)
# ---------------------------------------------------------

colors <- c(
  "Mon" = "#e6f0fa",
  "Tue" = "#cfe4f5",
  "Wed" = "#a8d1ea",
  "Thu" = "#7ab8dd",
  "Fri" = "#4d9acb",
  "Sat" = "#2f76b4",
  "Sun" = "#003f88"
)

# ---------------------------------------------------------
# 3. PLOT
# ---------------------------------------------------------

ggplot(df_plot, aes(x = country, y = share, fill = day)) +
  geom_col(color = "white", size = 0.4) +
  
  # Percent labels inside bars
  geom_text(
    aes(label = percent(share, accuracy = 1)),
    position = position_stack(vjust = 0.5),
    color = "white",
    size = 4
  ) +
  
  scale_y_continuous(labels = percent_format()) +
  scale_fill_manual(values = colors) +
  
  labs(
    title = "Sales Contribution by Day of Week",
    subtitle = "Which days generate the most revenue? (Aug–Sept 2025)",
    x = NULL,
    y = "Share of Total Sales",
    fill = "Day of Week"
  ) +
  
  theme_minimal(base_size = 14) +
  theme(
    plot.title = element_text(face = "bold", size = 18),
    plot.subtitle = element_text(size = 13, margin = margin(b = 10)),
    axis.title.y = element_text(size = 13),
    legend.position = "right",
    legend.title = element_text(size = 13),
    legend.text = element_text(size = 12)
  )

# ---------------------------------------------------------
# PREPARE DATA
# ---------------------------------------------------------

df_week <- final_df %>%
  mutate(
    date = as.Date(date),
    period = ifelse(weekend == 1, "Weekend", "Weekday")
  ) %>%
  group_by(country, period) %>%
  summarise(total_sales = sum(gross_sales, na.rm = TRUE), .groups = "drop") %>%
  group_by(country) %>%
  mutate(share = total_sales / sum(total_sales)) %>%
  ungroup()

# ---------------------------------------------------------
# COLOR PALETTE (MATCHES THE VISUAL EXACTLY)
# ---------------------------------------------------------

colors_week <- c(
  "Weekday" = "#23395d",
  "Weekend" = "#47a5ff"
)

# ---------------------------------------------------------
# PLOT: WEEKDAY VS WEEKEND SHARE
# ---------------------------------------------------------

ggplot(df_week, aes(x = country, y = share, fill = period)) +
  geom_col(color = "white", size = 0.4) +
  
  geom_text(
    aes(label = percent(share, accuracy = 1)),
    position = position_stack(vjust = 0.5),
    color = "white",
    size = 5
  ) +
  
  scale_y_continuous(labels = percent_format()) +
  scale_fill_manual(values = colors_week) +
  
  labs(
    title = "Revenue Share: Weekend vs. Weekday",
    subtitle = "Data for August & September 2025",
    x = NULL,
    y = "Share of Total Sales",
    fill = "Time Period"
  ) +
  
  theme_minimal(base_size = 14) +
  theme(
    plot.title = element_text(size = 18, face = "bold"),
    plot.subtitle = element_text(size = 12, margin = margin(b = 10)),
    legend.position = "top",
    legend.title = element_text(size = 12),
    legend.text = element_text(size = 11)
  )

# ---------------------------------------------------------
# PREPARE DATA
# ---------------------------------------------------------

df_ts <- final_df %>%
  mutate(date = as.Date(date)) %>%
  group_by(date, country) %>%
  summarise(total_gross_sales = sum(gross_sales, na.rm = TRUE), .groups = "drop") %>%
  filter(date >= as.Date("2025-08-04") & date <= as.Date("2025-09-29"))

# ---------------------------------------------------------
# PLOT: DAILY SALES PERFORMANCE BY COUNTRY
# ---------------------------------------------------------

ggplot(df_ts, aes(x = date, y = total_gross_sales, color = country)) +
  geom_line(size = 1) +
  geom_point(size = 1.5) +
  
  scale_x_date(
    date_breaks = "1 week",
    date_labels = "%b %d"
  ) +
  
  scale_y_continuous(labels = comma_format()) +
  
  labs(
    title = "Daily Sales Performance by Country",
    subtitle = "Tracking volatility over the 2-month period",
    x = "Date",
    y = "Total Gross Sales",
    color = "Country"
  ) +
  
  theme_minimal(base_size = 13) +
  theme(
    plot.title = element_text(size = 18, face = "bold"),
    plot.subtitle = element_text(size = 12, margin = margin(b = 10)),
    legend.position = "right"
  )



# VISUALISATIONS SECTION B

data <- final_df
bk <- data

# ========================================
# 1. Total Net Sales by Weather Condition for All Countries Combined (Percentage)
# ========================================

# Filter the data for specific order types (Eat In, Take Away, DT, Delivery)
top_order_types <- c("Eat In", "T.Away", "DT", "Delivery")
filtered_data <- data %>% filter(order_type %in% top_order_types)

# Calculate total sales by weather condition and percentage
overall_sales_weather <- data %>%
  group_by(weather_label) %>%
  summarise(total_sales = sum(net_sales)) %>%
  mutate(percentage_sales = total_sales / sum(total_sales) * 100)  # Calculate percentage of total sales

# Plot the total net sales by weather condition
ggplot(overall_sales_weather, aes(x = weather_label, y = percentage_sales, fill = weather_label)) +
  geom_bar(stat = "identity", color = "black", size = 0.9) +  # Bar chart with black outlines
  labs(title = "Total Net Sales by Weather Condition (Overall)",
       x = "Weather Condition", 
       y = "Percentage of Total Net Sales") +
  scale_y_continuous(labels = scales::percent_format(scale = 1)) +  # Format y-axis as percentages
  scale_fill_manual(values = c("steelblue", "tomato", "mediumvioletred", "lightseagreen", "goldenrod")) +  # 5 colors for 5 weather conditions
  theme_minimal() +
  theme(
    axis.text.x = element_text(angle = 45, hjust = 1, size = 12),  # Rotate x-axis labels
    plot.title = element_text(size = 16, face = "bold", hjust = 0.5),  # Bold and center title
    axis.title = element_text(size = 14, face = "bold"),
    axis.text.y = element_text(face = "bold")
  )


# ========================================
# 2. Sales for Clear Days (No Rain, No Snow)
# ========================================

# Filter data for clear days (no rain and no snow)
clear_days_df <- bk %>% filter(rain_binary == 0, snow_binary == 0)  # No rain and no snow

# Group by 'country' and 'family_group' to calculate total 'net_sales' for each group during clear days
clear_sales_by_country_family <- clear_days_df %>%
  group_by(country, family_group) %>%
  summarise(net_sales = sum(net_sales, na.rm = TRUE))

# Plot Sales for Clear Days, differentiated by Country
ggplot(clear_sales_by_country_family, aes(x = family_group, y = net_sales, fill = country)) +
  geom_bar(stat = 'identity', position = 'dodge', color = "black", size = 1.0) +  # Black border with thicker size
  labs(title = 'Sales by Family Group on Clear Days (Differentiated by Country)', 
       x = 'Family Group', 
       y = 'Net Sales (in local currency)',
       fill = 'Country') +
  theme_minimal() +
  theme(
    axis.text.x = element_text(angle = 90, hjust = 1, face = "bold"), # Make x-axis labels bold
    axis.text.y = element_text(face = "bold"), # Make y-axis labels bold
    axis.title.x = element_text(size = 14, face = "bold"),  # Make x-axis label bold
    axis.title.y = element_text(size = 14, face = "bold"),  # Make y-axis label bold
    legend.title = element_text(size = 12), # Customize legend title size
    panel.grid.major = element_line(size = 0.5, linetype = "solid", color = "gray"), # Add major grid lines
    panel.grid.minor = element_line(size = 0.25, linetype = "dotted", color = "gray"), # Add minor grid lines
    panel.background = element_blank(), # Remove background panel
    plot.background = element_blank()  # Remove background from the entire plot
  ) + 
  facet_wrap(~country) +  # This will create a separate plot for each country
  scale_y_continuous(labels = label_comma()) # Remove scientific notation from y-axis


# ========================================
# 3. Sales for Rainy vs Clear Days by Product Categories
# ========================================

# Filter data for clear days and rainy days
clear_days_df <- bk %>% filter(rain_binary == 0)  # 0 represents no rain
rainy_days_df <- bk %>% filter(rain_binary == 1)  # 1 represents rain or drizzle

# Group by 'country' and 'family_group' to calculate total 'net_sales' for each group on clear days
clear_sales_by_country_family <- clear_days_df %>%
  group_by(country, family_group) %>%
  summarise(net_sales = sum(net_sales, na.rm = TRUE))

# Group by 'country' and 'family_group' to calculate total 'net_sales' for each group on rainy days
rainy_sales_by_country_family <- rainy_days_df %>%
  group_by(country, family_group) %>%
  summarise(net_sales = sum(net_sales, na.rm = TRUE))

# Plot Sales for Rainy Days, differentiated by Country
ggplot(rainy_sales_by_country_family, aes(x = family_group, y = net_sales, fill = country)) +
  geom_bar(stat = 'identity', position = 'dodge', color = 'black', size = 0.75) +
  labs(title = 'Sales by Family Group on Rainy Days (Differentiated by Country)', 
       x = 'Family Group', 
       y = 'Net Sales (in local currency)',
       fill = 'Country') +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 90, hjust = 1, face = "bold"), # Make x-axis labels bold
        axis.text.y = element_text(face = "bold"), # Make y-axis labels bold
        axis.title.x = element_text(size = 14, face = "bold"),  # Make x-axis label bold
        axis.title.y = element_text(size = 14, face = "bold"),  # Make y-axis label bold
        legend.title = element_text(size = 12)) + 
  facet_wrap(~country) +  # This will create a separate plot for each country
  scale_y_continuous(labels = label_comma()) # Remove scientific notation from y-axis


# ========================================
# 4. Sales by Weekend vs Weekday by Order Type and Country
# ========================================

# Filter for the order types you want (Delivery, DT, T.Away, Eat In)
total_sales_weekend_weekday_order_type_country <- bk %>%
  filter(order_type %in% c("Delivery", "DT", "T.Away", "Eat In")) %>%
  group_by(country, weekend, order_type) %>%
  summarise(total_net_sales = sum(net_sales, na.rm = TRUE))

# Calculate the total sales per 'weekend' and 'country'
total_sales_per_group <- total_sales_weekend_weekday_order_type_country %>%
  group_by(country, weekend) %>%
  summarise(total_sales = sum(total_net_sales, na.rm = TRUE))

# Merge total sales with the original dataset to calculate the percentage of each order type
total_sales_weekend_weekday_order_type_country <- total_sales_weekend_weekday_order_type_country %>%
  left_join(total_sales_per_group, by = c("country", "weekend")) %>%
  mutate(percentage_sales = total_net_sales / total_sales * 100)  # Calculate the percentage of each order type

# Plot the weekend vs weekday sales by order type with percentage labels
ggplot(total_sales_weekend_weekday_order_type_country, aes(x = weekend, y = total_net_sales, fill = order_type)) +
  geom_bar(stat = 'identity', position = 'stack', color = "black", size = 1.5) +  # Stacked bars with black borders
  labs(title = "Weekend vs Weekday Sales by Order Type and Country", 
       x = "Weekend vs Weekday", 
       y = "Total Net Sales (in local currency)") +
  theme_minimal() +
  theme(
    axis.title.x = element_text(size = 16, face = "bold"),  # Larger, bold x-axis title
    axis.title.y = element_text(size = 16, face = "bold"),  # Larger, bold y-axis title
    axis.text.x = element_text(size = 12, face = "bold"),  # Bold x-axis labels
    axis.text.y = element_text(size = 12, face = "bold"),  # Bold y-axis labels
    plot.title = element_text(size = 18, face = "bold", hjust = 0.5),  # Bold and centered title
    panel.grid.major = element_line(size = 0.5, linetype = "solid", color = "gray90"),  # Subtle grid lines
    panel.grid.minor = element_line(size = 0.25, linetype = "dotted", color = "gray90"),  # Minor dotted grid lines
    panel.background = element_blank(),  # Remove background panel
    plot.background = element_blank(),  # Remove plot background
    axis.ticks = element_line(color = "black"),  # Black axis ticks
    axis.line = element_line(color = "black")  # Black axis lines
  ) +
  scale_fill_manual(values = c("lightblue", "lightgreen", "lightcoral", "lightsalmon")) +  # Soft, complementary colors
  facet_wrap(~country) +  # Create separate plots for each country
  geom_text(aes(label = paste0(round(percentage_sales, 1), "%")), 
            position = position_stack(vjust = 0.5), size = 4, color = "white", fontface = "bold") +  # Bold percentage labels
  scale_y_continuous(labels = scales::label_comma())  # Apply comma formatting to the y-axis labels


# ========================================
# 5. Sales by Product Category and Order Type Across All Countries
# ========================================

# Group the data by product category and order type, and calculate net sales
sales_by_category_order_type <- filtered_data %>%
  group_by(country, family_group, order_type) %>%
  summarise(net_sales = sum(net_sales, na.rm = TRUE)) %>%
  ungroup()

# Create the plot for all countries combined with all products, bold axis labels, and y-axis sales figures
ggplot(sales_by_category_order_type, aes(x = family_group, y = net_sales, fill = order_type)) +
  geom_bar(stat = "identity", position = "stack", size = 0.9, show.legend = TRUE) +  # Removed the outlines
  labs(title = "Sales by Product Category and Order Type Across All Countries", 
       x = "Product Category", y = "Net Sales") +
  scale_y_continuous(labels = scales::label_comma()) +  # Format y-axis labels with commas
  scale_fill_manual(values = c("steelblue", "tomato", "mediumvioletred", "lightseagreen")) +  # Custom color palette
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 12),  # Rotate x-axis labels for readability
        axis.title = element_text(size = 14, face = "bold"),  # Bold axis titles
        axis.text.y = element_text(face = "bold"),  # Bold y-axis tick labels
        plot.title = element_text(size = 16, face = "bold", hjust = 0.5),  # Bold and center title
        legend.title = element_text(size = 12),  # Style legend title
        legend.text = element_text(size = 10),   # Style legend text
        legend.position = "right")  # Place legend on the right side




# SECTION C : MAPS

# ========================================
# 2. Loading and Exploring the Data
# ========================================
coordinates <- read_excel("coordinates.xlsx") 
bk <- data  # Assuming 'data' is the main dataset
head(bk)

# ========================================
# 3. Merging Coordinates with the Sales Data
# ========================================
bk_with_coords <- left_join(bk, coordinates, by = c("city" = "city"))
head(bk_with_coords)

# ========================================
# 4. Identify Cities Without Coordinates
# ========================================
unmatched_cities <- setdiff(bk$city, coordinates$city)
print(unmatched_cities)

unmatched_cities_details <- bk %>%
  filter(city %in% unmatched_cities)
head(unmatched_cities_details)

# ========================================
# 5. Clean Data by Removing Rows with Missing Coordinates
# ========================================
bk_with_coords_clean <- bk_with_coords %>%
  filter(!is.na(latitude) & !is.na(longitude))
head(bk_with_coords_clean)

count_cleaned <- nrow(bk_with_coords_clean)
print(paste("Number of rows after removing NAs:", count_cleaned))

finalBurgerKingDataMaps <- bk_with_coords_clean

# ========================================
# 6. Grouping and Aggregating Sales Data by City
# ========================================
clust_cor <- bk %>%
  filter(code != 3309) %>%
  group_by(date, code, city) %>%
  summarise(
    net_sales = sum(net_sales, na.rm = TRUE),
    sales_meals = sum(if_else(family_group == "Meals", net_sales, 0), na.rm = TRUE),
    sales_burgers = sum(if_else(family_group %in% c("Burgers", "Whoppers", "LTO Burgers"), net_sales, 0), na.rm = TRUE),
    sales_snacks = sum(if_else(family_group %in% c("Sides", "Fries", "Desserts", "Shakes", "Dips & Dressing"), net_sales, 0), na.rm = TRUE),
    sales_eat_out = sum(if_else(order_type %in% c("Delivery", "DT", "T.Away", "Pickup"), net_sales, 0), na.rm = TRUE),
    sales_eat_in = sum(if_else(order_type == "Eat In", net_sales, 0), na.rm = TRUE)
  )

c_cor <- clust_cor %>%
  group_by(city) %>%
  summarise(across(net_sales, mean, na.rm = TRUE)) %>%
  ungroup()

coor_df <- coordinates %>% 
  left_join(c_cor, by = c("city")) %>% 
  filter(!is.na(city) & !is.na(latitude) & !is.na(net_sales))

# ========================================
# 7. Plotting Map with Net Sales by City in Scandinavia
# ========================================
scandinavia_data <- finalBurgerKingDataMaps %>%
  filter(country %in% c("Denmark", "Sweden", "Norway"))

world_map <- map_data("world")
country_colors <- c("Denmark" = "lightblue", "Sweden" = "lightgreen", "Norway" = "lightcoral")
scandinavia_map <- world_map %>%
  filter(region %in% c("Denmark", "Sweden", "Norway"))

ggplot() +
  geom_polygon(data = world_map, aes(x = long, y = lat, group = group), fill = "lightgray", color = "black", size = 0.5) +
  scale_fill_manual(values = country_colors, guide = "none") +
  geom_point(data = coor_df, aes(x = longitude, y = latitude, color = net_sales),size = 1.75, alpha = 0.6) +
  scale_size_continuous(name = "Net Sales", range = c(3, 6)) +
  scale_color_viridis(name = "Net Sales", option = "C") +
  coord_cartesian(xlim = c(5, 30), ylim = c(55, 71)) +
  labs(title = "Net Sales by City in Scandinavia", x = "Longitude", y = "Latitude", caption = "Source: Burger King Sales Data") +
  geom_text(data = data.frame(country = c("Denmark", "Sweden", "Norway"), longitude = c(10.0, 18.0, 10.5), latitude = c(56.0, 62.0, 64.0)),
            aes(x = longitude, y = latitude, label = country), fontface = "bold", size = 4)
