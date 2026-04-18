# Burger King Scandinavia — Store Performance Analytics

**End-to-end retail analytics pipeline on ~730,000 transactions across 197 Burger King stores in Denmark, Norway, and Sweden (Aug–Sept 2025) — integrating internal sales with external weather API and fuel-price data, and applying supervised regression + unsupervised clustering to identify the drivers of store-level performance and segment stores into actionable performance tiers.**

![Net Sales Map](visualizations/01_sales_map_scandinavia.png)

---

## 📌 Project at a Glance

| | |
|---|---|
| **Course / Setting** | DISC 420 — Business Analytics, LUMS |
| **Role** | Full data pipeline ownership — ingestion, cleaning, external data integration, modelling |
| **Dataset size** | ~730,000 daily transactions • 197 stores • 3 countries • 60 raw sales files |
| **Stack** | **R** (dplyr, ggplot2, rpart, cluster, factoextra) • **Python** (requests, pandas — Open-Meteo API) |
| **Techniques** | Multiple Linear Regression (log-linear), Regression Tree, PCA, Hierarchical Clustering (Ward.D2), K-Means |
| **Key headline findings** | Weekends drive **~28% higher sales** • Discounts are the **single strongest revenue lever** • Stores split into **2 performance tiers** (top tier = 2.2× net sales of bottom tier) • Norway stores sell ~73% more than Denmark after controlling for other factors |

---

## 🎯 The Business Problem

The quick service restaurant (QSR) industry is heavily influenced by location, demographics, and environmental factors. Scandinavia is a unique market — high incomes, strong urban-planning regulations, and a health-conscious, sustainability-focused consumer culture — yet global QSR brands like Burger King still grow successfully there. **What drives performance differences between Burger King stores in this region, and can stores be grouped into meaningful segments that management can act on?**

### Research questions

1. What factors are most strongly associated with Burger King net sales across stores in Denmark, Norway, and Sweden?
2. Can Burger King stores be grouped into distinct segments based on their sales patterns, product mix, and channel structure?
3. Do external conditions (economic proxy via fuel prices, and weather indicators) meaningfully contribute to explaining differences in store performance across Scandinavia?

---

## 🗂️ Repository Structure

```
burger-king-scandinavia-analytics/
├── README.md                         ← this file
├── scripts/
│   ├── cleaning_and_preparing.R      ← data pipeline (60 files → final_df)
│   ├── regression.R                  ← Technique 1: regression + regression tree
│   ├── clustering.R                  ← Technique 2: PCA, HClust, K-Means
│   ├── final_Viz.R                   ← business-facing visualizations for the report
│   └── temperatures.ipynb            ← Python notebook for Open-Meteo weather API pulls
├── html/
│   ├── cleaning_and_preparing.html   ← rendered R Markdown outputs
│   ├── regression.html
│   ├── clustering.html
│   └── final_Viz.html
├── visualizations/                   ← PNGs embedded in this README
└── .gitignore
```

> **Note on data:** The raw sales files are proprietary Burger King Scandinavia data and are **not included** in this repository. The pipeline, models, and results shown here are fully reproducible if similar data is supplied.

---

## 🧰 Tech Stack

**R packages**

```
dplyr, tidyr, readxl, stringr, lubridate, janitor,   # data wrangling
ggplot2, scales, sf, rnaturalearth, rnaturalearthdata, # visualization + maps
rpart, rpart.plot,                                    # regression tree
cluster, factoextra,                                  # k-means, silhouette, PCA
corrplot                                              # diagnostics
```

**Python (used once for external API)**

```
requests, pandas, geopy   # weather extraction via Open-Meteo
```

---

## 📓 Live Rendered Notebooks

Full R Markdown outputs rendered as interactive HTML:

- [Data cleaning & preparation](https://JazimMehmoodQureshi.github.io/burger-king-scandinavia-analytics/html/cleaning_and_preparing.html)
- [Regression & regression tree](https://JazimMehmoodQureshi.github.io/burger-king-scandinavia-analytics/html/regression.html)
- [Clustering (PCA + HClust + K-Means)](https://JazimMehmoodQureshi.github.io/burger-king-scandinavia-analytics/html/clustering.html)
- [Final visualizations](https://JazimMehmoodQureshi.github.io/burger-king-scandinavia-analytics/html/final_Viz.html)

## 🔧 The Data Pipeline — How 60 Raw Files Became `final_df`

The project's biggest engineering challenge was turning messy, multi-source raw inputs into a clean, enriched, analysis-ready dataset. The pipeline below is what separates this work from a typical "kaggle-dataset" exercise.

### Stage 1 — Compile & validate sales data

- Merged **60 raw sales files** into one structured dataset of ~730,000 daily transaction records (Aug–Sept 2025).
- Ran structural checks (row counts, column types, unique store IDs) to confirm consistency across files before any downstream work.

### Stage 2 — Clean and structure the locations file

The raw locations file was messy: store codes and city names were mixed into free-text fields with inconsistent formatting. I used **string parsing and regular expressions** to extract three clean variables — `country`, `store_code` (standardized as 4-digit integers), and `city` (punctuation, whitespace, and casing normalized).

### Stage 3 — Handle missing and invalid location values

- Replaced blank fields and junk values (e.g., `"unknown"`, `"shop"`) with proper `NA`s and normalized all remaining strings.
- Validated city names against a company-supplied whitelist of real Burger King Scandinavia locations to drop test entries and invalid records.
- Simplified compound city names to their primary component for reliable joins (e.g., `"Oslo Stovner"` → `"Oslo"`) to match weather-API city lookups.
- Manually reconciled missing store↔city relationships by cross-checking with the company.

### Stage 4 — Clean sales data and handle anomalies

- ~1% of rows were missing `order_type`; because order type is central to every downstream analysis and the missing share was small, these rows were dropped.
- Negative values in sales columns were confirmed with the company to be **staff meals, vouchers, and internal adjustments** — not real customer sales. To prevent these from biasing totals, averages, and log-transformed models, all negative net-sales values were replaced with `0` while preserving transaction counts.
- Discount amounts were flipped to positive values to make interpretation more intuitive (a larger positive discount = bigger promotion).

### Stage 5 — Select variables and enforce types

Removed redundant columns (duplicate ID encodings, import metadata, constant fields) and cast each surviving variable to the correct type — `Date` for dates, `factor` for categoricals, numeric for amounts — so downstream merges, clustering, and modelling would behave predictably.

### Stage 6 — Integrate external weather data (Python + Open-Meteo API)

Weather was the richest external variable but required building a small Python extraction notebook (`temperatures.ipynb`) because R wasn't the right tool for the API-calling part of the job:

1. Each unique city name was **geocoded** into latitude/longitude using `geopy`.
2. Daily weather records (temperature, precipitation, rain/snow indicators) were pulled from the **Open-Meteo open-source weather API** for each city × date combination.
3. Because sales are recorded daily at the store level, weather data was **aggregated to city–date granularity** before the merge. This prevented duplication when one city contained multiple stores.
4. Cities without reliable weather coverage were dropped (~6% of observations, mostly small-volume locations) — this reduced the dataset to ~690,000 records.

### Stage 7 — Add fuel prices as an economic proxy

Fuel prices were added as a country-level proxy for consumers' mobility cost and macroeconomic pressure:

- **Weekly diesel prices** pulled from `fuel-prices.eu` (EUR) and `checkpetrolprice.com` (USD).
- USD prices converted to EUR for cross-country comparability.
- Missing Norway values imputed with the country-level mean.
- Weekly prices **forward/back-filled to daily frequency** to match the sales grain.

### Stage 8 — Final stepwise merge

The final dataset was assembled through three controlled joins, with row-count validation at every stage to catch silent data loss:

```
sales  ⟶  locations     (join key: store_id)
  └──⟶  weather         (join keys: city + date)
        └──⟶  fuel_prices  (join keys: country + date)
```

The resulting `final_df` contains clean transaction-level sales enriched with geographic context, daily weather, and a country-level economic proxy — ready for both clustering and supervised modelling.

---

## 📊 Exploratory Data Analysis — What the Data Told Us First

### 1. Sales are heavily right-skewed

Net sales have a **mean of ~817** but a **median of only 187**, with a max above 83,000. A few large transactions drive a disproportionate share of revenue — a classic QSR pattern. This skewness is what motivated the later decision to model `log(net_sales)` instead of raw sales.

### 2. Spatial concentration but strong within-city variation

![Net Sales Map](visualizations/01_sales_map_scandinavia.png)

Sales cluster around Oslo, Stockholm, and Copenhagen — but there's **substantial variation even within the same city**. Two stores 10 km apart can sell very differently. This was the first signal that location alone doesn't explain performance, and that a deeper store-level segmentation would be needed.

### 3. A very strong weekly cycle — identical across countries

![Daily Sales Time Series](visualizations/02_daily_sales_by_country.png)

Plotting daily sales over the 2-month window revealed sharp, repeating 7-day cycles in all three countries. **Norway sells roughly 3–5× the daily volume of Denmark and Sweden**, but the shape of the weekly cycle is almost identical — customers behave the same way week-over-week regardless of country.

### 4. Weekends carry a disproportionate share of revenue

![Weekend vs Weekday Revenue Share](visualizations/03_weekend_vs_weekday_share.png)

Even though weekends are only 2 of 7 days, they contribute **51–53% of total revenue** across all three countries. Saturday is usually the single biggest day.

![Sales Contribution by Day of Week](visualizations/04_sales_by_day_of_week.png)

Friday, Saturday, and Sunday each contribute ~16–18% of weekly revenue, while Monday–Thursday each contribute only ~11–13%. This is consistent across countries and is the single biggest operational signal in the dataset.

### 5. Order-channel mix is stable between weekdays and weekends

![Weekend vs Weekday by Order Type and Country](visualizations/05_weekend_weekday_order_type.png)

Eat-In and Takeaway dominate in all markets. Critically, the **share of each channel barely changes between weekday and weekend** — so weekends amplify demand but don't change *how* customers use the stores. This is an important finding for staffing: weekend operations scale proportionally, not structurally.

### 6. Weather effects are about frequency, not preference

![Net Sales by Weather Condition](visualizations/06_weather_condition_sales.png)

Drizzle, cloudy, and rainy days account for almost all total sales (~98% combined) — but this is mostly because these are by far the most common Scandinavian weather conditions during the study window, not because customers flock to BK when it's cloudy.

![Sales by Family Group on Rainy Days](visualizations/07_family_group_rainy_days.png)

Breaking sales by product family on clear vs. rainy days confirms that **Meals, Burgers, and Chicken & Other dominate in every weather state**. Weather changes the *volume* of demand, not the *composition* of the basket — a finding that aligned with the later regression output where weather coefficients were statistically significant but small.

---

## 🧪 Technique 1 — Supervised Regression Modelling

**Objective:** Quantify how much each controllable and contextual variable contributes to net sales, so management can compare "business-driver" effects (discount, order type, product mix) against "context" effects (weather, fuel prices, country).

### Why regression + regression tree, together?

- **Multiple linear regression** gives average, ceteris-paribus effects with statistical tests — best for answering questions like *"are discounts actually moving the needle?"* or *"how much higher is Norway after controlling for everything else?"*
- **Regression tree** yields if-then decision rules for non-technical stakeholders — best for answering questions like *"what combination of discount level + order type + product group produces the highest-selling segment?"*

Using both gives complementary, cross-validating insights instead of relying on a single method.

### Specification

Predictors: `discount`, `fuel_price`, `weekend` indicator, `country`, `order_type`, `major_group` (product), and weather features.

**Initial attempt — regression on raw net sales.** R² = 0.1685. Diagnostic plots were poor — the raw sales distribution was too skewed, violating the model's normality and homoscedasticity assumptions.

**Fix — log-transform the outcome.** Refit as `log(net_sales) ~ …`. R² jumped to **0.3675** and the diagnostics stabilised.

![Regression Diagnostics on Log Model](visualizations/08_regression_diagnostics_log.png)

### Results — what the coefficients actually say

All coefficients below are on the `log(net_sales)` scale; a coefficient of *β* means roughly *100·β %* change in expected net sales, holding all else constant.

| Variable | Coefficient | Interpretation |
|---|---|---|
| **Weekend** | **+0.2484** *** | **Weekend sales are ~28% higher than weekday sales** (all else equal) |
| **Discount** | +0.0030 *** | Each additional unit of discount is associated with ~0.3% higher sales |
| **Country: Norway** (vs Denmark) | +0.5456 *** | **Norway stores sell ~73% more than Denmark stores**, controlling for everything else |
| Country: Sweden (vs Denmark) | +0.07 (ns, p=0.238) | No significant difference from Denmark |
| **Order: Eat-In** (vs baseline) | +2.563 *** | Main channels dominate |
| **Order: Takeaway** | +2.524 *** | Main channels dominate |
| **Order: Drive-Thru** | +2.298 *** | Main channels dominate |
| **Product: Food** | +0.93 *** | Food category strongly positive |
| Product: Dessert | −3.571 *** | Dessert systematically underperforms |
| Product: Premium Sales | −2.204 *** | Premium systematically underperforms |
| Fuel price | −0.3197 *** | Higher fuel prices → lower sales (mobility-cost channel) |
| Precipitation | −0.0026 *** | Statistically significant but practically tiny |

`***` = p < 0.001, `ns` = not significant.

### The regression tree — if-then decision rules

![Pruned Regression Tree](visualizations/09_regression_tree_log_sales.png)

An unconstrained tree was too deep to present. After pruning (minimum leaf size + max depth constraints), the tree simplified to just three drivers: **discount, major product group, and order type** — the same three variables the regression had already flagged as strongest. The first split is `discount < 15` vs `≥ 15`, confirming discount as the single most important structural driver. Downstream splits separate dessert/premium from other product groups, then split on order type to isolate the main-channel, high-sales segments.

### Predictive accuracy — a direct comparison

Both models were evaluated with RMSE on the same `log(net_sales)` scale:

| Model | RMSE |
|---|---|
| Log-linear regression | 1.3224 |
| Regression tree (pruned) | **1.2946** |

The tree edges out the linear model slightly — an expected outcome given that tree models naturally capture the interactions between `discount × order_type × product_group` that linear regression would only pick up via explicit interaction terms.

---

## 🧩 Technique 2 — Unsupervised Cluster Analysis

**Objective:** Discover whether Scandinavian BK stores fall into structural performance segments — so management can apply tier-specific benchmarks and playbooks rather than uniform targets.

### Feature engineering before clustering

The raw product taxonomy was heavily imbalanced — `Food` was 91.6% of sales, `Beverage` 8%, and `Miscellaneous` <0.5%; among product categories, `Meals` alone was 38% of sales while `Salads`, `Bundles`, `Plastic Cup`, and `Premium` had almost nothing. I consolidated these to make the clustering actually meaningful:

- **Product categories** → three macro-groups: `meals`, `burgers`, `snacks`.
- **Order types** → `Eat In` (all dining-in) and `Eat Out` (all other channels — takeaway, DT, delivery, kiosk, etc.).

This stopped a single dominant category from swallowing the signal and let the clustering actually reveal between-store differences.

### Dimensionality check — PCA

All numeric KPIs were scaled (z-scored) and passed through PCA. **PC1 alone captured 94.4% of variance** — meaning stores differ primarily along a single axis (overall sales scale), but there's still enough residual variation in category mix for a 2D-3D embedding to separate them cleanly.

### Method selection — HClust first, then K-Means

![HClust Dendrogram (Ward.D2)](visualizations/10_hclust_dendrogram.png)

I first ran **hierarchical clustering with Ward.D2 linkage** because the dendrogram provides a visual check on the natural number of clusters. The top of the tree shows a very clear two-group split — but the sub-clusters were uneven and the algorithm struggled to balance large groups at a 197-store scale.

I moved to **K-Means** for the production segmentation because:

- K-Means is more stable and reproducible at this N for scaled numeric data.
- It allowed objective selection of *k* via WCSS (elbow) + silhouette width + separation ratio.

### Choosing k

![Elbow Curve (WCSS)](visualizations/11_elbow_wcss.png)

The elbow is sharp at **k = 2** and the slope flattens noticeably afterwards.

![Silhouette vs k](visualizations/12_silhouette_vs_k.png)

Silhouette width also peaks at **k = 2 (0.614)** — well above the "meaningful cluster" threshold of 0.5, and it drops steadily as k increases. K-Means at k=2 slightly beat HClust at k=2 (silhouette 0.616 vs 0.599) with a cluster **separation ratio of 1.878**, so K-Means k=2 was the final model.

**Stability check:** K-Means and HClust cluster assignments agreed on **97%** of stores — strong evidence that the two-tier structure is real, not an artefact of method choice.

### What the two clusters look like

| KPI (per store, avg) | **Cluster 2 (high-tier)** | Cluster 1 (mid-tier) | Ratio |
|---|---|---|---|
| Net sales | **81,619** | 36,564 | **2.23×** |
| Sales — meals | 310,935 | 131,824 | 2.36× |
| Sales — burgers | 826,903 | 350,995 | 2.36× |
| Sales — snacks | 1,604,124 | 681,346 | 2.35× |
| Sales — eat-out orders | 3,458,068 | 1,399,126 | 2.47× |

The ratios are almost identical across every KPI — meaning the top-tier stores aren't specializing in any one category, they're simply operating at a higher overall scale.

### Cluster distribution by country

![Cluster Distribution by Country](visualizations/13_cluster_distribution_country.png)

- **Norway:** roughly even split (~60 in Cluster 1, ~48 in Cluster 2) — both tiers well-represented.
- **Denmark:** almost entirely Cluster 1 — very few high-tier stores.
- **Sweden:** small high-tier cluster (~9 stores) relative to mid-tier.

**Important nuance:** cities like Oslo and Trondheim contain stores in *both* clusters. So cluster membership is **not purely a city-level story** — two stores in the same city can be in different tiers, meaning the segmentation captures store-operational differences, not just location differences.

---

## 💡 Business Recommendations

Six concrete recommendations were delivered to management:

### 1. Use discounts as a targeted tool, not a blanket policy

Both the regression and the tree flag discount as the strongest predictor of net sales — but the clustering shows stores react differently. **High-tier stores already have high organic demand**; deep discounts there mostly erode margin. **Mid-tier stores** — especially those with weak eat-out or burger performance — are better candidates for carefully-scoped promotions. Build cluster-specific discount playbooks rather than network-wide rules.

### 2. Prioritise main-channel operations (Eat-In, Takeaway, Drive-Thru)

These three channels consistently drive the highest sales across all three countries, while niche channels (Kiosk, Curbside, Staff Food) contribute negligibly. **Invest capex in capacity, service speed, and staffing for the main channels** — particularly during weekend peaks. Urban stores should optimize layout for rush hours; suburban/highway stores should double down on drive-thru throughput. The stable weekday↔weekend channel mix means these investments pay off every day of the week.

### 3. Move to cluster-specific benchmarks and playbooks

Stop judging every store against the same sales target. Use the high-tier cluster as a **best-practice reference set** — surface their product mix and channel balance, and make these visible to managers of mid-tier stores. Mid-tier stores likely need targeted interventions (menu simplification, local marketing, operational audits), not harder revenue targets.

### 4. Treat weather and fuel prices as context, not primary drivers

Weather shifts **demand volume**, not the customer's basket. Fuel prices capture macro-level mobility cost. Neither variable is large enough to justify reactive tactical changes, but **both are useful as short-term forecasting inputs** — worth building into the weekend staffing and inventory models.

### 5. Design weekend operations as a distinct operating regime

Weekends contribute 51–53% of revenue with Saturday as the peak — these aren't just "busier weekdays," they're structurally the highest-value operating windows. **Dedicate weekend-specific resourcing**: inventory forecasts, staffing shifts, and weekend-only LTOs (family meal deals, combo promotions) designed to maximise throughput during the 3-day peak.

### 6. Institutionalise data-driven, region-specific analytics

This project is a working template for evidence-based QSR management. Combining internal sales with external weather + macro indicators — then refreshing regression and clustering regularly — would let Burger King move from gut-feel regional decisions to a continuously-tested, data-backed strategy.

---

## ⚠️ Limitations (worth being explicit about)

1. **Short time window (Aug–Sept 2025).** Captures short-run weekly cycles well but cannot speak to seasonality, holiday effects, menu changes, or structural shifts across quarters.
2. **No basket-level data.** Rows are transaction-level but not in item-basket format, which blocked `arules` association-rule mining and any direct cross-sell analysis.
3. **External variables are proxies, not store-level measurements.** City-level weather and country-level fuel prices smooth over local variation. Store-specific foot traffic, competitor density, and local events would sharpen the picture.
4. **Associations, not causality.** Without experimental design or richer operational controls, we cannot disentangle whether discounts *cause* sales or whether managers *deploy* discounts when they expect high demand. Both regression and tree are evaluated within-sample; holdout performance on future months may differ.
5. **Clustering required aggregation.** Rolling up small product categories into macro-groups improved interpretability and stability but may hide fine-grained niche-channel insights.

---

## 🔁 Reproduction

Run the scripts in this order (each assumes `final_df` is available as an RData object):

```
1. scripts/temperatures.ipynb          # Python — builds city_weather.csv from Open-Meteo
2. scripts/cleaning_and_preparing.R    # Builds final_df from the 60 raw files + weather + fuel
3. scripts/regression.R                # Reproduces all regression + tree results
4. scripts/clustering.R                # Reproduces PCA, HClust, K-Means, silhouette, stability
5. scripts/final_Viz.R                 # Regenerates the business-facing charts
```

Rendered HTML outputs of each R script are also in the `html/` folder — those are the easiest way to review the full code + output without running anything locally.

---

## 👤 Author

**Jazim Mehmood Qureshi** — LUMS, BSc (Honours) Management Science · May 2026
[LinkedIn](https://www.linkedin.com/in/jazimmehmoodqureshi/) • jazimmehmoodd@gmail.com
*data-pipeline ownership, weather-API integration (Python), and collaborative modelling/reporting.*
