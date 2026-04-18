library(dplyr)
library(ggplot2)
library(cluster)
library(factoextra)
library(gridExtra)
library(readxl)
library(melt)

df <- read_excel("final_df.xlsx")

# Replace df with your dataset name
data <- df



# Aggregating netsales on date and store

clust <- data %>%
  filter(code != 3309) %>%
  group_by(date, code) %>%
  summarise(
    net_sales = sum(net_sales, na.rm = TRUE),
    sales_meals   = sum(if_else(family_group == "Meals", net_sales, 0), na.rm = TRUE),
    sales_burgers = sum(if_else(family_group %in% c("Burgers", "Whoppers", "LTO Burgers"), net_sales, 0), na.rm = TRUE),
    sales_snacks  = sum(if_else(family_group %in% c("Sides", "Fries", "Desserts", "Shakes", "Dips & Dressing"), net_sales, 0), na.rm = TRUE),
    sales_eat_out = sum(if_else(order_type %in% c("Delivery", "DT", "T.Away", "Pickup"), net_sales, 0), na.rm = TRUE),
    sales_eat_in  = sum(if_else(order_type == "Eat In", net_sales, 0), na.rm = TRUE)
  )

# Calculating Means per store on each attribute

c1 <- clust %>%
  group_by(code) %>%
  summarise(across(net_sales:sales_eat_in, mean, na.rm = TRUE)) %>%
  ungroup()


# Scale

c1_scaled <- c1 %>% select(-code) %>% scale()

# PCA check
pca_c1 <- prcomp(c1_scaled, scale. = TRUE)
print(summary(pca_c1))



# Hclust

dist_matrix <- dist(c1_scaled)
hclust_result <- hclust(dist_matrix, method = "ward.D2")
plot(hclust_result, main = "HClust Dendrogram (Ward.D2)", xlab = "", sub = "")



# Elbow Plot

wcss <- sapply(1:10, function(k){
  set.seed(4321)
  km <- kmeans(c1_scaled, centers = k, nstart = 25)
  km$tot.withinss
})
elbow_df <- data.frame(k = 1:10, wcss = wcss)

ggplot(elbow_df, aes(x = k, y = wcss)) +
  geom_point(size = 2) + geom_line() + theme_minimal() +
  labs(title = "Elbow Curve (WCSS)", x = "k", y = "Total within-cluster SS")



# Silhouette  for k = 2:10 

sil_avg <- sapply(2:10, function(k){
  set.seed(4321)
  km <- kmeans(c1_scaled, centers = k, nstart = 25)
  sil <- silhouette(km$cluster, dist_matrix)
  mean(sil[, 3], na.rm = TRUE)   # average silhouette width
})
sil_df <- data.frame(k = 2:10, avg_sil = sil_avg)

ggplot(sil_df, aes(x = k, y = avg_sil)) +
  geom_point(size = 2) + geom_line() + theme_minimal() +
  labs(title = "Average Silhouette vs k", x = "k", y = "Average silhouette width")

print(sil_df) 


# silhouette plots for k = 2,3,4

set.seed(4321)
km_list <- lapply(2:4, function(k) kmeans(c1_scaled, centers = k, nstart = 25))
names(km_list) <- paste0("k", 2:4)
sil_list <- lapply(km_list, function(km) silhouette(km$cluster, dist_matrix))


# visualize

fviz_silhouette(sil_list$k2) 
fviz_silhouette(sil_list$k3) 
fviz_silhouette(sil_list$k4)


# choosing best k by max average silhouette 
best_k <- sil_df$k[which.max(sil_df$avg_sil)]
cat("Best k by average silhouette:", best_k, "\n")


# Final K-Means with best_k
set.seed(4321)
final_km <- kmeans(c1_scaled, centers = best_k, nstart = 50)
c1$kmeans_cluster <- final_km$cluster



# HClust labels at best_k and silhouette for hclust at best_k

h_best <- cutree(hclust_result, k = best_k)
sil_h_best <- silhouette(h_best, dist_matrix)
cat("HClust avg silhouette (k =", best_k, "):", mean(sil_h_best[, 3], na.rm = TRUE), "\n")


# KMeans silhouette (best_k)
sil_k_best <- silhouette(final_km$cluster, dist_matrix)
cat("KMeans avg silhouette (k =", best_k, "):", mean(sil_k_best[, 3], na.rm = TRUE), "\n")



# visualize both silhouettes
# For K-Means Clustering

fviz_silhouette(sil_k_best,
                main = "Silhouette Plot for K-Means Clustering",
                print.summary = TRUE)

# For Hierarchical Clustering

fviz_silhouette(sil_h_best,
                main = "Silhouette Plot for Hierarchical Clustering",
                print.summary = TRUE) # Ensure summary table is printed



# cluster summaries 

cluster_summary <- c1 %>%
  group_by(kmeans_cluster) %>%
  summarise(across(net_sales:sales_eat_in, mean, na.rm = TRUE),
            n = n()) %>%
  arrange(desc(net_sales))
print(cluster_summary)




# Comparing HClust vs KMeans at chosen k

comparison_df <- data.frame(code = c1$code,
                            KMeans = c1$kmeans_cluster,
                            HClust = h_best)

match_pct <- mean(comparison_df$KMeans == comparison_df$HClust) * 100
cat("Match % between HClust and KMeans (k =", best_k, "):", round(match_pct, 2), "%\n")
print(head(comparison_df, 20))



# separation ratio for final kmeans

sep_ratio <- final_km$betweenss / final_km$tot.withinss
cat("KMeans separation ratio (between/within):", round(sep_ratio, 3), "\n")





# Extracting unique store-country-city mapping from original data

store_info <- data %>%
  filter(code != 3309) %>%
  select(code, country, city) %>%
  distinct()


# Merging with c1 (which has final cluster labels)

c1_final <- c1 %>%
  left_join(store_info, by = "code")




# Country-level cluster distribution


country_cluster_count <- c1_final %>%
  group_by(country, kmeans_cluster) %>%
  summarise(n_stores = n(), .groups = "drop") %>%
  arrange(desc(n_stores))

print(country_cluster_count)



# City-level cluster distribution #####


city_cluster_count <- c1_final %>%
  group_by(country, city, kmeans_cluster) %>%
  summarise(n_stores = n(), .groups = "drop") %>%
  arrange(country, city)

print(city_cluster_count, n = 200)




# Country-level sales characteristics by cluster


country_cluster_summary <- c1_final %>%
  group_by(country, kmeans_cluster) %>%
  summarise(
    avg_net_sales  = mean(net_sales, na.rm = TRUE),
    avg_meals      = mean(sales_meals, na.rm = TRUE),
    avg_burgers    = mean(sales_burgers, na.rm = TRUE),
    avg_snacks     = mean(sales_snacks, na.rm = TRUE),
    avg_eat_out    = mean(sales_eat_out, na.rm = TRUE),
    avg_eat_in     = mean(sales_eat_in, na.rm = TRUE),
    n_stores       = n(),
    .groups = "drop"
  ) %>%
  arrange(country, kmeans_cluster)

head(country_cluster_summary, 10)



# cluster counts by country
ggplot(country_cluster_count, aes(x = country, y = n_stores, fill = factor(kmeans_cluster))) +
  geom_col(position = "stack") +
  labs(title = "Cluster Distribution by Country",
       x = "Country",
       y = "No. of Stores",
       fill = "Cluster") +
  theme_minimal()














