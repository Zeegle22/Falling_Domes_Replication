* =============================================================================
* M03_figure5.do
* Figure 5  Event-study paths of halal restaurants and the halal share
* Uses the event-study coefficients saved by M02_table2_figure5.do
* (Table 2, columns 3 and 6: units with at least one restaurant).
* =============================================================================

capture program drop es_panel
program define es_panel
    args tag title ytitle color name
    use "$TEMP/es_`tag'.dta", clear
    keep if regexm(term, "^T[mp][0-9]+$")
    gen k = real(substr(term, 3, .))*cond(substr(term, 2, 1)=="m", -1, 1)
    local n = _N + 1
    set obs `n'
    replace term = "Tm1" in `n'
    replace k = -1 in `n'
    replace b = 0 in `n'
    replace se = 0 in `n'
    gen lo = b - 1.96*se
    gen hi = b + 1.96*se
    sort k
    twoway (rbar lo hi k if se>0, barwidth(0.42) color("`color'") lwidth(none)) ///
           (scatter b k, mcolor(black) msymbol(circle) msize(small)), ///
           yline(0, lpattern(dash) lcolor(gs8)) xline(-1, lpattern(dot) lcolor(gs8)) ///
           xlabel(-7(1)4) xtitle("Years relative to mosque renovation") ytitle("`ytitle'") ///
           title("`title'", size(medium)) legend(off) graphregion(color(white)) name(`name', replace)
end

es_panel A_c3 "(a) Mosque level: halal count" "Halal restaurants" "166 202 253" pa
es_panel A_c6 "(b) Mosque level: halal share" "Halal share" "254 191 193" pb
es_panel C_c3 "(c) Cell level: halal count" "Halal restaurants" "166 202 253" pc
es_panel C_c6 "(d) Cell level: halal share" "Halal share" "254 191 193" pd
graph combine pa pb pc pd, cols(2) graphregion(color(white)) xsize(8.8) ysize(6)
graph export "$OUT_M/figures/figure5_event_study.pdf", replace

* coefficients behind the figure
clear
gen str6 panel = ""
foreach t in A_c3 A_c6 C_c3 C_c6 {
    append using "$TEMP/es_`t'.dta"
    replace panel = "`t'" if panel==""
}
order panel
export delimited using "$OUT_M/figures/figure5_event_study_coefficients.csv", replace
