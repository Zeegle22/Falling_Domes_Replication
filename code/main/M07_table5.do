* =============================================================================
* M07_table5.do
* Table 5  Renovation and the composition of new catering firms
* Data: entry.dta (one row per catering firm in its founding year, 2015-2023)
* =============================================================================

global XB nl15 pop15 subway15 dist_km n_all_2000m   // baseline covariates (Callaway-Sant'Anna)
global XT nl pop subway                             // cell controls (two-way fixed effects)

use "$DATA/entry.dta", clear
rt_open table5
local PA "(a) Callaway-Sant'Anna DID"
local PB "(b) Triple difference: halal versus non-halal entrants"
local PC "(c) Triple difference: 0-500 m versus 1-2 km"
local k = 0
foreach y in is_company is_individual is_mgmt_co ln_cap_reg halal {
    local k = `k' + 1
    csdid `y' $XB, time(Year) gvar(gvar) method(dripw) cluster(mid)
    cs_att
    rt_b "`PA'" "Renovation x Post" `k' `r(b)' `r(se)' "%9.4f"
    rt_v "`PA'" "Number of observations" `k' `=e(N)' "%12.0fc"
}
local k = 0
foreach y in is_company is_individual is_mgmt_co ln_cap_reg {
    local k = `k' + 1
    reghdfe `y' RxPxH $XT, absorb(gid mid#Year halal#Year halal#mid) vce(cluster mid)
    rt_b "`PB'" "Renovation x Post x Halal" `k' `=_b[RxPxH]' `=_se[RxPxH]' "%9.4f" `=2*ttail(e(df_r),abs(_b[RxPxH]/_se[RxPxH]))'
    rt_v "`PB'" "Number of observations" `k' `=e(N)' "%12.0fc"
    rt_v "`PB'" "Adjusted R2" `k' `=e(r2_a)' "%9.3f"
}
local k = 0
foreach y in is_company is_individual is_mgmt_co ln_cap_reg halal {
    local k = `k' + 1
    reghdfe `y' RxPxN $XT if ring!=2, absorb(gid mid#Year near500#Year) vce(cluster mid)
    rt_b "`PC'" "Renovation x Post x Near" `k' `=_b[RxPxN]' `=_se[RxPxN]' "%9.4f" `=2*ttail(e(df_r),abs(_b[RxPxN]/_se[RxPxN]))'
    rt_v "`PC'" "Number of observations" `k' `=e(N)' "%12.0fc"
    rt_v "`PC'" "Adjusted R2" `k' `=e(r2_a)' "%9.3f"
}
rt_close "$OUT_M"
