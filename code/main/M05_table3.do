* =============================================================================
* M05_table3.do
* Table 3  Spillovers to the neighborhoods of unrenovated mosques
* Data: cell_panel, mosque_design
* =============================================================================

* ---------------- panel (a): unrenovated mosques only ----------------
* exposure cl: a renovated mosque in the same 4 km cluster
*          d2: a renovated mosque within 2 km (and in the cluster)
* controls: unrenovated mosques with no renovated mosque within 6 km (clean6)
capture program drop mkspill
program define mkspill
    args oc exp level
    use "$DATA/cell_panel.dta", clear
    quietly merge m:1 Mosque_ID using "$DATA/mosque_design.dta", keep(master match) nogen
    quietly keep if Dist_to_Nearest<=2000
    quietly keep if Mosque_Status=="Dome"
    quietly gen byte expo = 0
    if "`exp'"=="cl" quietly replace expo = 1 if cl_nF>0 & !missing(cl_first)
    if "`exp'"=="d2" quietly replace expo = 1 if nF2>0 & cl_nF>0 & !missing(cl_first)
    quietly keep if expo==1 | clean6==1
    quietly gen int gvar = 0
    quietly replace gvar = cl_first if expo==1
    quietly drop if expo==1 & (gvar>2022 | gvar<2018)
    if "`level'"=="mosque" {
        quietly collapse (sum) Count_Halal Total_Dining (mean) night_light pop_density ///
            (max) subway_500m (first) City gvar expo, by(Mosque_ID Year)
        quietly gen double Isolation_Index = Count_Halal/Total_Dining if Total_Dining>0
        quietly gen double Whole_Isolation_Index = cond(Total_Dining>0, Count_Halal/Total_Dining, 0)
        quietly egen long gid = group(Mosque_ID)
        quietly gen long mid = gid
    }
    else {
        quietly egen long gid = group(Grid_ID)
        quietly egen long mid = group(Mosque_ID)
    }
    if "`oc'"=="shn" quietly keep if Total_Dining>0
    if "`oc'"=="ct"  global Y Count_Halal
    if "`oc'"=="tt"  global Y Total_Dining
    if "`oc'"=="shw" global Y Whole_Isolation_Index
    if "`oc'"=="shn" global Y Isolation_Index
    quietly egen byte _gt = tag(gid)
    quietly count if _gt
    global NU = r(N)
    quietly egen byte _mt = tag(mid)
    quietly count if _mt & expo==1
    global NT = r(N)
    quietly count if _mt & expo==0
    global NC = r(N)
    quietly summarize $Y
    global DVM = r(mean)
end

capture postclose SP
postfile SP str24 tag str4 oc double b se nunits ntreat nctrl dvm using "$TEMP/table3_spill.dta", replace
foreach r in "SP1 cl cell ct shw shn tt" "SP2 d2 cell ct shw shn" "SP3 cl mosque ct shw shn tt" {
    local tag : word 1 of `r'
    local exp : word 2 of `r'
    local lev : word 3 of `r'
    local ocs : list r - tag
    local ocs : list ocs - exp
    local ocs : list ocs - lev
    foreach oc of local ocs {
        mkspill `oc' `exp' `lev'
        csdid $Y $X, ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
        cs_att
        post SP ("`tag'") ("`oc'") (r(b)) (r(se)) ($NU) ($NT) ($NC) ($DVM)
    }
}
postclose SP

* ---------------- panel (b): control filters in the main design ----------------
foreach t in "N4 all disk" "N5 clean2 disk" "N1 clean4 disk" "N6 clean6 disk" "N9 clean4 cluster" {
    local id : word 1 of `t'
    local dm : word 2 of `t'
    local ds : word 3 of `t'
    spec_cs `id'_ct_withzero withzero ct `ds' 2000 `dm' never
    spec_cs `id'_sh_withzero withzero sh `ds' 2000 `dm' never
    spec_cs `id'_sh_nonzero  nonzero  sh `ds' 2000 `dm' never
}
* all restaurants, baseline design
mksample withzero ct disk 2000 clean4
csdid Total_Dining $X, ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
cs_att
local tt_b = r(b)
local tt_se = r(se)

* ---------------- Table 3 ----------------
rt_open table3
local PA "(a) Unrenovated mosques: exposed versus isolated"
local PB "(b) Contamination of the control group in the main design"
use "$TEMP/table3_spill.dta", clear
local cols "ct shw shn tt"
foreach r in "SP1|Cell level: renovated mosque in the same cluster" ///
             "SP2|Cell level: renovated mosque within 2 km" ///
             "SP3|Mosque level: renovated mosque in the same cluster" {
    tokenize "`r'", parse("|")
    local k = 0
    foreach oc of local cols {
        local k = `k' + 1
        quietly count if tag=="`1'" & oc=="`oc'"
        if r(N)==0 continue
        quietly summarize b if tag=="`1'" & oc=="`oc'"
        local b = r(mean)
        quietly summarize se if tag=="`1'" & oc=="`oc'"
        local s = r(mean)
        local sc = cond(inlist("`oc'","shw","shn"), 100, 1)
        local f = cond(inlist("`oc'","shw","shn"), "%9.2f", cond("`1'"=="SP3", cond("`oc'"=="tt","%9.1f","%9.3f"), cond("`oc'"=="tt","%9.3f","%9.4f")))
        rt_b "`PA'" "`3'" `k' `=`b'*`sc'' `=`s'*`sc'' "`f'"
    }
}
local k = 0
foreach oc of local cols {
    local k = `k' + 1
    quietly summarize ntreat if tag=="SP1" & oc=="`oc'"
    rt_v "`PA'" "Exposed mosques" `k' `=r(mean)' "%9.0f"
}
local k = 0
foreach oc of local cols {
    local k = `k' + 1
    quietly summarize nctrl if tag=="SP1" & oc=="`oc'"
    rt_v "`PA'" "Isolated control mosques" `k' `=r(mean)' "%9.0f"
}
local k = 0
foreach oc of local cols {
    local k = `k' + 1
    quietly summarize nunits if tag=="SP1" & oc=="`oc'"
    rt_v "`PA'" "Cells (cell-level rows)" `k' `=r(mean)' "%12.0fc"
}
local k = 0
foreach oc of local cols {
    local k = `k' + 1
    quietly summarize dvm if tag=="SP1" & oc=="`oc'"
    local sc = cond(inlist("`oc'","shw","shn"), 100, 1)
    rt_v "`PA'" "Dep. var. mean (cell level)" `k' `=r(mean)*`sc'' "%9.3f"
}
foreach t in "N4|No distance filter: all unrenovated mosques as controls" ///
             "N5|Controls with no renovated mosque within 2 km" ///
             "N1|Controls with no renovated mosque within 4 km (baseline)" ///
             "N6|Controls with no renovated mosque within 6 km" ///
             "N9|Mosques within 4 km merged into one treated cluster" {
    tokenize "`t'", parse("|")
    spec_cs `1'_ct_withzero
    rt_b "`PB'" "`3'" 1 `=r(b)' `=r(se)' "%9.4f"
    spec_cs `1'_sh_withzero
    rt_b "`PB'" "`3'" 2 `=100*r(b)' `=100*r(se)' "%9.2f"
    spec_cs `1'_sh_nonzero
    rt_b "`PB'" "`3'" 3 `=100*r(b)' `=100*r(se)' "%9.2f"
    if "`1'"=="N1" rt_b "`PB'" "`3'" 4 `tt_b' `tt_se' "%9.3f"
}
rt_close "$OUT_M"
