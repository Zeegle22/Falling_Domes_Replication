* =============================================================================
* A13_tableD3.do
* Table D3  Local security procurement, leadership turnover and the halal decline
* (a) city-year regressions around the first renovation in the city
* (b) imputation estimator with the effect projected on city characteristics
* (c) Callaway-Sant'Anna effect by subsample of renovated mosques
* Data: city_panel, turnover_panel, city_measures, city_measures_v2,
*       cell_panel, mosque_design
* =============================================================================

rt_open tableD3
local PA "(a) City level: procurement and turnover around the first renovation in the city"
local PB "(b) Cell level: halal effect projected on city characteristics"
local PC "(c) Cell level: halal effect by subsample of renovated mosques"

capture program drop evdef
program define evdef
    gen byte treat = (n_fall>0)
    gen int e = Year - g_city if treat
    gen byte post = treat & Year>=g_city
    gen byte Em3 = treat & e<=-3
    gen byte Em2 = treat & e==-2
    gen byte E0 = treat & e==0
    gen byte E1 = treat & e==1
    gen byte Ep2 = treat & e>=2 & !missing(e)
end
local evl `" "Em3|Three or more years before" "Em2|Two years before" "E0|Year of renovation" "E1|One year after" "Ep2|Two or more years after" "'

* ---------------- (a) columns 1-3: Poisson, contracts with the city's total as exposure ----------------
use "$DATA/city_panel.dta", clear
egen long cid = group(City)
evdef
keep if n_all>0
local k = 0
foreach m in "n_sec n_all 1" "amt_sec amt_all 2" "n_relig n_all 3" {
    local y : word 1 of `m'
    local x : word 2 of `m'
    local k : word 3 of `m'
    local cond = cond("`y'"=="amt_sec", "if amt_all>0", "")
    ppmlhdfe `y' post `cond', absorb(cid Year) exposure(`x') vce(cluster cid)
    rt_b "`PA'" "After renovation" `k' `=_b[post]' `=_se[post]' "%9.3f"
    local N = e(N)
    local G = e(N_clust)
    ppmlhdfe `y' Em3 Em2 E0 E1 Ep2 `cond', absorb(cid Year) exposure(`x') vce(cluster cid)
    foreach t of local evl {
        tokenize "`t'", parse("|")
        rt_b "`PA'" "`3'" `k' `=_b[`1']' `=_se[`1']' "%9.3f"
    }
    quietly summarize `y' if treat & e<0
    local a = r(sum)
    quietly summarize `x' if treat & e<0
    local sc = cond("`y'"=="n_relig", 1000, 100)
    local fm = cond("`y'"=="n_relig", "%9.2f", "%9.1f")
    rt_v "`PA'" "Mean before renovation (percent; per 1,000 for religious affairs)" `k' `=`sc'*`a'/r(sum)' "`fm'"
    rt_v "`PA'" "City-years" `k' `N' "%12.0fc"
    rt_v "`PA'" "Cities" `k' `G' "%12.0fc"
}
* ---------------- (a) column 4: change of party secretary, 2015-2022 (linear probability) ----------------
use "$DATA/turnover_panel.dta", clear
evdef
drop if missing(turn_U)
egen long cid = group(City)
regress turn_U post i.cid i.Year, vce(cluster cid)
rt_b "`PA'" "After renovation" 4 `=_b[post]' `=_se[post]' "%9.3f" `=2*ttail(e(df_r),abs(_b[post]/_se[post]))'
local N = e(N)
local G = e(N_clust)
regress turn_U Em3 Em2 E0 E1 Ep2 i.cid i.Year, vce(cluster cid)
foreach t of local evl {
    tokenize "`t'", parse("|")
    rt_b "`PA'" "`3'" 4 `=_b[`1']' `=_se[`1']' "%9.3f" `=2*ttail(e(df_r),abs(_b[`1']/_se[`1']))'
}
quietly summarize turn_U if treat & e<0
rt_v "`PA'" "Mean before renovation (percent; per 1,000 for religious affairs)" 4 `=r(mean)' "%9.2f"
rt_v "`PA'" "City-years" 4 `N' "%12.0fc"
rt_v "`PA'" "Cities" 4 `G' "%12.0fc"

* ---------------- cell sample with the city characteristics ----------------
use "$DATA/city_measures.dta", clear
keep City surge
tempfile CM
save `CM'
use "$DATA/city_measures_v2.dta", clear
keep City turn_v
tempfile CM2
save `CM2'
nbhd_sample cell
merge m:1 City using `CM', keep(master match) nogen
merge m:1 City using `CM2', keep(master match) nogen
egen long gid = group(Grid_ID)
egen long mid = group(Mosque_ID)
gen Ei = gvar if gvar>0
gen byte D = (gvar>0 & Year>=gvar)
gen double SH = 100*Whole_Isolation_Index
quietly summarize surge if fall
gen double surge_std = (surge - r(mean))/r(sd)
tempfile CEL
save `CEL'

* ---------------- (b) projections ----------------
local k = 0
foreach m in "surge_std surge" "turn_v turn_v" {
    local pv : word 1 of `m'
    local raw : word 2 of `m'
    foreach y in Count_Halal SH {
        local k = `k' + 1
        use `CEL', clear
        quietly drop if D==1 & missing(`pv')
        did_imputation `y' gid Year Ei, fe(gid Year) cluster(mid) project(`pv')
        local f = cond("`y'"=="SH", "%9.3f", "%9.4f")
        rt_b "`PB'" "Effect of renovation" `k' `=_b[tau_cons]' `=_se[tau_cons]' "`f'"
        rt_b "`PB'" "x city characteristic" `k' `=_b[tau_`pv']' `=_se[tau_`pv']' "`f'"
        quietly egen byte _m = tag(Mosque_ID) if fall & !missing(`raw')
        quietly count if _m==1
        rt_v "`PB'" "Renovated mosques" `k' `=r(N)' "%12.0fc"
    }
}

* ---------------- (c) subsamples of renovated mosques ----------------
use `CEL', clear
quietly summarize surge if fall, detail
local med = r(p50)
local k = 0
foreach grp in hi lo tu nt {
    local k = `k' + 1
    use `CEL', clear
    if "`grp'"=="hi" quietly drop if fall & !(surge>=`med' & !missing(surge))
    if "`grp'"=="lo" quietly drop if fall & !(surge<`med' & !missing(surge))
    if "`grp'"=="tu" quietly drop if fall & turn_v!=1
    if "`grp'"=="nt" quietly drop if fall & turn_v!=0
    quietly egen byte _m = tag(Mosque_ID) if fall
    quietly count if _m==1
    local nm = r(N)
    csdid Count_Halal $X, ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
    cs_att
    rt_b "`PC'" "Halal restaurants" `k' `r(b)' `r(se)' "%9.4f"
    quietly summarize Count_Halal if fall & Year<gvar
    rt_v "`PC'" "Mean before renovation" `k' `=r(mean)' "%9.3f"
    rt_v "`PC'" "Renovated mosques" `k' `nm' "%12.0fc"
}
rt_close "$OUT_A"
