* =============================================================================
* A10_tableC10.do
* Table C10  Re-registration after exit
* Data: reregistration.dta (catering firms that left the register in 2015-2022;
*       relocated = the same legal representative founded another sample firm
*       in the exit year or the three years after it; relocated_strict = the
*       same, keeping only representative names borne by fewer than ten firms)
* =============================================================================

use "$DATA/reregistration.dta", clear
egen long mid = group(Mosque_ID)
egen long ctid = group(City)

capture program drop c10
program define c10
    args panel row col v
    rt_b "`panel'" "`row'" `col' `=_b[`v']' `=_se[`v']' "%9.4f" `=2*ttail(e(df_r),abs(_b[`v']/_se[`v']))'
    rt_v "`panel'" "`row'" 2 `=e(N)' "%12.0fc"
    rt_v "`panel'" "`row'" 3 `=e(N_clust)' "%12.0fc"
end

rt_open tableC10
local PA "(a) Renovated versus control mosques; city and exit-year fixed effects"
local PB "(b) All exits; mosque and exit-year fixed effects"
local PC "(c) Exits in renovated neighborhoods; mosque and exit-year fixed effects"
reghdfe relocated fall, absorb(ctid exit_year) vce(cluster mid)
c10 "`PA'" "Renovated mosque, all exits" 1 fall
reghdfe relocated fall if halal_s4==1, absorb(ctid exit_year) vce(cluster mid)
c10 "`PA'" "Renovated mosque, halal exits only" 1 fall
reghdfe relocated c.fall#c.halal_s4 halal_s4, absorb(mid exit_year) vce(cluster mid)
c10 "`PB'" "Renovated x Halal" 1 c.fall#c.halal_s4
rt_b "`PB'" "Halal (broad measure)" 1 `=_b[halal_s4]' `=_se[halal_s4]' "%9.4f" `=2*ttail(e(df_r),abs(_b[halal_s4]/_se[halal_s4]))'
reghdfe relocated_strict c.fall#c.halal_s4 halal_s4, absorb(mid exit_year) vce(cluster mid)
c10 "`PB'" "Renovated x Halal, strict measure" 1 c.fall#c.halal_s4
rt_b "`PB'" "Halal (strict measure)" 1 `=_b[halal_s4]' `=_se[halal_s4]' "%9.4f" `=2*ttail(e(df_r),abs(_b[halal_s4]/_se[halal_s4]))'
reghdfe relocated c.post_renov#c.halal_s4 post_renov halal_s4 if fall==1, absorb(mid exit_year) vce(cluster mid)
c10 "`PC'" "Post-renovation x Halal" 1 c.post_renov#c.halal_s4
c10 "`PC'" "Post-renovation" 1 post_renov
c10 "`PC'" "Halal" 1 halal_s4
rt_close "$OUT_A"
