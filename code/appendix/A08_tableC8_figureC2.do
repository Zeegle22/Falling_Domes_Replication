* =============================================================================
* A08_tableC8_figureC2.do
* Table C8   The effect of renovation by 500-meter ring
* Figure C2  The ring design and the effect in the far ring (panel B: effects
*            by 200 m band, the same estimates as Figure 6)
* Data: cell_panel, mosque_design
* =============================================================================

rt_open tableC8
forvalues k = 1/4 {
    spec_cs NB`k'_ct_withzero withzero ct band`k' 2000 clean4 never
    rt_b "" "Halal restaurants" `k' `r(b)' `r(se)' "%9.4f"
    local nc`k' = r(ncell)
    spec_cs NB`k'_sh_withzero withzero sh band`k' 2000 clean4 never
    rt_b "" "Halal share, all cells (pp)" `k' `=100*r(b)' `=100*r(se)' "%9.2f"
    spec_cs NB`k'_sh_nonzero nonzero sh band`k' 2000 clean4 never
    rt_b "" "Halal share, cells with restaurants (pp)" `k' `=100*r(b)' `=100*r(se)' "%9.2f"
    local nn`k' = r(ncell)
}
forvalues k = 1/4 {
    rt_v "" "Number of cells" `k' `nc`k'' "%12.0fc"
}
forvalues k = 1/4 {
    rt_v "" "Number of cells, share among cells with restaurants" `k' `nn`k'' "%12.0fc"
}
rt_close "$OUT_A"

* ---------------- Figure C2, panel B ----------------
capture confirm file "$TEMP/fineband.dta"
if _rc do "$ROOT/code/main/M04_figure6.do"
use "$TEMP/fineband.dta", clear
keep if outcome=="ct_withzero"
gen mid_m = (lo+hi)/2
gen lo95 = b - 1.96*se
gen hi95 = b + 1.96*se
* far-ring effect: average of the 1-2 km bands weighted by their number of cells
quietly summarize b [aw=ncell] if band>=6
local wfar = r(mean)
gen far = `wfar' if band>=6
twoway (rcap lo95 hi95 mid_m, lcolor("164 36 35")) (scatter b mid_m, mcolor("164 36 35")) ///
       (line far mid_m if band>=6, lpattern(dash) lcolor("31 78 121")), ///
       yline(0, lcolor(gs8)) xline(500 1000, lpattern(dot) lcolor(gs10)) ///
       xlabel(0 "0" 500 "0.5" 1000 "1" 1500 "1.5" 2000 "2") xscale(range(0 2000)) ///
       xtitle("Distance to mosque (km)") ytitle("Effect on halal restaurants per cell") ///
       legend(order(3 "Far-ring effect (1-2 km), cell-weighted") ring(0) position(5)) ///
       title("B. Effect by 200-meter band", position(11) size(medium)) graphregion(color(white))
graph export "$OUT_A/figures/figureC2_ring_design.pdf", replace
