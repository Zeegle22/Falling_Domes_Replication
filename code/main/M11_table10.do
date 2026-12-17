* =============================================================================
* M11_table10.do
* Table 10  Calibrated change in the variety-adjusted cost of halal dining
* Inputs: the cell-level estimate of the baseline design (spec N1), its
* Rambachan-Roth bounds, and the density-group estimates of Table 8.
* Run after M10 (uses $TEMP/table8_groups.dta).
* =============================================================================

* price index change (%) at elasticity s for a d% change in the number of varieties
capture program drop dP
program define dP, rclass
    args d s
    local dl = -ln(1 + `d'/100)/(`s' - 1)
    return scalar p  = 100*(exp(`dl') - 1)
    return scalar cv = 100*`dl'
end

spec_cs N1_ct_withzero withzero ct disk 2000 clean4 never
local b = r(b)
local mean = r(dvm)
honest_cs HDC_ct ct cell

rt_open table10
local PA "(a) All renovated neighborhoods"
local PB "(b) Halal-observant consumers, by number of other mosques within 2 km"
local d = 100*`b'/`mean'
dP `d' 4
rt_v "`PA'" "Halal-observant consumers" 1 `d' "%9.0f"
rt_v "`PA'" "Halal-observant consumers" 2 `r(p)' "%9.1f"
local cv = r(cv)
dP `d' 4.36
rt_v "`PA'" "Halal-observant consumers" 3 `r(p)' "%9.1f"
dP `d' 2.28
rt_v "`PA'" "Halal-observant consumers" 4 `r(p)' "%9.1f"
rt_v "`PA'" "Halal-observant consumers" 5 `cv' "%9.1f"
* sensitivity bounds: upper and lower ends of the Delta^RM interval
preserve
use "$TEMP/honest_HDC_ct.dta", clear
foreach m in 0 0.5 {
    quietly summarize ub if abs(M-`m')<1e-9
    local du = 100*r(mean)/`mean'
    quietly summarize lb if abs(M-`m')<1e-9
    local dl = 100*r(mean)/`mean'
    local row "Sensitivity bounds, M-bar = `m'"
    rt_v "`PA'" "`row'" 1 `du' "%9.0f"
    rt_v "`PA'" "`row' (to)" 1 `dl' "%9.0f"
    dP `du' 4
    rt_v "`PA'" "`row'" 2 `r(p)' "%9.1f"
    rt_v "`PA'" "`row'" 5 `r(cv)' "%9.1f"
    dP `dl' 4
    rt_v "`PA'" "`row' (to)" 2 `r(p)' "%9.1f"
    rt_v "`PA'" "`row' (to)" 5 `r(cv)' "%9.1f"
}
restore

use "$TEMP/table8_groups.dta", clear
keep if dim=="den" & outcome=="ct_all"
local lb0 "None"
local lb1 "One or two"
local lb2 "Three or more"
forvalues g = 0/2 {
    quietly summarize b if grp==`g'
    local bg = r(mean)
    quietly summarize premean if grp==`g'
    local d = 100*`bg'/r(mean)
    rt_v "`PB'" "`lb`g''" 1 `d' "%9.0f"
    dP `d' 4
    rt_v "`PB'" "`lb`g''" 2 `r(p)' "%9.1f"
    local cv = r(cv)
    dP `d' 4.36
    rt_v "`PB'" "`lb`g''" 3 `r(p)' "%9.1f"
    dP `d' 2.28
    rt_v "`PB'" "`lb`g''" 4 `r(p)' "%9.1f"
    rt_v "`PB'" "`lb`g''" 5 `cv' "%9.1f"
}
rt_close "$OUT_M"
