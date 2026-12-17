* =============================================================================
* A07_tableC7.do
* Table C7  Placebo outcomes and measurement checks
* (a) control variables (and all restaurants) as outcomes
* (b) the main outcomes on the single point-of-interest vintage, 2018-2022
* (c) the density-weighted specifications on that vintage, with the average
*     pre-renovation event-study coefficient
* Data: cell_panel, mosque_design, frozen_cohort
* =============================================================================

capture postclose EST
postfile EST str24 tag double b se pb ps mean using "$TEMP/tableC7.dta", replace

capture program drop c7_post
program define c7_post
    args tag y
    estimates store _c7m
    quietly estat simple, estore(_c7s)
    estimates restore _c7s
    local b = _b[ATT]
    local se = _se[ATT]
    estimates restore _c7m
    quietly estat event, estore(_c7e)
    estimates restore _c7e
    local pb = _b[Pre_avg]
    local ps = _se[Pre_avg]
    quietly summarize `y'
    post EST ("`tag'") (`b') (`se') (`pb') (`ps') (r(mean))
end

* ---------------- (a) control variables as outcomes ----------------
foreach level in mosque cell {
    use "$DATA/cell_panel.dta", clear
    quietly merge m:1 Mosque_ID using "$DATA/mosque_design.dta", keep(master match) nogen
    quietly keep if Dist_to_Nearest<=2000
    quietly gen byte fall = (Mosque_Status=="Falling")
    quietly gen int gvar = 0
    quietly replace gvar = Renov_Year if fall & !missing(Renov_Year)
    quietly drop if fall & (gvar>2022 | gvar<2018)
    quietly drop if !fall & clean4==0
    if "`level'"=="mosque" {
        quietly collapse (sum) Count_Halal Total_Dining (mean) night_light pop_density ///
            (max) subway_500m (first) City gvar, by(Mosque_ID Year)
        quietly egen long gid = group(Mosque_ID)
        quietly gen long mid = gid
    }
    else {
        quietly egen long gid = group(Grid_ID)
        quietly egen long mid = group(Mosque_ID)
    }
    tempfile S
    quietly save `S'
    local outs pop_density night_light subway_500m
    if "`level'"=="mosque" local outs `outs' Total_Dining
    foreach y of local outs {
        use `S', clear
        local xb ""
        foreach v in night_light pop_density subway_500m {
            if "`y'"!="`v'" local xb `xb' `v'
        }
        csdid `y' `xb', ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
        c7_post `=substr("`level'",1,1)'_`y' `y'
    }
}
* all restaurants, cell level (baseline covariates)
mksample withzero ct disk 2000 clean4
csdid Total_Dining $X, ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
c7_post c_Total_Dining Total_Dining

* ---------------- (b) single vintage, 2018-2022 ----------------
foreach oc in ct shw shn {
    * cell level
    use "$DATA/cell_panel.dta", clear
    quietly merge m:1 Mosque_ID using "$DATA/mosque_design.dta", keep(master match) nogen
    if "`oc'"=="shn" quietly keep if Total_Dining>0
    quietly keep if Year>=2018
    quietly gen byte fall = (Mosque_Status=="Falling")
    quietly keep if Dist_to_Nearest<=2000
    quietly gen int gvar = 0
    quietly replace gvar = Renov_Year if fall & !missing(Renov_Year)
    quietly drop if fall & (gvar>2022 | gvar<2018)
    quietly drop if !fall & clean4==0
    quietly egen long gid = group(Grid_ID)
    quietly egen long mid = group(Mosque_ID)
    local y = cond("`oc'"=="ct","Count_Halal",cond("`oc'"=="shw","Whole_Isolation_Index","Isolation_Index"))
    csdid `y' $X, ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
    c7_post VA_`oc' `y'
    * mosque level
    use "$DATA/cell_panel.dta", clear
    quietly keep if Dist_to_Nearest<=2000
    quietly collapse (sum) Count_Halal Total_Dining (mean) night_light pop_density (max) subway_500m ///
        (first) Mosque_Status Renov_Year Province City, by(Mosque_ID Year)
    quietly merge m:1 Mosque_ID using "$DATA/mosque_design.dta", keep(master match) nogen
    quietly gen double Isolation_Index = Count_Halal/Total_Dining if Total_Dining>0
    quietly gen double Whole_Isolation_Index = cond(Total_Dining>0, Count_Halal/Total_Dining, 0)
    if "`oc'"=="shn" quietly keep if Total_Dining>0
    quietly keep if Year>=2018
    quietly gen byte fall = (Mosque_Status=="Falling")
    quietly gen int gvar = 0
    quietly replace gvar = Renov_Year if fall & !missing(Renov_Year)
    quietly drop if fall & (gvar>2022 | gvar<2018)
    quietly drop if !fall & clean4==0
    quietly egen long mid = group(Mosque_ID)
    csdid `y' $X, ivar(mid) time(Year) gvar(gvar) method(dripw) long2
    c7_post VD_`oc' `y'
}

* ---------------- (c) single vintage, weighted by 2015-2017 restaurants ----------------
foreach oc in ct shw {
    foreach level in mosque cell {
        use "$DATA/cell_panel.dta", clear
        quietly merge m:1 Mosque_ID using "$DATA/mosque_design.dta", keep(master match) nogen
        quietly keep if Dist_to_Nearest<=2000
        quietly gen double _t17 = Total_Dining if Year<=2017
        if "`level'"=="mosque" {
            quietly collapse (sum) Count_Halal Total_Dining (mean) night_light pop_density _t17 ///
                (max) subway_500m (first) Mosque_Status Renov_Year City clean4, by(Mosque_ID Year)
            quietly bysort Mosque_ID: egen double wbase = mean(_t17)
            quietly egen long gid = group(Mosque_ID)
            quietly gen long mid = gid
        }
        else {
            quietly bysort Grid_ID: egen double wbase = mean(_t17)
            quietly egen long gid = group(Grid_ID)
            quietly egen long mid = group(Mosque_ID)
        }
        quietly gen byte fall = (Mosque_Status=="Falling")
        quietly gen int gvar = 0
        quietly replace gvar = Renov_Year if fall & !missing(Renov_Year)
        quietly drop if fall & (gvar>2022 | gvar<2018)
        quietly drop if !fall & clean4==0
        quietly keep if Year>=2018
        quietly drop if missing(wbase) | wbase<=0
        quietly gen double shw = cond(Total_Dining>0, Count_Halal/Total_Dining, 0)
        local y = cond("`oc'"=="ct", "Count_Halal", "shw")
        csdid `y' $X [iw=wbase], ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
        c7_post WV`=upper(substr("`level'",1,1))'_`oc' `y'
    }
}
postclose EST

* ---------------- Table C7 ----------------
use "$TEMP/tableC7.dta", clear
capture program drop c7g
program define c7g, rclass
    args tag
    foreach v in b se pb ps mean {
        quietly summarize `v' if tag=="`tag'"
        return scalar `v' = r(mean)
    }
end
rt_open tableC7
local PA "(a) Control variables as outcomes"
local PB "(b) Single POI vintage, 2018-2022"
local PC "(c) Single vintage, weighted by pre-policy restaurant density"
foreach r in "pop_density|Population intensity|%9.3f" "night_light|Night-light intensity|%9.3f" ///
             "subway_500m|Subway station within 500 m|%9.4f" "Total_Dining|Total restaurants|%9.3f" {
    tokenize "`r'", parse("|")
    c7g m_`1'
    rt_b "`PA'" "`3'" 1 `r(b)' `r(se)' "`5'"
    rt_v "`PA'" "`3'" 2 `r(mean)' "%9.3f"
    c7g c_`1'
    rt_b "`PA'" "`3'" 3 `r(b)' `r(se)' "`5'"
    rt_v "`PA'" "`3'" 4 `r(mean)' "%9.3f"
}
foreach r in "ct|Halal count" "shw|Halal share, all cells" "shn|Halal share, cells with restaurants" {
    tokenize "`r'", parse("|")
    c7g VD_`1'
    rt_b "`PB'" "`3'" 1 `r(b)' `r(se)' "%9.4f"
    rt_v "`PB'" "`3'" 2 `r(mean)' "%9.3f"
    c7g VA_`1'
    rt_b "`PB'" "`3'" 3 `r(b)' `r(se)' "%9.4f"
    rt_v "`PB'" "`3'" 4 `r(mean)' "%9.3f"
}
foreach r in "ct|Halal count" "shw|Halal share, all cells" {
    tokenize "`r'", parse("|")
    c7g WVM_`1'
    rt_b "`PC'" "`3'" 1 `r(b)' `r(se)' "%9.4f"
    rt_b "`PC'" "  pre-renovation average (`3')" 1 `r(pb)' `r(ps)' "%9.4f"
    c7g WVC_`1'
    rt_b "`PC'" "`3'" 3 `r(b)' `r(se)' "%9.4f"
    rt_b "`PC'" "  pre-renovation average (`3')" 3 `r(pb)' `r(ps)' "%9.4f"
}
rt_close "$OUT_A"
