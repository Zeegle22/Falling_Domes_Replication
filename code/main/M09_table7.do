* =============================================================================
* M09_table7.do
* Table 7  Renovation and identity concealment
* Data: rename_panel.dta (firm-year panel; registered-name change)
*       rename_shift.dta (firms that renamed: change in semantic score)
*       poi_rename_panel.dta (stores under the same map ID, 2020 and 2023)
* =============================================================================

global XB nl15 pop15 subway15 dist_km n_all_2000m
global XT nl pop subway

rt_open table7
local PA "(a) Callaway-Sant'Anna DID"
local PB "(b) Triple difference: halal versus non-halal firms"
local PC "(c) Triple difference: 0-500 m versus 1-2 km"

capture program drop t7_tw
program define t7_tw
    args panel row col v
    rt_b "`panel'" "`row'" `col' `=_b[`v']' `=_se[`v']' "%9.4f" `=2*ttail(e(df_r),abs(_b[`v']/_se[`v']))'
    rt_v "`panel'" "Number of observations" `col' `=e(N)' "%12.0fc"
    rt_v "`panel'" "Adjusted R2" `col' `=e(r2_a)' "%9.3f"
end

* (1) registered name changed in the year
use "$DATA/rename_panel.dta", clear
csdid rename_t $XB, time(Year) gvar(gvar) method(dripw) cluster(mid)
cs_att
rt_b "`PA'" "Renovation x Post" 1 `r(b)' `r(se)' "%9.4f"
rt_v "`PA'" "Number of observations" 1 `=e(N)' "%12.0fc"
reghdfe rename_t RxPxH $XT, absorb(firm_id mid#Year halal#Year) vce(cluster mid)
t7_tw "`PB'" "Renovation x Post x Halal" 1 RxPxH
reghdfe rename_t RxPxN $XT if ring!=2, absorb(firm_id mid#Year near500#Year) vce(cluster mid)
t7_tw "`PC'" "Renovation x Post x Near" 1 RxPxN

* (2) change in the semantic score of the registered name
use "$DATA/rename_shift.dta", clear
csdid d_shift $XB, time(Year) gvar(gvar) method(dripw) cluster(mid)
cs_att
rt_b "`PA'" "Renovation x Post" 2 `r(b)' `r(se)' "%9.4f"
rt_v "`PA'" "Number of observations" 2 `=e(N)' "%12.0fc"
reghdfe d_shift RxPxH $XT, absorb(gid mid#Year halal#Year halal#mid) vce(cluster mid)
t7_tw "`PB'" "Renovation x Post x Halal" 2 RxPxH
reghdfe d_shift RxPxN $XT if ring!=2, absorb(gid mid#Year near500#Year) vce(cluster mid)
t7_tw "`PC'" "Renovation x Post x Near" 2 RxPxN

* (3)-(4) storefront name renamed by 2023, semantic score of the storefront name
use "$DATA/poi_rename_panel.dta", clear
local k = 2
foreach y in renamed_t shift_t {
    local k = `k' + 1
    preserve
    csdid `y' $XB, ivar(pair_id) time(period) gvar(gvar) method(dripw) cluster(mid)
    cs_att
    rt_b "`PA'" "Renovation x Post" `k' `r(b)' `r(se)' "%9.4f"
    rt_v "`PA'" "Number of observations" `k' `=e(N)' "%12.0fc"
    restore
    reghdfe `y' RxPxH $XT, absorb(pair_id mid#period halal#period) vce(cluster mid)
    t7_tw "`PB'" "Renovation x Post x Halal" `k' RxPxH
    reghdfe `y' RxPxN $XT if ring!=2, absorb(pair_id mid#period near500#period) vce(cluster mid)
    t7_tw "`PC'" "Renovation x Post x Near" `k' RxPxN
}
rt_close "$OUT_M"
