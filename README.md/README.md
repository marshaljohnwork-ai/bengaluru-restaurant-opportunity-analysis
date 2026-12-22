# Where Should a New Restaurant Open in Bengaluru? A Locality × Cuisine Analysis

**Tools:** Python (Pandas, Matplotlib, Seaborn) · MySQL (CTEs, window functions, views) · Power BI

## Business question

Which combinations of Bengaluru locality and cuisine look most promising for a new restaurant: well rated, in demand, and not overcrowded?

## Data

Zomato Bangalore restaurants dataset from [Kaggle](https://www.kaggle.com/datasets/abhijitdahatonde/zomato-restaurants-dataset): 7,105 raw records with name, restaurant type, rating, number of ratings, cost for two, online ordering, table booking, cuisines, area and address. It is a snapshot; the collection date is not stated.

## Data cleaning (7,105 → 7,037 rows)

| Issue | Action | Count |
|---|---|---|
| Two junk index columns made every row look unique | Dropped; the real duplicate check then found none | 2 columns, 0 duplicates |
| Garbled restaurant names (text re-encoded several times, e.g. `CafÃ©`) | Repaired | 61 |
| Names starting with stray symbols (`#`, `'@`) | Removed | 8 |
| Restaurants with no rating | Dropped | 68 |
| Missing cost for two | Left blank, excluded from cost statistics only | 53 |
| Combined area label ("Byresandra,Tavarekere,Madiwala") hid BTM, Koramangala and HSR | Built a finer `locality` field from the address; merged Koramangala blocks (82 localities) | 798 restaurants |
| Ratings based on fewer than 10 votes | Flagged as unreliable | 1,166 |
| Suspected placeholder ratings: exactly 2.8 with exactly 40 votes | Flagged; kept for competition counts, excluded from quality statistics | 649 (9.2%) |

After cleaning, 5,222 of 7,037 restaurants (74.2%) have a reliable rating.

**Why I flagged placeholders.** 706 restaurants have exactly 40 votes, and 91.9% of them are rated exactly 2.8, which is not how real review counts behave. This is an assumption I cannot verify; a few genuine restaurants may match the pattern by chance.

## Key findings

1. **Locality alone does not predict quality.** 33 of the 42 localities with 30 or more reliable restaurants have a median rating between 3.6 and 3.8. Only central localities stand out (Lavelle Road 4.30; MG Road, Richmond Road and Church Street 4.00), and the largest localities all sit at 3.6–3.8. Only 17.8% of restaurants are rated 4.0 or higher.
2. **Online ordering made no difference once placeholders were removed.** The apparent advantage was an artefact: offline-only restaurants had more placeholder rows (11.6% vs 7.1%), which pulled their average down.

   | Mean rating | Offline | Online |
   |---|---|---|
   | All restaurants | 3.47 | 3.55 |
   | Reliable ratings only | 3.66 | 3.65 |

3. **Table booking is associated with higher ratings** (4.08 vs 3.59 among reliable ratings; 719 vs 4,503 restaurants). The gap shrinks but persists within price tiers and types (Premium +0.37, Mid-range +0.33, Casual Dining +0.46, Cafe +0.29). This is an association: booking is offered mainly by sit-down, pricier restaurants, so it should not be read as a cause.

## Opportunity analysis

**Method (MySQL)**

1. Unit of analysis: locality × primary cuisine, using only pairs with at least 10 reliable restaurants (109 pairs). The ranking was re-run at minimum sizes of 8, 10 and 15 (147, 109 and 68 pairs).
2. Three measures per pair: median rating (reliable ratings only), median number of votes as a rough demand proxy, and number of restaurants as competition (all restaurants, including unreliable ones).
3. MySQL has no `MEDIAN`, so medians are built with `ROW_NUMBER()` and `COUNT() OVER`; scores use `PERCENT_RANK()`; the pair-level statistics are stored in a view.
4. **A correction I made.** My first score ranked raw median rating, which favoured cafes and Continental restaurants because those cuisines rate high everywhere (citywide medians 3.9 and 4.0). Five of the six leaders at the 15-restaurant threshold were no better than their own cuisine's median (gap −0.1 to 0.0). I rebuilt the score to reward a pair's gap over its **cuisine's citywide median** instead of its raw rating.
5. I then also compared each shortlisted pair with its **locality's** overall median, because central localities rate high across all cuisines.

**Shortlist rules:** at least 15 reliable restaurants, at least +0.2 over the cuisine median, and a place in the top 15 of the adjusted ranking at both the 10 and 15 thresholds.

| Locality | Cuisine | Restaurants (all / reliable) | Median rating | vs cuisine | vs locality | Median votes |
|---|---|---|---|---|---|---|
| Jayanagar | Cafe | 25 / 23 | 4.10 | +0.20 | +0.30 | 228 |
| Jeevan Bhima Nagar | North Indian | 16 / 15 | 3.80 | +0.20 | +0.20 | 146 |
| Basavanagudi | North Indian | 21 / 17 | 3.80 | +0.20 | 0.00 | 166 |
| Whitefield | Continental | 19 / 17 | 4.10 | +0.10 | +0.40 | 328 |
| Malleshwaram | South Indian | 26 / 21 | 3.90 | +0.30 | +0.05 | 71 |
| Frazer Town | Bakery | 14 / 10 | 4.05 | +0.35 | +0.35 | 108 |

**Reading the table**

- **Supported leads:** Jayanagar Cafe and Jeevan Bhima Nagar North Indian beat both their cuisine and their locality, with samples of at least 15 reliable restaurants.
- **Watch list:**
  - Basavanagudi North Indian matches its locality's median, so its edge is probably a location effect.
  - Whitefield Continental has high demand and beats its locality, but is barely above its cuisine.
  - Malleshwaram South Indian beats its cuisine but only matches its locality, with low demand.
  - Frazer Town Bakery is strong against both baselines but rests on only 10 reliable restaurants.
- **Overall:** the data supports two modest leads, not a single clear winner.

## Limitations

- Ratings move in steps of 0.1 and most groups hold 10–25 restaurants, so gaps of 0.1–0.2 are weak evidence.
- Median votes is a crude demand proxy; it also reflects how long a restaurant has been listed and how central it is, and it is not adjusted for cuisine.
- The placeholder rule is an assumption (see above).
- The data is a snapshot with no revenue, footfall or rent figures, and ratings do not measure profitability.
- All comparisons are associations, not causal effects.

## Repository structure

```
data/                  raw and cleaned CSVs (not committed; see below)
notebooks/notebooks/
  01_cleaning.ipynb    cleaning, placeholder and reliability flags
  02_eda.ipynb         distributions, locality profile, online ordering and table booking
  03_load_mysql.ipynb  loads the cleaned data into MySQL
sql/
  01_checks.sql                 sanity checks on the loaded table
  02_locality_profile.sql       median rating, competition and data reliability by locality
  03_opportunity_ranking.sql    first opportunity ranking (raw rating)
  04_create_view.sql            view with locality x cuisine statistics
  05_sensitivity_ranking.sql    ranking at minimum group sizes of 8, 10 and 15
  06_cuisine_baseline.sql       each pair's rating vs its cuisine's citywide median
  07_lead_check_vs_cuisine.sql  cuisine-baseline check on the leading pairs
  08_final_shortlist.sql        shortlist with cuisine and locality baselines
  09_adjusted_ranking.sql       cuisine-adjusted opportunity ranking
dashboard/             Power BI file and screenshots
```

## How to reproduce

1. Download the dataset from Kaggle into `data/` (the CSV files are not committed to this repository).
2. Run `01_cleaning.ipynb`, which writes `data/zomato_clean.csv`, then `02_eda.ipynb`.
3. Install MySQL 8, set your own password in `03_load_mysql.ipynb` (do not commit it), and run it to create the `zomato` database and `restaurants` table.
4. In MySQL Workbench, run `04_create_view.sql` first because the later scripts depend on the view it creates. Then run the other SQL files in any order.

## Author

Marshal John  
marshaljohn.work@gmail.com


Dataset credit: the Kaggle dataset's original author.
