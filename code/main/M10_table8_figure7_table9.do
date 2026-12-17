* =============================================================================
* M10_table8_figure7_table9.do
* Table 8   The effect of renovation by neighborhood type
* Figure 7  Relative effects of renovation by neighborhood type
* Table 9   Adjustment margins by mosque density
* Data: cell_panel, mosque_design, mosque_attributes, mosque_spatial,
*       entry, poi_rename_panel
* =============================================================================

* ---------------- cell sample with the neighborhood-type groups ----------------
use Mosque_ID Year H using "$DATA/mosque_spatial.dta", clear
keep if inrange(Year, 2015, 2017)
collapse (mean) Hbase = H, by(Mosque_ID)
tempfile HB
save `HB'

use Grid_ID Year Count_Halal Total_Dining Mosque_ID Renov_Year Mosque_Status City Dist_to_Nearest ///
    Isolation_Index Whole_Isolation_Index night_light pop_density subway_500m using "$DATA/cell_panel.dta", clear
keep if Dist_to_Nearest<=2000
merge m:1 Mosque_ID using "$DATA/mosque_design.dta", keep(master match) nogen keepusing(clean4)
gen byte fall = (Mosque_Status=="Falling")
gen int gvar = 0
replace gvar = Renov_Year if fall & !missing(Renov_Year)
drop if fall & (gvar>2022 | gvar<2018)
drop if !fall & clean4==0
merge m:1 Mosque_ID using "$DATA/mosque_attributes.dta", keep(master match) keepusing(n_mosq_2km z_dq)
assert _merge==3 if fall
drop _merge
merge m:1 Mosque_ID using `HB', keep(master match) nogen
* other mosques within 2 km: 0 | 1-2 | 3+
gen byte z_den = cond(n_mosq_2km==0, 0, cond(n_mosq_2km<=2, 1, 2)) if fall
* halal restaurants within 2 km, 2015-2017: terciles among renovated mosques
egen byte _mt = tag(Mosque_ID)
xtile _tq = Hbase if _mt & fall, nq(3)
bysort Mosque_ID (_tq): replace _tq = _tq[1]
gen byte z_agg = _tq - 1 if fall
* neighbors by renovation status: 0 none | 1 renovated only | 2 unrenovated only | 3 both
foreach v in z_den z_agg z_dq {
    replace `v' = 0 if !fall
}
drop _mt _tq
tempfile BASE
save `BASE'

* ---------------- group estimates (Callaway-Sant'Anna) ----------------
capture postclose HT
postfile HT str4 dim int grp str8 outcome double b se premean nobs ntm using "$TEMP/table8_groups.dta", replace
foreach r in "den 0 1 2" "dq 1 2 3" "agg 0 1 2" {
    local dim : word 1 of `r'
    local gl : list r - dim
    foreach g of local gl {
        foreach oc in ct_all sh_all sh_nz {
            use `BASE', clear
            keep if !fall | z_`dim'==`g'
            if "`oc'"=="sh_nz" keep if Total_Dining>0
            local y = cond("`oc'"=="ct_all","Count_Halal",cond("`oc'"=="sh_all","Whole_Isolation_Index","Isolation_Index"))
            quietly summarize `y' if fall & Year<gvar
            local pm = r(mean)
            egen long gid = group(Grid_ID)
            egen long mid = group(Mosque_ID)
            egen byte _m2 = tag(mid)
            quietly count if _m2 & fall
            local ntm = r(N)
            local nobs = _N
            csdid `y' $X, ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
            cs_att
            post HT ("`dim'") (`g') ("`oc'") (r(b)) (r(se)) (`pm') (`nobs') (`ntm')
        }
    }
}
postclose HT

* ---------------- differences between groups (imputation estimator, joint model) ----------------
capture postclose HD
postfile HD str4 dim str4 diff str8 outcome double b se nobs using "$TEMP/table8_diffs.dta", replace
foreach oc in ct_all sh_all sh_nz {
    use `BASE', clear
    if "`oc'"=="sh_nz" keep if Total_Dining>0
    local y = cond("`oc'"=="ct_all","Count_Halal",cond("`oc'"=="sh_all","Whole_Isolation_Index","Isolation_Index"))
    egen long gid = group(Grid_ID)
    egen long mid = group(Mosque_ID)
    gen Ei = gvar if gvar>0
    did_imputation `y' gid Year Ei, fe(gid Year) cluster(mid) autosample hetby(z_den)
    lincom tau_2 - tau_0
    post HD ("den") ("d20") ("`oc'") (r(estimate)) (r(se)) (e(N))
    did_imputation `y' gid Year Ei, fe(gid Year) cluster(mid) autosample hetby(z_dq)
    lincom tau_3 - tau_1
    post HD ("dq") ("d31") ("`oc'") (r(estimate)) (r(se)) (e(N))
    lincom tau_3 - tau_2
    post HD ("dq") ("d32") ("`oc'") (r(estimate)) (r(se)) (e(N))
}
postclose HD

* ---------------- Table 8 ----------------
rt_open table8
use "$TEMP/table8_groups.dta", clear
append using "$TEMP/table8_diffs.dta"
local PA "(a) Other mosques within 2 km"
local PB "(b) Neighboring mosques within 2 km, by renovation status"
local PC "(c) Halal restaurants within 2 km, 2015-2017"
foreach r in "den|0|None|`PA'" "den|1|One or two|`PA'" "den|2|Three or more|`PA'" "den|d20|Difference, three or more versus none|`PA'" ///
             "dq|1|Renovated only|`PB'" "dq|2|Unrenovated only|`PB'" "dq|3|Both|`PB'" ///
             "dq|d31|Difference, both versus renovated only|`PB'" "dq|d32|Difference, both versus unrenovated only|`PB'" ///
             "agg|0|None|`PC'" "agg|1|Fewer than 14|`PC'" "agg|2|14 or more|`PC'" {
    tokenize "`r'", parse("|")
    local isd = substr("`3'",1,1)=="d"
    local k = 0
    foreach oc in ct_all sh_all sh_nz {
        local k = `k' + 1
        if `isd' quietly summarize b if dim=="`1'" & diff=="`3'" & outcome=="`oc'"
        else quietly summarize b if dim=="`1'" & grp==`3' & outcome=="`oc'" & diff==""
        local b = r(mean)
        if `isd' quietly summarize se if dim=="`1'" & diff=="`3'" & outcome=="`oc'"
        else quietly summarize se if dim=="`1'" & grp==`3' & outcome=="`oc'" & diff==""
        local s = r(mean)
        local sc = cond("`oc'"=="ct_all", 1, 100)
        local f = cond("`oc'"=="ct_all", "%9.4f", "%9.2f")
        local lab "`5'"
        if !`isd' {
            quietly summarize ntm if dim=="`1'" & grp==`3' & outcome=="ct_all" & diff==""
            local lab "`5' (`=r(mean)' renovated mosques)"
        }
        rt_b "`7'" "`lab'" `k' `=`b'*`sc'' `=`s'*`sc'' "`f'"
    }
}
quietly summarize nobs if dim=="den" & grp==0 & outcome=="ct_all" & diff==""
* sample size of the full design (all groups and controls)
use `BASE', clear
rt_v "" "Number of observations" 1 `=_N' "%12.0fc"
rt_v "" "Number of observations" 2 `=_N' "%12.0fc"
quietly count if Total_Dining>0
rt_v "" "Number of observations" 3 `=r(N)' "%12.0fc"
rt_close "$OUT_M"

* ---------------- Figure 7: effects relative to the pre-renovation mean ----------------
use "$TEMP/table8_groups.dta", clear
keep if !(dim=="dq" & grp==0) & !(dim=="agg" & grp==0)
gen rel = 100*b/premean
gen lo = 100*(b - 1.96*se)/premean
gen hi = 100*(b + 1.96*se)/premean
gen pos = .
local p = 0
foreach r in "den 0" "den 1" "den 2" "dq 1" "dq 2" "dq 3" "agg 1" "agg 2" {
    local d : word 1 of `r'
    local g : word 2 of `r'
    local p = `p' - 10
    if inlist("`r'","dq 1","agg 1") local p = `p' - 8
    replace pos = `p' if dim=="`d'" & grp==`g'
}
label define pos -10 "None" -20 "One or two" -30 "Three or more" -48 "Renovated only" ///
    -58 "Unrenovated only" -68 "Both" -86 "Fewer than 14" -96 "14 or more", replace
label values pos pos
local i = 0
foreach r in "ct_all|(a) Halal restaurants" "sh_all|(b) Halal share, all cells" "sh_nz|(c) Halal share, cells with restaurants" {
    local i = `i' + 1
    tokenize "`r'", parse("|")
    twoway (rcap lo hi pos if outcome=="`1'" & dim=="den", horizontal lcolor("42 120 214")) ///
           (rcap lo hi pos if outcome=="`1'" & dim=="dq", horizontal lcolor("235 104 52")) ///
           (rcap lo hi pos if outcome=="`1'" & dim=="agg", horizontal lcolor("74 58 167")) ///
           (scatter pos rel if outcome=="`1'", mcolor(black) msize(small)), ///
           xline(0, lcolor(gs8)) ylabel(-10 -20 -30 -48 -58 -68 -86 -96, valuelabel angle(0) labsize(small)) ///
           ytitle("") xtitle("Effect, % of pre-renovation mean") title("`3'", size(medium)) legend(off) ///
           graphregion(color(white)) name(h`i', replace)
}
graph combine h1 h2 h3, cols(3) graphregion(color(white)) xsize(13) ysize(5)
graph export "$OUT_M/figures/figure7_heterogeneity.pdf", replace
export delimited dim grp outcome b se premean rel lo hi using "$OUT_M/figures/figure7_heterogeneity.csv", replace

* ---------------- Table 9: adjustment margins by mosque density ----------------
global XB nl15 pop15 subway15 dist_km n_all_2000m
global XT nl pop subway
use Mosque_ID n_mosq_2km using "$DATA/mosque_attributes.dta", clear
gen byte zden = cond(n_mosq_2km==0, 0, cond(n_mosq_2km<=2, 1, 2))
keep Mosque_ID zden
tempfile Z
save `Z'

rt_open table9
local P "Other mosques within 2 km"
* (1) halal share of new entrants: Renovation x Post by density group
use "$DATA/entry.dta", clear
merge m:1 Mosque_ID using `Z', keep(master match)
assert _merge==3
drop _merge
forvalues k = 0/2 {
    gen double RxP_g`k' = RxP*(zden==`k')
}
reghdfe halal RxP_g0 RxP_g1 RxP_g2 $XT, absorb(gid zden#Year) vce(cluster mid)
local N1 = e(N)
local lb0 "None"
local lb1 "One or two"
local lb2 "Three or more"
forvalues k = 0/2 {
    rt_b "`P'" "`lb`k''" 1 `=100*_b[RxP_g`k']' `=100*_se[RxP_g`k']' "%9.2f" `=2*ttail(e(df_r),abs(_b[RxP_g`k']/_se[RxP_g`k']))'
}
lincom RxP_g2 - RxP_g0
rt_b "`P'" "Difference, three or more versus none" 1 `=100*r(estimate)' `=100*r(se)' "%9.2f" `=r(p)'
* (2)-(3) storefront renamed, semantic score: Renovation x Post x Halal by density group
use "$DATA/poi_rename_panel.dta", clear
merge m:1 Mosque_ID using `Z', keep(master match)
assert _merge==3
drop _merge
local c = 1
foreach y in renamed_t shift_t {
    local c = `c' + 1
    preserve
    forvalues k = 1/2 {
        gen double RxPxH_g`k' = RxPxH*(zden==`k')
    }
    reghdfe `y' RxPxH RxPxH_g1 RxPxH_g2 $XT, absorb(pair_id mid#period halal#period zden#period halal#zden#period) vce(cluster mid)
    local N`c' = e(N)
    local sc = cond("`y'"=="renamed_t", 100, 1)
    local f = cond("`y'"=="renamed_t", "%9.2f", "%9.4f")
    forvalues k = 0/2 {
        if `k'==0 lincom RxPxH
        else lincom RxPxH + RxPxH_g`k'
        rt_b "`P'" "`lb`k''" `c' `=`sc'*r(estimate)' `=`sc'*r(se)' "`f'" `=r(p)'
    }
    lincom RxPxH_g2
    rt_b "`P'" "Difference, three or more versus none" `c' `=`sc'*r(estimate)' `=`sc'*r(se)' "`f'" `=r(p)'
    restore
}
rt_v "" "Number of observations" 1 `N1' "%12.0fc"
rt_v "" "Number of observations" 2 `N2' "%12.0fc"
rt_v "" "Number of observations" 3 `N3' "%12.0fc"
rt_close "$OUT_M"
