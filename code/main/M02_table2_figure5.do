* =============================================================================
* M02_table2_figure5.do
* Table 2  Mosque renovation and halal restaurants
* Figure 5 (event-study coefficients saved here, plotted in M03_figure5.do)
* Data: cell_panel.dta, mosque_design.dta
* =============================================================================

* Columns: c1 count, all units | c2 count, weighted by 2015-17 restaurants
*          c3 count, units with restaurants | c4-c6 halal share, same samples
capture program drop t2_prep
program define t2_prep
    args level col
    local oc = cond(inlist("`col'","c1","c2","c3"),"ct","sh")
    local wt = cond(inlist("`col'","c2","c5"),"base","none")
    local sp = cond(inlist("`col'","c3","c6"),"pos","all")
    nbhd_sample `level'
    if "`sp'"=="pos" quietly keep if Total_Dining>0
    if "`wt'"=="base" quietly drop if missing(wbase) | wbase<=0
    quietly egen long mid = group(Mosque_ID)
    quietly egen long cid = group(City)
    if "`level'"=="cell" quietly egen long gid = group(Grid_ID)
    if "`oc'"=="ct" global Y Count_Halal
    if "`oc'"=="sh" & "`sp'"=="pos" global Y Isolation_Index
    if "`oc'"=="sh" & "`sp'"!="pos" global Y Whole_Isolation_Index
    global XC $X
    if "`oc'"=="ct" global XC $X Total_Dining
    global WEXP ""
    global WAW ""
    if "`wt'"=="base" {
        global WEXP "[iw=wbase]"
        global WAW "[aw=wbase]"
    }
    quietly egen byte _mt = tag(mid)
    quietly count if _mt
    global NM = r(N)
    if "`level'"=="cell" {
        quietly egen byte _gt = tag(gid)
        quietly count if _gt
        global NU = r(N)
    }
    else global NU = $NM
    quietly summarize $Y
    global DVM = r(mean)
    quietly summarize $Y if fall & Year<gvar
    global PRM = r(mean)
end

* Results are collected in one file: tag, estimator, b, se, units, mosques, means
capture postclose EST
postfile EST str24 tag str8 est double b se nunits nmosq nobs dvm prm r2 ///
    using "$TEMP/table2_estimates.dta", replace

capture program drop t2_cs
program define t2_cs
    args panel level col
    t2_prep `level' `col'
    if "`level'"=="cell" csdid $Y $XC $WEXP, ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
    else csdid $Y $XC $WEXP, ivar(mid) time(Year) gvar(gvar) method(dripw) long2
    estimates store m
    estat simple, estore(s)
    estimates restore s
    post EST ("`panel'_`col'") ("cs") (_b[ATT]) (_se[ATT]) ($NU) ($NM) (_N) ($DVM) ($PRM) (.)
    * event-study coefficients (Figure 5 uses columns 3 and 6)
    estimates restore m
    estat event, estore(e)
    estimates restore e
    matrix bb = e(b)
    matrix VV = e(V)
    local nm : colnames bb
    preserve
    clear
    local k : word count `nm'
    quietly set obs `k'
    gen str12 term = ""
    gen double b = .
    gen double se = .
    forvalues j = 1/`k' {
        quietly replace term = "`: word `j' of `nm''" in `j'
        quietly replace b = bb[1,`j'] in `j'
        quietly replace se = sqrt(VV[`j',`j']) in `j'
    }
    save "$TEMP/es_`panel'_`col'.dta", replace
    restore
end

capture program drop t2_bjs
program define t2_bjs
    args panel level col
    t2_prep `level' `col'
    quietly gen Ei = gvar if gvar>0
    local U = cond("`level'"=="cell","gid","mid")
    did_imputation $Y `U' Year Ei $WAW, fe(`U' Year) cluster(mid) autosample
    post EST ("`panel'_`col'") ("bjs") (_b[tau]) (_se[tau]) ($NU) ($NM) (e(N)) ($DVM) ($PRM) (.)
end

* Panel (e): near (0-500 m) versus far (1-2 km) cells, renovated versus control;
* cell, mosque, year, near and city x year fixed effects
capture program drop t2_ddd
program define t2_ddd
    args col
    t2_prep cell `col'
    quietly keep if Dist_to_Nearest<=500 | (Dist_to_Nearest>1000 & Dist_to_Nearest<=2000)
    quietly gen byte near = (Dist_to_Nearest<=500)
    quietly gen byte post = (gvar>0 & Year>=gvar)
    quietly gen byte np = near*post
    quietly egen byte _gt2 = tag(gid)
    quietly count if _gt2
    local NU = r(N)
    quietly egen byte _mt2 = tag(mid)
    quietly count if _mt2
    local NM = r(N)
    quietly summarize $Y
    local dvm = r(mean)
    quietly gen double lwb = ln(1+wbase)
    local XE : subinstr global XC "Total_Dining" "", all
    reghdfe $Y np post `XE' $WAW, absorb(gid mid Year near cid#Year c.lwb#i.Year) vce(cluster mid)
    post EST ("E_`col'") ("ddd") (_b[np]) (_se[np]) (`NU') (`NM') (e(N)) (`dvm') (.) (e(r2_a))
end

foreach c in c1 c2 c3 c4 c5 c6 {
    t2_cs A mosque `c'
}
foreach c in c1 c2 c3 c4 c5 c6 {
    t2_bjs B mosque `c'
}
foreach c in c1 c2 c3 c4 c5 c6 {
    t2_cs C cell `c'
}
foreach c in c1 c2 c3 c4 c5 c6 {
    t2_bjs D cell `c'
}
foreach c in c1 c2 c3 c4 c5 c6 {
    t2_ddd `c'
}
postclose EST

* ---------------- Table 2 ----------------
use "$TEMP/table2_estimates.dta", clear
gen int col = real(substr(tag, -1, 1))
gen str1 pan = substr(tag, 1, 1)
* shares are reported in percentage points
foreach v in b se dvm prm {
    replace `v' = 100*`v' if col>=4
}
rt_open table2
local PA "(a) Callaway-Sant'Anna DID, mosque level"
local PB "(b) Imputation estimator DID, mosque level"
local PC "(c) Callaway-Sant'Anna DID, cell level"
local PD "(d) Imputation estimator DID, cell level"
local PE "(e) Triple difference, cell level"
foreach p in A B C D E {
    forvalues c = 1/6 {
        quietly summarize b if pan=="`p'" & col==`c'
        local b = r(mean)
        quietly summarize se if pan=="`p'" & col==`c'
        local s = r(mean)
        local f = cond(`c'<=3, cond(inlist("`p'","A","B"),"%9.3f","%9.4f"), "%9.2f")
        local lab = cond("`p'"=="E","Renovation x Post x Near","Renovation x Post")
        rt_b "`P`p''" "`lab'" `c' `b' `s' `f'
    }
    if inlist("`p'","B","D","E") {
        local L = cond("`p'"=="B","A",cond("`p'"=="D","C","E"))
        forvalues c = 1/6 {
            quietly summarize nunits if pan=="`L'" & col==`c'
            if "`p'"!="B" rt_v "`P`p''" "Number of cells" `c' r(mean) "%12.0fc"
            quietly summarize nmosq if pan=="`L'" & col==`c'
            rt_v "`P`p''" "Number of mosques" `c' r(mean) "%12.0fc"
            if "`p'"=="E" {
                quietly summarize nobs if pan=="E" & col==`c'
                rt_v "`P`p''" "Cell-years" `c' r(mean) "%12.0fc"
            }
            local f = cond(`c'<=3, cond("`p'"=="B","%9.3f","%9.3f"), "%9.2f")
            quietly summarize dvm if pan=="`L'" & col==`c'
            rt_v "`P`p''" "Dep. var. mean" `c' r(mean) "`f'"
            if "`p'"!="E" {
                quietly summarize prm if pan=="`L'" & col==`c'
                rt_v "`P`p''" "Pre-renovation mean, renovated" `c' r(mean) "`f'"
            }
            else {
                quietly summarize r2 if pan=="E" & col==`c'
                rt_v "`P`p''" "Adjusted R2" `c' r(mean) "%9.3f"
            }
        }
    }
}
rt_close "$OUT_M"
