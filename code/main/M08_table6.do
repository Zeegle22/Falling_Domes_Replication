* =============================================================================
* M08_table6.do
* Table 6  Renovation and firm exit
* Data: exit_panel.dta (firm-year panel, 2015-2023)
*       exit_survival.dta (firm spells split at the renovation date and its
*       anniversaries; analysis time = firm age in days)
* =============================================================================

global XB nl15 pop15 subway15 dist_km n_all_2000m
global XT nl pop subway

rt_open table6
local PA "(a) Linear probability of exit in year t"
local PB "(b) Cox proportional hazards, hazard ratios"

* ---------------- panel (a) ----------------
use "$DATA/exit_panel.dta", clear
csdid exit_t $XB, time(Year) gvar(gvar) method(dripw) cluster(mid)
cs_att
rt_b "`PA'" "Renovation x Post" 1 `r(b)' `r(se)' "%9.4f"
rt_v "`PA'" "Number of firm-years" 1 `=e(N)' "%12.0fc"

reghdfe exit_t RxPxH $XT, absorb(firm_id mid#Year halal#Year) vce(cluster mid)
rt_b "`PA'" "Renovation x Post x Halal" 2 `=_b[RxPxH]' `=_se[RxPxH]' "%9.4f" `=2*ttail(e(df_r),abs(_b[RxPxH]/_se[RxPxH]))'
rt_v "`PA'" "Number of firm-years" 2 `=e(N)' "%12.0fc"
rt_v "`PA'" "Adjusted R2" 2 `=e(r2_a)' "%9.3f"

reghdfe exit_t RxPxN $XT if ring!=2, absorb(firm_id mid#Year near500#Year) vce(cluster mid)
rt_b "`PA'" "Renovation x Post x Near" 3 `=_b[RxPxN]' `=_se[RxPxN]' "%9.4f" `=2*ttail(e(df_r),abs(_b[RxPxN]/_se[RxPxN]))'
rt_v "`PA'" "Number of firm-years" 3 `=e(N)' "%12.0fc"
rt_v "`PA'" "Adjusted R2" 3 `=e(r2_a)' "%9.3f"

* ---------------- panel (b): Cox models, baseline hazard stratified by mosque ----------------
use "$DATA/exit_survival.dta", clear
gen double t1 = _t
gen double t0 = _t0
gen byte   d1 = _d
drop _st _d _t _t0
stset t1, id(firm_id) time0(t0) failure(d1==1)

capture program drop hr_post
program define hr_post
    args panel row col v
    local hr = exp(_b[`v'])
    local s  = `hr'*_se[`v']
    local p  = 2*normal(-abs(_b[`v']/_se[`v']))
    rt_b "`panel'" "`row'" `col' `hr' `s' "%9.3f" `p'
end

stcox RxP halal near500 $XB, strata(mid) vce(cluster mid)
hr_post "`PB'" "Renovation x Post" 1 RxP
hr_post "`PB'" "Halal" 1 halal
hr_post "`PB'" "Near" 1 near500
rt_v "`PB'" "Number of observations" 1 `=e(N)' "%12.0fc"

stcox RxP RxPxH halal near500 $XB, strata(mid) vce(cluster mid)
hr_post "`PB'" "Renovation x Post" 2 RxP
hr_post "`PB'" "Renovation x Post x Halal" 2 RxPxH
hr_post "`PB'" "Halal" 2 halal
hr_post "`PB'" "Near" 2 near500
rt_v "`PB'" "Number of observations" 2 `=e(N)' "%12.0fc"

stcox RxP RxPxN halal near500 $XB if ring!=2, strata(mid) vce(cluster mid)
hr_post "`PB'" "Renovation x Post" 3 RxP
hr_post "`PB'" "Renovation x Post x Near" 3 RxPxN
hr_post "`PB'" "Halal" 3 halal
hr_post "`PB'" "Near" 3 near500
rt_v "`PB'" "Number of observations" 3 `=e(N)' "%12.0fc"
rt_close "$OUT_M"

* ---------------- numbers quoted in Section 5.2 ----------------
* hazard ratio of exposed versus unexposed halal firms (column 2), and a
* city-stratified Cox model in which the hazard ratio varies with years since
* renovation (1, 2, 3, 4+), separately for non-halal and halal firms
rt_open table6_text
stcox RxP RxPxH halal near500 $XB, strata(mid) vce(cluster mid)
lincom RxP + RxPxH
rt_b "" "Halal firms, exposed vs. not exposed (hazard ratio)" 1 `=exp(r(estimate))' `=exp(r(estimate))*r(se)' "%9.3f" `=r(p)'
gen byte dur = 0
replace dur = min(yrs_renov, 3) + 1 if RxP==1
stcox i.dur i.dur#c.halal fall halal c.fall#c.halal near500 $XB, strata(cid) vce(cluster mid)
forvalues k = 1/4 {
    lincom `k'.dur
    rt_b "" "Year `k' after renovation (4 = fourth year on)" 1 `=exp(r(estimate))' `=exp(r(estimate))*r(se)' "%9.3f" `=r(p)'
    lincom `k'.dur + `k'.dur#c.halal
    rt_b "" "Year `k' after renovation (4 = fourth year on)" 2 `=exp(r(estimate))' `=exp(r(estimate))*r(se)' "%9.3f" `=r(p)'
    lincom `k'.dur#c.halal
    rt_b "" "Year `k' after renovation (4 = fourth year on)" 3 `=exp(r(estimate))' `=exp(r(estimate))*r(se)' "%9.3f" `=r(p)'
}
* columns: 1 non-halal firms; 2 halal firms; 3 halal relative to non-halal
rt_close "$OUT_M"
