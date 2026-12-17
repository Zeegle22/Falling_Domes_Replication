* =============================================================================
* M01_table1_figure3.do
* Table 1   The data before renovation
* Figure 3  The rollout of renovation (renovations by year and by province)
* Data: cell_panel, mosque_design, mosque_attributes, mosque_spatial, entry,
*       poi_rename_panel, census
* =============================================================================

* ------------------------------ Table 1 ------------------------------
* one row: full-sample mean and SD, control and renovated means, difference
* (p-value) and the difference with city fixed effects (p-value)
capture program drop t1_row
program define t1_row
    args panel label var clus fmt
    quietly summarize `var'
    local am = r(mean)
    local as = r(sd)
    quietly summarize `var' if fall==0
    local cm = r(mean)
    quietly summarize `var' if fall==1
    local tm = r(mean)
    if "`clus'"=="robust" quietly regress `var' fall, vce(robust)
    else quietly regress `var' fall, vce(cluster `clus')
    local d  = _b[fall]
    local pd = 2*ttail(e(df_r), abs(_b[fall]/_se[fall]))
    if "`clus'"=="robust" quietly reghdfe `var' fall, absorb(cityid) vce(robust)
    else quietly reghdfe `var' fall, absorb(cityid) vce(cluster `clus')
    local dc = _b[fall]
    local pc = 2*ttail(e(df_r), abs(_b[fall]/_se[fall]))
    rt_v "`panel'" "`label'" 1 `am' "`fmt'"
    rt_v "`panel'" "`label'" 2 `as' "`fmt'"
    rt_v "`panel'" "`label'" 3 `cm' "`fmt'"
    rt_v "`panel'" "`label'" 4 `tm' "`fmt'"
    rt_v "`panel'" "`label'" 5 `d'  "`fmt'"
    rt_v "`panel'" "`label'" 6 `pd' "%5.3f"
    rt_v "`panel'" "`label'" 7 `dc' "`fmt'"
    rt_v "`panel'" "`label'" 8 `pc' "%5.3f"
end

rt_open table1

* (a) cells, 2015-2017
local PA "(a) Cells, 2015-2017"
nbhd_sample cell
preserve
bysort Mosque_ID: keep if _n==1
keep Mosque_ID City
tempfile MC
save `MC'
restore
keep if inrange(Year, 2015, 2017)
egen long mid = group(Mosque_ID)
egen long cityid = group(City)
replace Whole_Isolation_Index = 100*Whole_Isolation_Index
replace Isolation_Index = 100*Isolation_Index
t1_row "`PA'" "Halal restaurants" Count_Halal mid %9.3f
t1_row "`PA'" "Non-halal restaurants" Count_NonHalal mid %9.3f
t1_row "`PA'" "Halal share, all cells (%)" Whole_Isolation_Index mid %9.2f
t1_row "`PA'" "Halal share, cells with restaurants (%)" Isolation_Index mid %9.2f
t1_row "`PA'" "Night-light intensity" night_light mid %9.2f
t1_row "`PA'" "Population per 100 m pixel" pop_density mid %9.2f
t1_row "`PA'" "Subway stations within 500 m" subway_500m mid %9.3f
rt_v "`PA'" "Observations (cell-years)" 1 `=_N' "%12.0fc"
quietly count if !missing(Isolation_Index)
rt_v "`PA'" "Cell-years with at least one restaurant" 1 `=r(N)' "%12.0fc"

* (b) mosques
local PB "(b) Mosques"
bysort Mosque_ID: gen ncell = _N/3
bysort Mosque_ID: keep if _n==1
keep Mosque_ID fall cityid ncell
merge 1:1 Mosque_ID using "$DATA/mosque_attributes.dta", keep(master match) nogen keepusing(n_mosq_2km_t1)
rename n_mosq_2km_t1 n_mosq_2km
tempfile M
save `M'
use Mosque_ID Year H using "$DATA/mosque_spatial.dta", clear
keep if inrange(Year, 2015, 2017)
collapse (mean) Hbase = H, by(Mosque_ID)
merge 1:1 Mosque_ID using `M', keep(using match) nogen
gen dense = 100*(n_mosq_2km>=3) if !missing(n_mosq_2km)
t1_row "`PB'" "Cells in the neighborhood" ncell robust %9.1f
t1_row "`PB'" "Other mosques within 2 km" n_mosq_2km robust %9.2f
t1_row "`PB'" "Three or more other mosques in 2 km (%)" dense robust %9.1f
t1_row "`PB'" "Halal restaurants in 2 km, 2015-2017" Hbase robust %9.1f
rt_v "`PB'" "Observations (mosques)" 1 `=_N' "%12.0fc"

* (c) catering firms founded 2015-2017
local PC "(c) Catering firms founded 2015-2017"
use Year fall is_company is_individual is_mgmt_co ln_cap_reg halal mid cid using "$DATA/entry.dta", clear
keep if Year<=2017
rename cid cityid
replace cityid = -1 if missing(cityid)
foreach v in is_company is_individual is_mgmt_co halal {
    replace `v' = 100*`v'
}
t1_row "`PC'" "Company (%)" is_company mid %9.2f
t1_row "`PC'" "Individual business (%)" is_individual mid %9.2f
t1_row "`PC'" "Management or chain name (%)" is_mgmt_co mid %9.2f
t1_row "`PC'" "ln(1 + registered capital)" ln_cap_reg mid %9.3f
t1_row "`PC'" "Halal (%)" halal mid %9.2f
rt_v "`PC'" "Observations (firms)" 1 `=_N' "%12.0fc"

* (d) stores in the Amap panel, 2020
local PD "(d) Stores in the Amap panel, 2020"
use period fall halal shift_t mid Mosque_ID using "$DATA/poi_rename_panel.dta", clear
keep if period==1
merge m:1 Mosque_ID using `MC', keep(master match) nogen
egen long cityid = group(City)
replace cityid = -1 if missing(cityid)
replace halal = 100*halal
t1_row "`PD'" "Halal (%)" halal mid %9.2f
t1_row "`PD'" "Semantic score of storefront name" shift_t mid %9.3f
rt_v "`PD'" "Observations (stores)" 1 `=_N' "%12.0fc"

rt_close "$OUT_M"

* ------------------------------ Figure 3 ------------------------------
use "$DATA/census.dta", clear
keep if in_census==1
* (a) renovations by year and region
preserve
keep if status=="Falling"
gen yl = cond(renov_year>2022, 2023, renov_year)
gen reg = cond(inlist(province,"Gansu","Ningxia","Qinghai"), 1, cond(province=="Xinjiang", 3, 2))
drop if missing(yl)
contract yl reg
reshape wide _freq, i(yl) j(reg)
foreach v in _freq1 _freq2 _freq3 {
    replace `v' = 0 if missing(`v')
}
gen s1 = _freq1
gen s2 = s1 + _freq2
gen s3 = s2 + _freq3
label define yl 2018 "2018" 2019 "2019" 2020 "2020" 2021 "2021" 2022 "2022" 2023 "2023-24"
label values yl yl
twoway (bar s3 yl, color("110 110 110") barwidth(0.75)) ///
       (bar s2 yl, color("232 160 122") barwidth(0.75)) ///
       (bar s1 yl, color("164 36 35") barwidth(0.75)) ///
       (scatter s3 yl, msymbol(none) mlabel(s3) mlabposition(12) mlabcolor(black)), ///
       xlabel(2018(1)2023, valuelabel) ytitle("Mosques renovated") xtitle("") ///
       legend(order(3 "Gansu, Ningxia, Qinghai" 2 "Other provinces" 1 "Xinjiang") ring(0) position(1) cols(1) region(lstyle(none))) ///
       title("A. Renovations by year", position(11) size(medium)) graphregion(color(white)) name(fA, replace)
restore
* (b) share of domed mosques renovated, provinces with at least 20 domed mosques
gen byte F = status=="Falling"
gen byte D = status=="Dome"
collapse (sum) F D, by(province)
gen carried = F + D
keep if carried>=20
gen share = 100*F/carried
gsort share
gen rank = _n
forvalues i = 1/`=_N' {
    label define rk `i' "`=province[`i']'", add
}
label values rank rk
gen grp = cond(share>=90, 1, cond(province=="Xinjiang", 3, 2))
gen lab = string(share, "%3.0f") + "%"
twoway (bar share rank if grp==1, horizontal color("164 36 35") barwidth(0.8)) ///
       (bar share rank if grp==2, horizontal color("232 160 122") barwidth(0.8)) ///
       (bar share rank if grp==3, horizontal color("110 110 110") barwidth(0.8)) ///
       (scatter rank share, msymbol(none) mlabel(lab) mlabposition(3) mlabcolor(black) mlabsize(vsmall)), ///
       ylabel(1(1)`=_N', valuelabel angle(0) labsize(small)) ytitle("") xscale(range(0 112)) xlabel(0(20)100) ///
       xtitle("Share of domed mosques renovated by 2024 (%)") legend(off) ///
       title("B. Renovation by province", position(11) size(medium)) graphregion(color(white)) name(fB, replace)
graph combine fA fB, cols(2) graphregion(color(white)) xsize(12) ysize(4.8)
graph export "$OUT_M/figures/figure3_rollout.pdf", replace
