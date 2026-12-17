* =============================================================================
* A04_tableC3_figureC1.do
* Table C3   Alternative control groups, radii, and fixed effects
* Figure C1  Sensitivity of the estimate to the design choices
* Data: cell_panel, mosque_design, mosque_panel, bjs_keep_nonzero
* =============================================================================

* ---------------- panel (a): cell level, Callaway-Sant'Anna ----------------
* id | design | radius | control filter | comparison group
local specs `" "N1 disk 2000 clean4 never" "N2 disk 2000 clean4 notyet" "N3 fallonly 2000 clean4 notyet" "N4 disk 2000 all never" "N5 disk 2000 clean2 never" "N6 disk 2000 clean6 never" "N7 disk 1000 clean4 never" "N8 disk 1500 clean4 never" "N9 cluster 2000 clean4 never" "'
foreach s of local specs {
    local id : word 1 of `s'
    local ds : word 2 of `s'
    local rd : word 3 of `s'
    local dm : word 4 of `s'
    local cg : word 5 of `s'
    spec_cs `id'_ct_withzero withzero ct `ds' `rd' `dm' `cg'
    spec_cs `id'_sh_withzero withzero sh `ds' `rd' `dm' `cg'
    spec_cs `id'_sh_nonzero  nonzero  sh `ds' `rd' `dm' `cg'
}

* ---------------- panel (b): mosque level (neighborhood totals within the radius) ----------------
capture postclose EST
postfile EST str24 tag double b se using "$TEMP/tableC3_more.dta", replace
foreach r in "M1 2000" "M2 1000" "M3 1500" {
    local id : word 1 of `r'
    local rd : word 2 of `r'
    foreach oc in "ct withzero" "sh withzero" "sh nonzero" {
        local o : word 1 of `oc'
        local smp : word 2 of `oc'
        use "$DATA/mosque_panel.dta", clear
        quietly keep if R==`rd'
        if "`smp'"=="nonzero" quietly keep if Total_Dining>0
        quietly gen byte fall = (Mosque_Status=="Falling")
        quietly gen int gvar = 0
        quietly replace gvar = Renov_Year if fall & !missing(Renov_Year)
        quietly drop if fall & (gvar>2022 | gvar<2018)
        quietly drop if !fall & clean4==0
        quietly egen long mid = group(Mosque_ID)
        local y Count_Halal
        if "`o'"=="sh" & "`smp'"=="nonzero" local y Isolation_Index
        if "`o'"=="sh" & "`smp'"=="withzero" local y Whole_Isolation_Index
        csdid `y' $X, ivar(mid) time(Year) gvar(gvar) method(dripw) long2
        cs_att
        post EST ("`id'_`o'_`smp'") (r(b)) (r(se))
    }
}

* ---------------- panel (c): fixed-effects ladder, cell level ----------------
foreach oc in "ct withzero" "sh withzero" "sh nonzero" {
    local o : word 1 of `oc'
    local smp : word 2 of `oc'
    foreach fe in y p {
        mksample `smp' `o' disk 2000 clean4
        quietly egen long pid = group(Province)
        quietly gen Ei = gvar if gvar>0
        quietly gen byte D = (gvar>0 & Year>=gvar)
        if "`fe'"=="y" local F gid Year
        if "`fe'"=="p" local F gid pid#Year
        reghdfe $Y D, absorb(`F') vce(cluster mid)
        post EST ("TW`fe'_`o'_`smp'") (_b[D]) (_se[D])
        * with province x year fixed effects, the imputation sample of cell-years
        * with restaurants keeps the treated observations whose counterfactual
        * can be imputed
        if "`smp'"=="nonzero" & "`fe'"=="p" {
            quietly merge 1:1 Grid_ID Year using "$DATA/bjs_keep_nonzero.dta", keep(master match) nogen
            quietly keep if keep_p==1
        }
        did_imputation $Y gid Year Ei, fe(`F') cluster(mid) autosample
        post EST ("BJ`fe'_`o'_`smp'") (_b[tau]) (_se[tau])
    }
}
postclose EST

* ---------------- Table C3 ----------------
rt_open tableC3
local PA "(a) Cell level"
local PB "(b) Mosque level"
local PC "(c) Fixed-effects ladder, cell level"
foreach r in "N1|Baseline: 2 km disk, clean Dome controls (4 km)" "N2|Add not-yet-renovated mosques as controls" ///
             "N3|Timing only: renovated mosques, no Dome controls" "N4|All Dome mosques as controls (no distance filter)" ///
             "N5|Clean Dome controls, 2 km filter" "N6|Clean Dome controls, 6 km filter" "N7|Radius 1 km" ///
             "N8|Radius 1.5 km" "N9|Overlapping mosques merged into clusters" {
    tokenize "`r'", parse("|")
    local k = 0
    foreach t in ct_withzero sh_withzero sh_nonzero {
        local k = `k' + 1
        spec_cs `1'_`t'
        rt_b "`PA'" "`3'" `k' `r(b)' `r(se)' "%9.4f"
    }
}
use "$TEMP/tableC3_more.dta", clear
foreach r in "M1|Mosque level, 2 km" "M2|Mosque level, 1 km" "M3|Mosque level, 1.5 km" ///
             "BJy|Imputation estimator: year FE only" "BJp|Imputation estimator: province x year FE" ///
             "TWy|Two-way fixed effects: year FE only" "TWp|Two-way fixed effects: province x year FE" {
    tokenize "`r'", parse("|")
    local P = cond(substr("`1'",1,1)=="M", "`PB'", "`PC'")
    local k = 0
    foreach t in ct_withzero sh_withzero sh_nonzero {
        local k = `k' + 1
        quietly summarize b if tag=="`1'_`t'"
        local b = r(mean)
        quietly summarize se if tag=="`1'_`t'"
        rt_b "`P'" "`3'" `k' `b' `r(mean)' "%9.4f"
    }
}
rt_close "$OUT_A"

* ---------------- Figure C1 ----------------
clear
gen str20 tag = ""
gen str60 lab = ""
gen double b = .
gen double se = .
gen str12 outcome = ""
local i = 0
foreach r in "N1|Baseline" "N2|Add not-yet-renovated controls" "N3|Timing only" "N4|All Dome controls" ///
             "N5|Clean controls, 2 km" "N6|Clean controls, 6 km" "N7|Radius 1 km" "N8|Radius 1.5 km" "N9|Clusters" {
    tokenize "`r'", parse("|")
    foreach t in ct_withzero sh_withzero sh_nonzero {
        local i = `i' + 1
        quietly set obs `i'
        spec_cs `1'_`t'
        quietly replace tag = "`1'" in `i'
        quietly replace lab = "`3'" in `i'
        quietly replace b = r(b) in `i'
        quietly replace se = r(se) in `i'
        quietly replace outcome = "`t'" in `i'
    }
}
export delimited using "$OUT_A/figures/figureC1_design_checks.csv", replace
gen pos = -real(substr(tag, 2, 1))
gen lo = b - 1.96*se
gen hi = b + 1.96*se
quietly summarize b if tag=="N1" & outcome=="ct_withzero"
local base1 = r(mean)
local j = 0
foreach t in "ct_withzero|(a) Halal count, all cells" "sh_withzero|(b) Halal share, all cells" "sh_nonzero|(c) Halal share, cells with restaurants" {
    local j = `j' + 1
    tokenize "`t'", parse("|")
    quietly summarize b if tag=="N1" & outcome=="`1'"
    local base = r(mean)
    twoway (rcap lo hi pos if outcome=="`1'", horizontal) (scatter pos b if outcome=="`1'", mcolor(black)), ///
        xline(0, lpattern(dash)) xline(`base', lpattern(dot)) ///
        ylabel(-1 "Baseline" -2 "Not-yet controls" -3 "Timing only" -4 "All Dome" -5 "Clean, 2 km" ///
        -6 "Clean, 6 km" -7 "Radius 1 km" -8 "Radius 1.5 km" -9 "Clusters", angle(0) labsize(small)) ///
        ytitle("") xtitle("ATT") title("`3'", size(medium)) legend(off) graphregion(color(white)) name(c`j', replace)
}
graph combine c1 c2 c3, cols(3) graphregion(color(white)) xsize(13) ysize(5)
graph export "$OUT_A/figures/figureC1_design_checks.pdf", replace
