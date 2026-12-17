* =============================================================================
* M04_figure6.do
* Figure 6  The effect of renovation by distance to the mosque
* Ten 200 m distance bands; Callaway-Sant'Anna average effect in each band.
* The same estimates are used by Appendix Figure C2 (panel B).
* Data: cell_panel, mosque_design
* =============================================================================

capture postclose FB
postfile FB str14 outcome int band lo hi double b se long nobs ncell nmosq ///
    using "$TEMP/fineband.dta", replace

foreach spec in "ct withzero" "sh withzero" "sh nonzero" {
    local oc  : word 1 of `spec'
    local smp : word 2 of `spec'
    forvalues k = 1/10 {
        local lo = (`k'-1)*200
        local hi = `k'*200
        mksample `smp' `oc' disk 2000 clean4
        quietly keep if Dist_to_Nearest>`lo' & Dist_to_Nearest<=`hi'
        quietly egen long g2 = group(gid)
        quietly drop gid
        quietly rename g2 gid
        quietly egen byte _gt = tag(gid)
        quietly count if _gt
        local ng = r(N)
        quietly egen byte _mt = tag(mid)
        quietly count if _mt
        local nm = r(N)
        csdid $Y $X, ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
        cs_att
        post FB ("`oc'_`smp'") (`k') (`lo') (`hi') (r(b)) (r(se)) (_N) (`ng') (`nm')
    }
}
postclose FB

use "$TEMP/fineband.dta", clear
export delimited using "$OUT_M/figures/figure6_distance_profile.csv", replace
gen mid_m = (lo+hi)/2
gen lo95 = b - 1.96*se
gen hi95 = b + 1.96*se
local i = 0
foreach spec in "ct_withzero|Halal count, all cells|166 202 253" ///
                "sh_withzero|Halal share, all cells|180 220 180" ///
                "sh_nonzero|Halal share, cells with restaurants|254 191 193" {
    local i = `i' + 1
    tokenize "`spec'", parse("|")
    twoway (rbar lo95 hi95 mid_m if outcome=="`1'", barwidth(110) color("`5'") lwidth(none)) ///
           (scatter b mid_m if outcome=="`1'", mcolor(black) msize(small)), ///
           yline(0, lcolor(gs8)) xlabel(100 "0-200" 300 "200-400" 500 "400-600" 700 "600-800" ///
           900 "800-1,000" 1100 "1,000-1,200" 1300 "1,200-1,400" 1500 "1,400-1,600" 1700 "1,600-1,800" ///
           1900 "1,800-2,000", angle(45) labsize(small)) xtitle("Distance to mosque (m)") ///
           ytitle("ATT (95% CI)") title("`3'", size(medium)) legend(off) graphregion(color(white)) name(g`i', replace)
}
graph combine g1 g2 g3, cols(3) graphregion(color(white)) xsize(13) ysize(4.5)
graph export "$OUT_M/figures/figure6_distance_profile.pdf", replace
