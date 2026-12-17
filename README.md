# Replication package: Falling Domes

Zhu, Ge. 2027. "Falling Domes." *Journal of Development Economics* 186: 103987. https://doi.org/10.1016/j.jdeveco.2026.103987

This package reproduces the tables and figures of the main text and the online appendix in Stata.

## Large data files

GitHub does not accept files larger than 100 MB, so the six largest data files are stored as zip archives in `data/`: `cell_panel`, `entry`, `exit_panel`, `exit_survival`, `frozen_cohort` and `rename_panel`. `master.do` unzips them on its first run. You can also unzip them by hand into `data/`.

## Materials not included

Satellite imagery for the mosque census and transcripts of interviews with Muslim community members are subject to disclosure restrictions and are not included. They are available from the author upon reasonable request. Applicants may be asked to provide their institutional affiliation and intended use of the data.

## How to run

1. Open Stata 18 or later. Set the working directory to this folder.
2. On the first run, set `global INSTALL 1` in `master.do`. This installs the user-written commands listed in `code/00_install.do`.
3. Run `do master.do`.

The switches at the top of `master.do` control what runs:
- `RUN_MAIN` runs the main text.
- `RUN_APPENDIX` runs the online appendix.
- `RUN_RI` runs the randomization inference of Table C5, which takes about 45 minutes.

Output goes to these folders:
- `output/main/tables` and `output/main/figures` hold the main-text results.
- `output/appendix/tables` and `output/appendix/figures` hold the appendix results.
- `output/logs` holds the logs.

The `output` folder already contains the results of a full run of `master.do`. Running the package again overwrites them.

Each table is written twice. The `.csv` file lists every cell by panel, row and column. The `.tex` file contains the body rows of the table. Coefficients carry stars at the 10, 5 and 1 percent levels, with standard errors in parentheses.

Each part also writes intermediate estimates to `output/temp`, and some exhibits reuse them:
- `M03` needs `M02`.
- `M11` needs `M10`.
- `A08` uses the estimates of `M04`.
- `A17` uses the estimates of `M10`.

If an appendix file runs without the main text, it re-creates the estimates it needs.

## Identifiers

All identifiers are randomly assigned codes. They cannot be linked to names, addresses or locations:
- `Mosque_ID` identifies mosques.
- `Grid_ID` identifies 200 m cells.
- `City` identifies cities.
- `firm_id` identifies firms.
- `pair_id` identifies stores.
- In the firm and store files, `mid`, `gid` and `cid` number the mosque, cell and city.

The codes are consistent across files that share an identifier. `Province` is the province name.

## Data (`data/`)

Every variable carries a label that describes it (`describe` in Stata lists them).

| File | Unit | Contents |
|---|---|---|
| `cell_panel.dta` | 200 m cell × year, 2015–2022 | Cells within 2 km of a mosque, each assigned to its nearest mosque. Halal, non-halal and all restaurants (`Count_Halal`, `Count_NonHalal`, `Total_Dining`); halal share, with zero in cells without restaurants (`Whole_Isolation_Index`) and among cells with restaurants (`Isolation_Index`); night lights, population density and subway stations within 500 m; the mosque's status (`Mosque_Status`: Falling = renovated, Dome = kept its markers, Eave = Chinese-style) and renovation year; distance to the mosque, ring and band; province, city, and indicators for Muslim-nationality autonomous prefectures and counties |
| `mosque_design.dta` | mosque | Control-group filters: no renovated mosque within 2, 4 or 6 km (`clean2`, `clean4`, `clean6`) and counts of renovated mosques within them; the 4 km network of mosques (`cluster`), its earliest renovation year and its size |
| `mosque_panel.dta` | mosque × year × radius | Neighborhood totals within 1, 1.5 and 2 km (`R`) and the mosque's design variables |
| `mosque_spatial.dta` | mosque × year | Halal and all restaurants within 2 km (`H`, `T`) and concentration measures |
| `mosque_attributes.dta` | mosque | Other mosques within 2 km by status (renovated, domed, Chinese-style), the share renovated, and indicators used to group neighborhoods |
| `frozen_cohort.dta` | cell × year | Restaurant sites held at their 2018 halal classification: still open, and still open and visibly halal |
| `bjs_keep_nonzero.dta` | cell × year | Cell-years kept in the imputation sample of cells with restaurants (province × year fixed effects) |
| `placebo_cell.dta`, `placebo_mosque.dta` | cell × year, mosque × year | Pharmacies and hardware stores |
| `census.dta` | candidate location | Source list, classification, renovation year, province, number of historical images, whether in the census, and the reason for exclusion |
| `entry.dta` | catering firm in its founding year, 2015–2023 | Legal form, chain or management name, log registered capital, halal indicator, treatment indicators, cell covariates |
| `exit_panel.dta` | firm × year, 2015–2023 | Exit indicator, halal indicator, treatment indicators, cell covariates |
| `exit_survival.dta` | firm spell | Spells split at the renovation date and its anniversaries. Analysis time is firm age in days (`_t0`, `_t`, `_d`); `yrs_renov` gives whole years since renovation at the start of the spell |
| `rename_panel.dta` | firm × year, 2015–2023 | Registered-name change indicator |
| `rename_shift.dta` | firm that renamed | Change in the semantic score of the registered name (`d_shift`) |
| `poi_rename_panel.dta` | store × year (2020, 2023) | Storefront renamed indicator and semantic score of the storefront name |
| `reregistration.dta` | firm that exited, 2015–2022 | Re-registration of the legal representative within three years (`relocated`, `relocated_strict`), halal indicator, renovation status |
| `city_panel.dta` | city × year | Security, religious-affairs and all procurement contracts (number and value); change of party secretary |
| `turnover_panel.dta` | city × year | Change of party secretary, 2015–2022 |
| `city_measures.dta`, `city_measures_v2.dta`, `city_measures_text.dta` | city | Change in the security share of procurement, party-secretary turnover around the first renovation, and change in Sinicization posts and work-report attention |
| `wechat_panel.dta`, `report_panel.dta` | city × year | Counts of posts on official WeChat accounts and of terms in government work reports, by category |
| `welfare_mosque_pop.dta` | renovated mosque | Residents in 2017 and residents of Muslim nationalities, from provincial shares |
| `muslim_share_province.dta` | province | 2020 census population of Muslim nationalities |
| `ri_assign.dta` | draw × mosque | The 500 random assignments of each randomization scheme of Table C5 (`scheme` B: panel a; C: panel b) |

## Code and exhibits

All do-files are called by `master.do`. `code/00_setup.do` defines the folders, the estimation samples and the table writer.

### Main text (`code/main/`)

| Do-file | Exhibit | Data |
|---|---|---|
| `M01_table1_figure3.do` | Table 1; Figure 3 | cell_panel, mosque_design, mosque_attributes, mosque_spatial, entry, poi_rename_panel, census |
| `M02_table2_figure5.do` | Table 2 | cell_panel, mosque_design |
| `M03_figure5.do` | Figure 5 | event-study coefficients from M02 |
| `M04_figure6.do` | Figure 6 | cell_panel, mosque_design |
| `M05_table3.do` | Table 3 | cell_panel, mosque_design |
| `M06_table4.do` | Table 4 | cell_panel, mosque_design, mosque_panel, frozen_cohort |
| `M07_table5.do` | Table 5 | entry |
| `M08_table6.do` | Table 6 | exit_panel, exit_survival |
| `M09_table7.do` | Table 7 | rename_panel, rename_shift, poi_rename_panel |
| `M10_table8_figure7_table9.do` | Table 8; Figure 7; Table 9 | cell_panel, mosque_design, mosque_attributes, mosque_spatial, entry, poi_rename_panel |
| `M11_table10.do` | Table 10 | results of M10; cell_panel, mosque_design |

### Online appendix (`code/appendix/`)

| Do-file | Exhibit | Data |
|---|---|---|
| `A01_census_tablesB1_B2_figuresB1_B2.do` | Tables B1 and B2 (panel a); counts in Figures B1 and B2 | census, cell_panel, mosque_design |
| `A02_tableC1.do` | Table C1; variance shares in Section 3.6 | mosque_panel, mosque_design |
| `A03_tableC2.do` | Table C2 | cell_panel, mosque_design |
| `A04_tableC3_figureC1.do` | Table C3; Figure C1 | cell_panel, mosque_design, mosque_panel, bjs_keep_nonzero |
| `A05_tableC4.do` | Table C4 | cell_panel, mosque_design, mosque_panel |
| `A06_tableC5.do` | Table C5 | cell_panel, mosque_design, ri_assign |
| `A07_tableC7.do` | Table C7 | cell_panel, mosque_design |
| `A08_tableC8_figureC2.do` | Table C8; Figure C2 (panel B) | cell_panel, mosque_design |
| `A09_tableC9.do` | Table C9 | cell_panel, mosque_design, mosque_panel, placebo_cell, placebo_mosque |
| `A10_tableC10.do` | Table C10 | reregistration |
| `A11_tableD1.do` | Table D1 | cell_panel, mosque_design |
| `A12_tableD2.do` | Table D2 (panel b) | cell_panel, mosque_design, mosque_panel |
| `A13_tableD3.do` | Table D3 | city_panel, turnover_panel, city_measures, city_measures_v2, cell_panel, mosque_design |
| `A14_tablesD4_D5.do` | Tables D4 and D5 | wechat_panel, report_panel, city_measures_text, cell_panel, mosque_design |
| `A15_tableD6.do` | Table D6 | cell_panel, mosque_design, mosque_attributes, mosque_spatial |
| `A16_figureD1.do` | Figure D1 | exit_survival |
| `A17_appendixE.do` | Numbers in Appendix E.2 | welfare_mosque_pop; results of M10 |

The package does not generate the following exhibits: Figures 1, 2 and 4; the diagrams of Figures B1, B2 and C2 (panel A); Table B2 (panel b); Tables B3–B5; Table C6; and Table D2 (panel a).

## Software

Stata 18 (MP). User-written commands: `csdid` 1.81, `drdid` 1.7, `did_imputation` (22 November 2023), `reghdfe` 6.12.3, `ftools` 2.49.1, `ppmlhdfe` 2.3.3, `honestdid` 1.3.4, and `moremata`.

A full run takes about 13 hours on a two-core machine with 8 GB of memory: about 7 hours for the main text and 6 hours for the appendix. Most of the time goes to the cell-level Callaway–Sant'Anna estimates.

## License

The code (`master.do` and `code/`) is released under the MIT License, in `LICENSE-CODE`. The data in `data/` and the results in `output/` are released under the Creative Commons Attribution 4.0 International License, in `LICENSE-DATA`. Please cite the article when you use them. The licenses cover the files compiled for this package. They do not cover the raw sources these files were built from.
