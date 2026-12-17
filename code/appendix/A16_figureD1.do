* =============================================================================
* A16_figureD1.do
* Figure D1  Cox-adjusted survival of catering firms
* Cox model of Table 6, column 2 (baseline hazard stratified by mosque), with
* the covariates centered at their sample means. Survival curves are directly
* adjusted over the mosque strata: S_g(t) = sum_s w_s S0_s(t)^exp(x_g'b), with
* w_s the share of firms in stratum s.
* Data: exit_survival.dta
* =============================================================================

use "$DATA/exit_survival.dta", clear
gen double t1 = _t
gen double t0 = _t0
gen byte   d1 = _d
drop _st _d _t _t0
stset t1, id(firm_id) time0(t0) failure(d1==1)
foreach v in near500 nl15 pop15 subway15 dist_km n_all_2000m {
    quietly summarize `v'
    gen double c_`v' = `v' - r(mean)
}
stcox RxP RxPxH halal c_near500 c_nl15 c_pop15 c_subway15 c_dist_km c_n_all_2000m, strata(mid) vce(cluster mid)
local bR = _b[RxP]
local bRH = _b[RxPxH]
local bH = _b[halal]
predict double S0, basesurv
bysort firm_id: gen byte _f = _n==1
preserve
keep if _f
collapse (count) nfirms = firm_id, by(mid)
quietly summarize nfirms
gen double w = nfirms/r(sum)
keep mid w
tempfile W
save `W'
restore
keep mid _t S0
bysort mid _t: keep if _n==1
* step function of each stratum on a common grid of ages (0-15 years)
tempfile B
save `B'
clear
set obs 301
gen double years = (_n-1)*15/300
gen double _t = years*365.25
gen byte grid = 1
tempfile G
save `G'
use `W', clear
cross using `G'
append using `B'
* at equal ages the stratum's survival at that age applies (B rows first)
replace grid = 0 if missing(grid)
sort mid _t grid
by mid: replace S0 = S0[_n-1] if missing(S0) & _n>1
replace S0 = 1 if missing(S0)
keep if grid==1
foreach g in "0 0" "0 1" "1 0" "1 1" {
    local h : word 1 of `g'
    local r : word 2 of `g'
    local xb = `bR'*`r' + `bH'*`h' + `bRH'*`r'*`h'
    gen double s_h`h'_r`r' = w*S0^exp(`xb')
}
collapse (sum) s_h0_r0 s_h0_r1 s_h1_r0 s_h1_r1, by(years)
export delimited using "$OUT_A/figures/figureD1_survival_curves.csv", replace
local hr0 : di %4.2f exp(`bR')
local hr1 : di %4.2f exp(`bR'+`bRH')
twoway (line s_h0_r0 years, lpattern(dash) lcolor("42 120 214") lwidth(medthick)) ///
       (line s_h0_r1 years, lcolor("235 104 52") lwidth(medthick)), ///
       ylabel(0(0.2)1) yscale(range(0 1.02)) xtitle("Firm age (years)") ytitle("Survival probability") ///
       title("(a) Non-halal firms", size(medium)) note("Hazard ratio, exposed vs. not exposed: `hr0'") ///
       legend(off) graphregion(color(white)) name(s0, replace)
twoway (line s_h1_r0 years, lpattern(dash) lcolor("42 120 214") lwidth(medthick)) ///
       (line s_h1_r1 years, lcolor("235 104 52") lwidth(medthick)), ///
       ylabel(0(0.2)1) yscale(range(0 1.02)) xtitle("Firm age (years)") ytitle("") ///
       title("(b) Halal firms", size(medium)) note("Hazard ratio, exposed vs. not exposed: `hr1'") ///
       legend(order(1 "Not exposed" 2 "Renovated mosque, after renovation") ring(0) position(7) cols(1)) ///
       graphregion(color(white)) name(s1, replace)
graph combine s0 s1, cols(2) graphregion(color(white)) xsize(10.5) ysize(4.3)
graph export "$OUT_A/figures/figureD1_survival_curves.pdf", replace
