* =============================================================================
* M06_table4.do
* Table 4  The rest of the restaurant market and the margins of the halal decline
* Data: cell_panel, mosque_design, mosque_panel, frozen_cohort
* =============================================================================

capture postclose EST
postfile EST str24 tag double b se nunits mean using "$TEMP/table4_estimates.dta", replace

* Callaway-Sant'Anna (cluster by mosque at the cell level)
capture program drop t4_cs
program define t4_cs
    args tag y unit xs
    local cl "cluster(mid)"
    if "`unit'"=="mid" local cl ""
    csdid `y' `xs', ivar(`unit') time(Year) gvar(gvar) method(dripw) long2 `cl'
    cs_att
    local b = r(b)
    local se = r(se)
    quietly summarize `y'
    local mn = r(mean)
    tempvar t
    quietly egen byte `t' = tag(`unit')
    quietly count if `t'
    post EST ("`tag'") (`b') (`se') (r(N)) (`mn')
end
* imputation estimator, unit and year fixed effects
capture program drop t4_bjs
program define t4_bjs
    args tag y unit
    did_imputation `y' `unit' Year Ei, fe(`unit' Year) cluster(mid) autosample
    local b = _b[tau]
    local se = _se[tau]
    quietly summarize `y'
    post EST ("`tag'") (`b') (`se') (.) (r(mean))
end
* Poisson with a treatment effect for each cohort x year, averaged with weights
* equal to the number of treated observations (log points)
capture program drop t4_ppml
program define t4_ppml
    args tag y unit
    capture drop gt
    quietly egen gt = group(gvar Year) if gvar>0 & Year>=gvar
    quietly replace gt = 0 if missing(gt)
    ppmlhdfe `y' i.gt, absorb(`unit' Year) vce(cluster mid)
    quietly levelsof gt if e(sample) & gt>0, local(L)
    quietly count if e(sample) & gt>0
    local NT = r(N)
    local ex ""
    foreach k of local L {
        quietly count if e(sample) & gt==`k'
        local w = r(N)/`NT'
        local ex "`ex' + `w'*_b[`k'.gt]"
    }
    quietly lincom 0 `ex'
    local b = r(estimate)
    local se = r(se)
    quietly summarize `y'
    post EST ("`tag'") (`b') (`se') (.) (r(mean))
end

* ---------------- mosque level (2 km neighborhood totals) ----------------
use "$DATA/mosque_panel.dta", clear
keep if R==2000
gen Count_NonHalal = Total_Dining - Count_Halal
gen byte fall = (Mosque_Status=="Falling")
gen int gvar = 0
replace gvar = Renov_Year if fall & !missing(Renov_Year)
drop if fall & (gvar>2022 | gvar<2018)
drop if !fall & clean4==0
egen long mid = group(Mosque_ID)
gen Ei = gvar if gvar>0
gen double NHshare = cond(Total_Dining>0, 100*Count_NonHalal/Total_Dining, 0)
gen double ln_Total_Dining = ln(1+Total_Dining)
t4_cs   M_all_NHc Count_NonHalal mid "$X Total_Dining"
t4_cs   M_all_NHs NHshare mid "$X"
t4_cs   M_all_Dini Total_Dining mid "$X"
t4_cs   M_ln_Dini ln_Total_Dining mid "$X"
t4_bjs  M_bjs_NonH Count_NonHalal mid
t4_bjs  M_bjs_NHs NHshare mid
t4_bjs  M_bjs_Dini Total_Dining mid
t4_bjs  M_bjs_lnT ln_Total_Dining mid
t4_ppml M_ppml_NonH Count_NonHalal mid
t4_ppml M_ppml_Dini Total_Dining mid
quietly summarize Count_NonHalal
post EST ("M_mean_NonH") (.) (.) (.) (r(mean))
quietly egen byte _mt = tag(mid)
quietly count if _mt
post EST ("M_nmosq") (.) (.) (r(N)) (.)

* ---------------- cell level ----------------
nbhd_sample cell
egen long gid = group(Grid_ID)
egen long mid = group(Mosque_ID)
gen Ei = gvar if gvar>0
gen double NHshare = cond(Total_Dining>0, 100*Count_NonHalal/Total_Dining, 0)
gen double ln_Total_Dining = ln(1+Total_Dining)
quietly summarize Count_NonHalal
post EST ("C_mean_NonH") (.) (.) (.) (r(mean))
t4_cs   C_all_NHc Count_NonHalal gid "$X Total_Dining"
t4_cs   C_all_NHs NHshare gid "$X"
t4_cs   C_all_Dini Total_Dining gid "$X"
t4_cs   C_ln_Dini ln_Total_Dining gid "$X"
t4_bjs  C_bjs_NonH Count_NonHalal gid
t4_bjs  C_bjs_NHs NHshare gid
t4_bjs  C_bjs_Dini Total_Dining gid
t4_bjs  C_bjs_lnT ln_Total_Dining gid
t4_ppml C_ppml_NonH Count_NonHalal gid
t4_ppml C_ppml_Dini Total_Dining gid
* cell-years with at least one restaurant
keep if Total_Dining>0
gen double NHsc = 100*Count_NonHalal/Total_Dining
t4_cs   C_nz_NHc Count_NonHalal gid "$X Total_Dining"
t4_cs   C_nz_NHsc NHsc gid "$X"
t4_cs   C_nz_T Total_Dining gid "$X"
t4_cs   C_nz_lnT ln_Total_Dining gid "$X"

* ---------------- panel (c): restaurant sites held at their 2018 classification ----------------
foreach y in Count_Halal Halal_frozen50 Halal_frozvis50 {
    nbhd_sample cell
    quietly merge 1:1 Grid_ID Year using "$DATA/frozen_cohort.dta", keep(master match) nogen
    keep if Year>=2018
    egen long gid = group(Grid_ID)
    egen long mid = group(Mosque_ID)
    t4_cs F_`y' `y' gid "$X"
}
postclose EST

* ---------------- Table 4 ----------------
use "$TEMP/table4_estimates.dta", clear
capture program drop t4g
program define t4g, rclass
    args tag
    quietly summarize b if tag=="`tag'"
    return scalar b = r(mean)
    quietly summarize se if tag=="`tag'"
    return scalar se = r(mean)
    quietly summarize mean if tag=="`tag'"
    return scalar m = r(mean)
    quietly summarize nunits if tag=="`tag'"
    return scalar n = r(mean)
end
rt_open table4
local PA "(a) Cell level"
local PB "(b) Mosque level"
local PC "(c) Why the halal count falls, 2018-2022"
foreach r in "Callaway-Sant'Anna, all cells|C_all_NHc C_all_NHs C_all_Dini C_ln_Dini" ///
             "Callaway-Sant'Anna, cell-years with restaurants|C_nz_NHc C_nz_NHsc C_nz_T C_nz_lnT" ///
             "Imputation estimator, cell and year FE|C_bjs_NonH C_bjs_NHs C_bjs_Dini C_bjs_lnT" ///
             "Poisson, cohort-by-year effects|C_ppml_NonH - C_ppml_Dini -" {
    tokenize "`r'", parse("|")
    local lab "`1'"
    local tags "`3'"
    local k = 0
    foreach t of local tags {
        local k = `k' + 1
        if "`t'"=="-" continue
        t4g `t'
        local f = cond(`k'==2, "%9.2f", cond(strpos("`t'","ppml"), "%9.3f", "%9.4f"))
        rt_b "`PA'" "`lab'" `k' `r(b)' `r(se)' "`f'"
    }
}
t4g C_mean_NonH
rt_v "`PA'" "Dep. var. mean" 1 `r(m)' "%9.3f"
t4g C_all_NHs
rt_v "`PA'" "Dep. var. mean" 2 `r(m)' "%9.2f"
t4g C_all_Dini
rt_v "`PA'" "Dep. var. mean" 3 `r(m)' "%9.3f"
t4g C_ln_Dini
rt_v "`PA'" "Dep. var. mean" 4 `r(m)' "%9.3f"
t4g C_all_Dini
rt_v "`PA'" "Number of cells" 1 `r(n)' "%12.0fc"
t4g C_nz_T
rt_v "`PA'" "Cells with restaurants in at least one year" 1 `r(n)' "%12.0fc"
t4g C_nz_NHsc
rt_v "`PA'" "Mean of the non-halal share, cell-years with restaurants" 2 `r(m)' "%9.1f"

foreach r in "Callaway-Sant'Anna|M_all_NHc M_all_NHs M_all_Dini M_ln_Dini" ///
             "Imputation estimator, mosque and year FE|M_bjs_NonH M_bjs_NHs M_bjs_Dini M_bjs_lnT" ///
             "Poisson, cohort-by-year effects|M_ppml_NonH - M_ppml_Dini -" {
    tokenize "`r'", parse("|")
    local lab "`1'"
    local tags "`3'"
    local k = 0
    foreach t of local tags {
        local k = `k' + 1
        if "`t'"=="-" continue
        t4g `t'
        local f = cond(`k'==2, "%9.2f", "%9.3f")
        rt_b "`PB'" "`lab'" `k' `r(b)' `r(se)' "`f'"
    }
}
t4g M_mean_NonH
rt_v "`PB'" "Dep. var. mean" 1 `r(m)' "%9.2f"
t4g M_all_NHs
rt_v "`PB'" "Dep. var. mean" 2 `r(m)' "%9.2f"
t4g M_all_Dini
rt_v "`PB'" "Dep. var. mean" 3 `r(m)' "%9.2f"
t4g M_ln_Dini
rt_v "`PB'" "Dep. var. mean" 4 `r(m)' "%9.3f"
t4g M_nmosq
rt_v "`PB'" "Number of mosques" 1 `r(n)' "%12.0fc"

* panel (c): visible halal restaurants | pre-policy sites still open | still open and visible
local k = 0
foreach y in Count_Halal Halal_frozen50 Halal_frozvis50 {
    local k = `k' + 1
    t4g F_`y'
    rt_b "`PC'" "Callaway-Sant'Anna, all cells" `k' `r(b)' `r(se)' "%9.4f"
}
local k = 0
foreach y in Count_Halal Halal_frozen50 Halal_frozvis50 {
    local k = `k' + 1
    t4g F_`y'
    rt_v "`PC'" "Dep. var. mean" `k' `r(m)' "%9.3f"
}
t4g F_Count_Halal
local base = r(b)
t4g F_Halal_frozen50
rt_v "`PC'" "Share of the decline in column 1 (%)" 2 `=100*r(b)/`base'' "%9.0f"
t4g F_Halal_frozvis50
rt_v "`PC'" "Share of the decline in column 1 (%)" 3 `=100*r(b)/`base'' "%9.0f"
rt_close "$OUT_M"
