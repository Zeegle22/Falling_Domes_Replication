* =============================================================================
* A02_tableC1.do
* Table C1  What predicts renovation and its timing
* (also the variance shares quoted in Section 3.6)
* Data: mosque_panel.dta, mosque_design.dta
* =============================================================================

use "$DATA/mosque_panel.dta", clear
keep if R==2000
merge m:1 Mosque_ID using "$DATA/mosque_design.dta", keep(master match) nogen update replace
preserve
keep if Year<=2017
collapse (mean) night_light pop_density Count_Halal Total_Dining (max) subway_500m, by(Mosque_ID)
rename (night_light pop_density Count_Halal Total_Dining subway_500m) (b_nl b_pop b_halal b_total b_sub)
tempfile base
save `base'
restore
keep if Year==2015
keep Mosque_ID Mosque_Status Renov_Year Province City clean4 cl_size
merge 1:1 Mosque_ID using `base', keep(match) nogen
gen byte fall = (Mosque_Status=="Falling")
gen double b_share = cond(b_total>0, b_halal/b_total, 0)
gen double lb_total = ln(1+b_total)
gen double lb_halal = ln(1+b_halal)
egen long pid = group(Province)
egen long cid = group(City)
keep if (fall & inrange(Renov_Year, 2018, 2022)) | (!fall & clean4==1)
global Z b_nl b_pop b_sub lb_total lb_halal b_share cl_size

rt_open tableC1
local labs `" "Night-light intensity" "Population intensity" "Subway station within 500 m" "log(1 + restaurants)" "log(1 + halal restaurants)" "Halal share" "Mosques within 4 km" "'
local k = 0
foreach m in "reg fall $Z, robust" "areg fall $Z, absorb(pid) vce(robust)" "areg fall $Z, absorb(cid) vce(robust)" ///
             "reg Renov_Year $Z if fall, robust" "areg Renov_Year $Z if fall, absorb(pid) vce(robust)" ///
             "areg Renov_Year $Z if fall, absorb(cid) vce(robust)" {
    local k = `k' + 1
    quietly `m'
    local j = 0
    foreach v of global Z {
        local j = `j' + 1
        local lab : word `j' of `labs'
        rt_b "" "`lab'" `k' `=_b[`v']' `=_se[`v']' "%9.4f" `=2*ttail(e(df_r),abs(_b[`v']/_se[`v']))'
    }
    local N = e(N)
    local r2 = e(r2)
    quietly test $Z
    rt_v "" "Observations" `k' `N' "%12.0fc"
    rt_v "" "R2" `k' `r2' "%9.3f"
    rt_v "" "Joint F" `k' `=r(F)' "%9.2f"
    rt_v "" "Joint p" `k' `=r(p)' "%9.3f"
}
* Section 3.6: share of the variance of renovation years explained by city fixed effects
* (all renovated mosques of the estimating sample)
quietly areg Renov_Year if fall, absorb(cid)
rt_v "" "R2, city fixed effects only (renovation year)" 6 `=e(r2)' "%9.3f"
rt_close "$OUT_A"
