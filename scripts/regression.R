library(readxl)
library(dplyr)
library(rpart)
library(rpart.plot)


df <- read_excel("final_df.xlsx")

# structure check
str(df)
summary(df$net_sales)
table(df$country)
table(df$order_type)
table(df$major_group)

# format variables
df <- df %>%
  mutate(
    country      = factor(country),
    city         = factor(city),      
    code         = factor(code),      
    order_type   = factor(order_type),
    major_group  = factor(major_group),
    family_group = factor(family_group),
    weekend      = factor(weekend, levels = c(0, 1), labels = c("Weekday", "Weekend")),
    rain_binary  = factor(rain_binary, levels = c(0, 1), labels = c("NoRain", "Rain")),
    snow_binary  = factor(snow_binary, levels = c(0, 1), labels = c("NoSnow", "Snow"))
  )


# keeping only rows with non-missing and positive net_sales

df_model <- df %>%
  filter(!is.na(net_sales),
         net_sales > 0)

model1 <- lm(
  net_sales ~ discount + price + weekend +
    country + order_type + major_group +
    temp_mean + precipitation + rain_binary + snow_binary,
  data = df_model
)

summary(model1)

par(mfrow = c(2, 2))
plot(model1)
par(mfrow = c(1, 1))


# after diagnostics, a better model, using log to spread out the net sales distribution
# because its pretty skewed
  

df <- read_excel("final_df.xlsx")

df2 <- df %>%
  rename(fuel_price = price) %>%           
  mutate(
    country      = factor(country),
    city         = factor(city),
    code         = factor(code),
    order_type   = factor(order_type),
    major_group  = factor(major_group),
    family_group = factor(family_group),
    weekend      = factor(weekend, levels = c(0, 1), labels = c("Weekday", "Weekend")),
    rain_binary  = factor(rain_binary, levels = c(0, 1), labels = c("NoRain", "Rain")),
    snow_binary  = factor(snow_binary, levels = c(0, 1), labels = c("NoSnow", "Snow"))
  ) %>%
  filter(!is.na(net_sales), net_sales > 0) %>%      # keep positive sales
  mutate(
    log_net_sales = log(net_sales)                  # natural log
  )

model2 <- lm(
  log_net_sales ~ discount + fuel_price + weekend +
    country + order_type + major_group +
    temp_mean + precipitation + rain_binary + snow_binary,
  data = df2
)

summary(model2)

par(mfrow = c(2, 2))
plot(model2)
par(mfrow = c(1, 1))


# moving onto regression trees

set.seed(123)

tree1 <- rpart(
  log_net_sales ~ discount + fuel_price + weekend +
    country + order_type + major_group +
    temp_mean + precipitation + rain_binary + snow_binary,
  data = df2,
  method = "anova",
  control = rpart.control(
    cp = 0.001,     # complexity parameter (start a bit small)
    minbucket = 500 # avoid tiny leaves, keep tree business-friendly
  )
)


# Checking complexity table
printcp(tree1)
plotcp(tree1)

# Choose cp that minimizes cross-validated error
best_cp <- tree1$cptable[which.min(tree1$cptable[,"xerror"]), "CP"]

tree_pruned <- prune(tree1, cp = best_cp)

# Plot the pruned tree
rpart.plot(tree_pruned, type = 2, extra = 1, fallen.leaves = TRUE)



# improving the process

set.seed(123)

tree_simple <- rpart(
  log_net_sales ~ discount + fuel_price + weekend +
    country + order_type + major_group,
  data = df2,
  method = "anova",
  control = rpart.control(
    cp        = 0.005,   # stronger regularization (fewer splits)
    minbucket = 5000,    # each terminal node must have >= 5000 obs
    maxdepth  = 4        # at most 4 levels of splits
  )
)

printcp(tree_simple)



# choose best cp for this simpler tree
best_cp <- tree_simple$cptable[which.min(tree_simple$cptable[,"xerror"]), "CP"]
tree_pruned <- prune(tree_simple, cp = best_cp)

rpart.plot(
  tree_simple,
  type = 2,          # split labels on nodes
  extra = 101,       # predicted value + % of data
  under = TRUE,
  faclen = 0,        # do not abbreviate factor labels
  tweak = 1.5,       # enlarge text and spacing (default = 1)
  fallen.leaves = TRUE,
  branch = 0.5,      # thicker branches
  shadow.col = "gray",  # optional subtle shadow
  split.cex = 1.4,   # make split text even larger
  nn.cex = 1.4,      # node number size (if shown)
  main = "Regression Tree for log(Net Sales)"
)

