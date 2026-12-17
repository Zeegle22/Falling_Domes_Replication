* =============================================================================
* A06_tableC5.do
* Table C5  Randomization inference
* Panel (a): the observed vector of renovation years is assigned at random to
*            1,088 of the 1,440 mosques (scheme B).
* Panel (b): renovated mosques only; renovation years permuted among them
*            (scheme C).
* The 500 random assignments of each scheme are those of the paper and are read
* from ri_assign.dta. Each draw re-estimates the mosque-level Callaway-Sant'Anna
* effect on the halal count (with the base-period number of restaurants as an
* additional covariate) and on the halal share.
* Running time: about one hour.
* Data: cell_panel, mosque_design, ri_assign
* =============================================================================

global XCT $X Total_Dining
global XSH $X

capture program drop riest
program define riest, rclass
    quietly csdid Count_Halal $XCT, ivar(mid) time(Year) gvar(gvar) method(dripw) long2
    quietly estat simple, estore(es1)
    quietly estimates restore es1
    return scalar bct = _b[ATT]
    return scalar sct = _se[ATT]
    quietly csdid Whole_Isolation_Index $XSH, ivar(mid) time(Year) gvar(gvar) method(dripw) long2
    quietly estat simple, estore(es2)
    quietly estimates restore es2
    return scalar bsh = _b[ATT]
    return scalar ssh = _se[ATT]
end

* mosque-level panel of the estimating sample
nbhd_sample mosque
keep Mosque_ID Year Count_Halal Total_Dining Whole_Isolation_Index $X fall gvar
egen long mid = group(Mosque_ID)
tempfile RIP
save `RIP'

capture postclose RI
postfile RI str1 scheme int draw double bct bsh sct ssh using "$TEMP/ri_draws.dta", replace
* actual estimates
use `RIP', clear
riest
post RI ("B") (0) (r(bct)) (r(bsh)) (r(sct)) (r(ssh))
keep if fall==1
riest
post RI ("C") (0) (r(bct)) (r(bsh)) (r(sct)) (r(ssh))

foreach S in B C {
    forvalues d = 1/500 {
        use "$DATA/ri_assign.dta", clear
        quietly keep if scheme=="`S'" & draw==`d'
        keep Mosque_ID gvar_draw
        tempfile A
        quietly save `A'
        use `RIP', clear
        if "`S'"=="C" quietly keep if fall==1
        quietly merge m:1 Mosque_ID using `A', keep(master match) nogen
        quietly replace gvar = gvar_draw
        local bct = .
        local bsh = .
        capture riest
        * retry once if the estimation stopped (e.g. a transient memory error)
        if _rc capture riest
        if !_rc {
            local bct = r(bct)
            local bsh = r(bsh)
        }
        post RI ("`S'") (`d') (`bct') (`bsh') (.) (.)
        if mod(`d', 50)==0 di as txt "  scheme `S': draw `d' " c(current_time)
    }
}
postclose RI

use "$TEMP/ri_draws.dta", clear
export delimited using "$OUT_A/tables/tableC5_draws.csv", replace
rt_open tableC5
foreach S in B C {
    local P = cond("`S'"=="B", "(a) Which mosques were renovated, drawn at random", ///
                   "(b) Renovation years permuted among renovated mosques, no controls")
    local k = 0
    foreach v in ct sh {
        local k = `k' + 1
        local sc = cond("`v'"=="sh", 100, 1)
        local f  = cond("`v'"=="sh", "%9.2f", "%9.3f")
        quietly summarize b`v' if scheme=="`S'" & draw==0
        local a = r(mean)
        quietly summarize s`v' if scheme=="`S'" & draw==0
        rt_b "`P'" "Estimate" `k' `=`sc'*`a'' `=`sc'*r(mean)' "`f'"
        quietly summarize b`v' if scheme=="`S'" & draw>0, detail
        local n = r(N)
        rt_v "`P'" "Placebo mean" `k' `=`sc'*r(mean)' "`f'"
        rt_v "`P'" "Placebo standard deviation" `k' `=`sc'*r(sd)' "`f'"
        rt_v "`P'" "Placebo 5th percentile" `k' `=`sc'*r(p5)' "`f'"
        rt_v "`P'" "Placebo 95th percentile" `k' `=`sc'*r(p95)' "`f'"
        rt_v "`P'" "Placebo minimum" `k' `=`sc'*r(min)' "`f'"
        quietly count if scheme=="`S'" & draw>0 & !missing(b`v') & abs(b`v')>=abs(`a')
        local c = r(N)
        rt_v "`P'" "Draws at least as large in absolute value" `k' `c' "%9.0f"
        rt_v "`P'" "Randomization-inference p-value (share of draws)" `k' `=max(`c',1)/`n'' "%9.3f"
        rt_v "`P'" "Number of draws" `k' `n' "%9.0f"
    }
}
rt_close "$OUT_A"
