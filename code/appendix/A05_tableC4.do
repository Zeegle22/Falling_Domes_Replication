* =============================================================================
* A05_tableC4.do
* Table C4  Standard errors clustered at coarser levels
* Networks link mosques lying within 4 km of one another (mosque_design:
* cluster); mosques without a network number form their own cluster.
* Data: cell_panel, mosque_design, mosque_panel
* =============================================================================

capture postclose EST
postfile EST str24 tag double b se ncl using "$TEMP/tableC4.dta", replace

* ---------------- cell level ----------------
nbhd_sample cell
egen long gid = group(Grid_ID)
egen long mid = group(Mosque_ID)
egen long nid = group(cluster)
quietly summarize nid
replace nid = r(max) + mid if missing(nid)
egen long cid = group(City)
gen double SH = 100*Whole_Isolation_Index
foreach y in Count_Halal SH {
    foreach c in mid nid cid {
        csdid `y' $X, ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(`c')
        cs_att
        local b = r(b)
        local s = r(se)
        quietly egen byte _t = tag(`c')
        quietly count if _t
        post EST ("C_`c'_`=substr("`y'",1,2)'") (`b') (`s') (r(N))
        drop _t
    }
}

* ---------------- mosque level ----------------
use "$DATA/mosque_panel.dta", clear
keep if R==2000
gen byte fall = (Mosque_Status=="Falling")
gen int gvar = 0
replace gvar = Renov_Year if fall & !missing(Renov_Year)
drop if fall & (gvar>2022 | gvar<2018)
drop if !fall & clean4==0
egen long mid = group(Mosque_ID)
egen long cid = group(City)
egen long nid = group(cluster)
quietly summarize nid
replace nid = r(max) + mid if missing(nid)
gen double SH = 100*Whole_Isolation_Index
foreach y in Count_Halal SH {
    local xs = cond("`y'"=="Count_Halal", "$X Total_Dining", "$X")
    foreach c in mid nid cid {
        local cl = cond("`c'"=="mid", "", "cluster(`c')")
        csdid `y' `xs', ivar(mid) time(Year) gvar(gvar) method(dripw) long2 `cl'
        cs_att
        local b = r(b)
        local s = r(se)
        quietly egen byte _t = tag(`c')
        quietly count if _t
        post EST ("M_`c'_`=substr("`y'",1,2)'") (`b') (`s') (r(N))
        drop _t
    }
}
postclose EST

use "$TEMP/tableC4.dta", clear
rt_open tableC4
foreach r in "mid|Clustered by mosque" "nid|Clustered by 4 km network of mosques" "cid|Clustered by city" {
    tokenize "`r'", parse("|")
    local k = 0
    foreach t in C_`1'_Co C_`1'_SH M_`1'_Co M_`1'_SH {
        local k = `k' + 1
        quietly summarize b if tag=="`t'"
        local b = r(mean)
        quietly summarize se if tag=="`t'"
        local f = cond(`k'==1, "%9.4f", cond(`k'==3, "%9.3f", "%9.2f"))
        rt_b "" "`3'" `k' `b' `r(mean)' "`f'"
    }
}
foreach c in nid cid {
    quietly summarize ncl if tag=="C_`c'_Co"
    rt_v "" "Number of clusters, cell level (`c')" 1 `=r(mean)' "%9.0f"
    quietly summarize ncl if tag=="M_`c'_Co"
    rt_v "" "Number of clusters, mosque level (`c')" 3 `=r(mean)' "%9.0f"
}
rt_close "$OUT_A"
