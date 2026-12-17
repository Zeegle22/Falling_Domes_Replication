* =============================================================================
* A01_census_tablesB1_B2_figuresB1_B2.do
* Table B1   Construction of the mosque census
* Table B2   Treatment measurement and estimation sample, panel (a)
* Figure B1  From candidate locations to the mosque census (counts)
* Figure B2  Timing of the renovations (counts by year)
* Data: census.dta, cell_panel.dta, mosque_design.dta
* =============================================================================

use "$DATA/census.dta", clear
gen byte osm = source=="OpenStreetMap"

* ---------------- Table B1 ----------------
rt_open tableB1
local PA "(a) From candidate locations to the census"
local PB "(b) Renovated mosques by year of renovation"
capture program drop b1row
program define b1row
    args panel label cond
    quietly count if osm==1 & `cond'
    rt_v "`panel'" "`label'" 1 `=r(N)' "%12.0fc"
    quietly count if osm==0 & `cond'
    rt_v "`panel'" "`label'" 2 `=r(N)' "%12.0fc"
    quietly count if `cond'
    rt_v "`panel'" "`label'" 3 `=r(N)' "%12.0fc"
end
b1row "`PA'" "Candidate locations" "1"
b1row "`PA'" "  Excluded at classification" `"drop_reason=="excluded at classification""'
b1row "`PA'" "  Listing names a different kind of site" `"drop_reason=="listing names another kind of site""'
b1row "`PA'" "  No mosque at the location" `"drop_reason=="no mosque at the location""'
b1row "`PA'" "  No mosque at either of two duplicate locations" `"drop_reason=="no mosque at either duplicate""'
b1row "`PA'" "  Building demolished" `"drop_reason=="building demolished""'
b1row "`PA'" "  Status undeterminable" `"drop_reason=="status undeterminable""'
b1row "`PA'" "  Duplicate of another candidate" `"drop_reason=="duplicate of another candidate""'
b1row "`PA'" "Mosques in the census" "in_census==1"
b1row "`PA'" "  Renovated" `"in_census==1 & status=="Falling""'
b1row "`PA'" "  Domed" `"in_census==1 & status=="Dome""'
b1row "`PA'" "  Chinese-style" `"in_census==1 & status=="Eave""'
forvalues y = 2018/2022 {
    b1row "`PB'" "`y'" `"in_census==1 & status=="Falling" & renov_year==`y'"'
}
b1row "`PB'" "2023-2024" `"in_census==1 & status=="Falling" & inlist(renov_year,2023,2024)"'
b1row "`PB'" "Year not determined" `"in_census==1 & status=="Falling" & missing(renov_year)"'
rt_close "$OUT_A"

* ---------------- Figure B1 and B2: the numbers in the diagrams ----------------
preserve
gen str60 item = ""
gen n = 1
collapse (sum) n, by(source)
export delimited using "$OUT_A/figures/figureB1_candidates_by_source.csv", replace
restore
preserve
keep if in_census==1
quietly summarize n_images, detail
local med_img = r(p50)
keep if status=="Falling"
gen yr = cond(renov_year>2022 & !missing(renov_year), 2023, renov_year)
contract yr
export delimited using "$OUT_A/figures/figureB2_renovations_by_year.csv", replace
label define yr 2023 "2023-24"
label values yr yr
graph bar _freq, over(yr) ytitle("Mosques renovated") blabel(bar) graphregion(color(white)) ///
    title("Renovations by year (median images per mosque: `med_img')", size(medium))
graph export "$OUT_A/figures/figureB2_renovations_by_year.pdf", replace
restore

* ---------------- Table B2, panel (a) ----------------
rt_open tableB2
local P "(a) Mosque census and estimation sample"
quietly count
rt_v "`P'" "Candidate mosque locations" 1 `=r(N)' "%12.0fc"
foreach r in "excluded at classification" "listing names another kind of site" "duplicate of another candidate" ///
             "building demolished" "status undeterminable" {
    quietly count if drop_reason=="`r'"
    rt_v "`P'" "  Dropped: `r'" 1 `=r(N)' "%12.0fc"
}
quietly count if inlist(drop_reason, "no mosque at the location", "no mosque at either duplicate")
rt_v "`P'" "  Dropped: no mosque at the location" 1 `=r(N)' "%12.0fc"
quietly count if in_census==1
rt_v "`P'" "Verified mosques (census)" 1 `=r(N)' "%12.0fc"
quietly count if in_census==1 & status=="Falling"
rt_v "`P'" "  Renovated" 1 `=r(N)' "%12.0fc"
quietly count if in_census==1 & status=="Dome"
rt_v "`P'" "  Retained Arabic-style markers" 1 `=r(N)' "%12.0fc"
quietly count if in_census==1 & status=="Eave"
rt_v "`P'" "  Chinese-style" 1 `=r(N)' "%12.0fc"
quietly count if in_census==1 & status=="Falling" & inrange(renov_year, 2018, 2022)
rt_v "`P'" "  Renovated in 2018-2022" 1 `=r(N)' "%12.0fc"
nbhd_sample cell
egen byte _mt = tag(Mosque_ID)
quietly count if _mt & fall
rt_v "`P'" "Estimation sample: renovated mosques" 1 `=r(N)' "%12.0fc"
quietly count if _mt & !fall
rt_v "`P'" "Estimation sample: control mosques" 1 `=r(N)' "%12.0fc"
egen byte _gt = tag(Grid_ID)
quietly count if _gt
rt_v "`P'" "Estimation sample: 200 m cells" 1 `=r(N)' "%12.0fc"
rt_close "$OUT_A"
