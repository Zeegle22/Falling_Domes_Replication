* =============================================================================
* A09_tableC9.do
* Table C9  Stores without a religious clientele (pharmacies, hardware stores)
* Same specifications as Table 4.
* Data: cell_panel, mosque_design, mosque_panel, placebo_cell, placebo_mosque
* =============================================================================

capture postclose EST
postfile EST str24 tag double b se nunits mean using "$TEMP/tableC9.dta", replace

capture program drop c9_cs
program define c9_cs
    args tag y unit
    local cl "cluster(mid)"
    if "`unit'"=="mid" local cl ""
    csdid `y' $X, ivar(`unit') time(Year) gvar(gvar) method(dripw) long2 `cl'
    cs_att
    local b = r(b)
    local se = r(se)
    quietly summarize `y'
    local mn = r(mean)
    tempvar t
    quietly egen byte `t' = tag(`unit')
    quietly count if `t'
    post EST ("`tag'") (`b') (`se') (r(N)) (`mn')
end
capture program drop c9_bjs
program define c9_bjs
    args tag y unit
    did_imputation `y' `unit' Year Ei, fe(`unit' Year) cluster(mid) autosample
    local b = _b[tau]
    local se = _se[tau]
    quietly summarize `y'
    post EST ("`tag'") (`b') (`se') (.) (r(mean))
end
capture program drop c9_ppml
program define c9_ppml
    args tag y unit
    capture drop gt
    quietly egen gt = group(gvar Year) if gvar>0 & Year>=gvar
    quietly replace gt = 0 if missing(gt)
    ppmlhdfe `y' i.gt, absorb(`unit' Year) vce(cluster mid)
    quietly levelsof gt if e(sample) & gt>0, local(L)
    quietly count if e(sample) & gt>0
    local NT = r(N)
    local ex ""
    foreach k of local L {
        quietly count if e(sample) & gt==`k'
        local w = r(N)/`NT'
        local ex "`ex' + `w'*_b[`k'.gt]"
    }
    quietly lincom 0 `ex'
    post EST ("`tag'") (r(estimate)) (r(se)) (.) (.)
end

* ---------------- mosque level ----------------
use "$DATA/mosque_panel.dta", clear
keep if R==2000
gen byte fall = (Mosque_Status=="Falling")
gen int gvar = 0
replace gvar = Renov_Year if fall & !missing(Renov_Year)
drop if fall & (gvar>2022 | gvar<2018)
drop if !fall & clean4==0
merge 1:1 Mosque_ID Year using "$DATA/placebo_mosque.dta", keep(master match) nogen
foreach v in Count_Pharm Count_HW {
    replace `v' = 0 if missing(`v')
}
egen long mid = group(Mosque_ID)
gen Ei = gvar if gvar>0
foreach y in Count_Pharm Count_HW {
    local s = substr("`y'", 7, 4)
    gen double ln_`y' = ln(1+`y')
    c9_cs   M_all_`s' `y' mid
    c9_cs   M_ln_`s' ln_`y' mid
    c9_bjs  M_bjs_`s' `y' mid
    c9_bjs  M_bjl_`s' ln_`y' mid
    c9_ppml M_ppml_`s' `y' mid
}
quietly egen byte _mt = tag(mid)
quietly count if _mt
post EST ("M_n") (.) (.) (r(N)) (.)

* ---------------- cell level ----------------
nbhd_sample cell
merge 1:1 Grid_ID Year using "$DATA/placebo_cell.dta", keep(master match) nogen
foreach v in Count_Pharm Count_HW {
    replace `v' = 0 if missing(`v')
}
egen long gid = group(Grid_ID)
egen long mid = group(Mosque_ID)
gen Ei = gvar if gvar>0
foreach y in Count_Pharm Count_HW {
    local s = substr("`y'", 7, 4)
    gen double ln_`y' = ln(1+`y')
    c9_cs  C_all_`s' `y' gid
    c9_cs  C_ln_`s' ln_`y' gid
    c9_bjs C_bjs_`s' `y' gid
    c9_bjs C_bjl_`s' ln_`y' gid
}
keep if Total_Dining>0
foreach y in Count_Pharm Count_HW {
    local s = substr("`y'", 7, 4)
    c9_cs C_nz_`s' `y' gid
    c9_cs C_nzl_`s' ln_`y' gid
}
postclose EST

* ---------------- Table C9 ----------------
use "$TEMP/tableC9.dta", clear
capture program drop c9g
program define c9g, rclass
    args tag
    foreach v in b se nunits mean {
        quietly summarize `v' if tag=="`tag'"
        return scalar `v' = r(mean)
    }
end
rt_open tableC9
local PA "(a) Cell level"
local PB "(b) Mosque level"
foreach r in "Callaway-Sant'Anna, all cells|C_all_Phar C_ln_Phar C_all_HW C_ln_HW" ///
             "Callaway-Sant'Anna, cell-years with restaurants|C_nz_Phar C_nzl_Phar C_nz_HW C_nzl_HW" ///
             "Imputation estimator, cell and year FE|C_bjs_Phar C_bjl_Phar C_bjs_HW C_bjl_HW" {
    tokenize "`r'", parse("|")
    local lab "`1'"
    local tags "`3'"
    local k = 0
    foreach t of local tags {
        local k = `k' + 1
        c9g `t'
        rt_b "`PA'" "`lab'" `k' `r(b)' `r(se)' "%9.4f"
    }
}
local k = 0
foreach t in C_all_Phar C_ln_Phar C_all_HW C_ln_HW {
    local k = `k' + 1
    c9g `t'
    rt_v "`PA'" "Dep. var. mean" `k' `r(mean)' "%9.3f"
}
c9g C_all_Phar
rt_v "`PA'" "Number of cells" 1 `r(nunits)' "%12.0fc"
foreach r in "Callaway-Sant'Anna|M_all_Phar M_ln_Phar M_all_HW M_ln_HW" ///
             "Imputation estimator, mosque and year FE|M_bjs_Phar M_bjl_Phar M_bjs_HW M_bjl_HW" ///
             "Poisson, cohort-by-year effects|M_ppml_Phar - M_ppml_HW -" {
    tokenize "`r'", parse("|")
    local lab "`1'"
    local tags "`3'"
    local k = 0
    foreach t of local tags {
        local k = `k' + 1
        if "`t'"=="-" continue
        c9g `t'
        rt_b "`PB'" "`lab'" `k' `r(b)' `r(se)' "%9.3f"
    }
}
local k = 0
foreach t in M_all_Phar M_ln_Phar M_all_HW M_ln_HW {
    local k = `k' + 1
    c9g `t'
    local f = cond(mod(`k',2)==1, "%9.2f", "%9.3f")
    rt_v "`PB'" "Dep. var. mean" `k' `r(mean)' "`f'"
}
c9g M_n
rt_v "`PB'" "Number of mosques" 1 `r(nunits)' "%12.0fc"
rt_close "$OUT_A"
