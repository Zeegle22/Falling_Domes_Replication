* =============================================================================
* A14_tablesD4_D5.do
* Table D4  Religious governance, stability and urban renewal in local
*           government communication (city-year Poisson regressions)
* Table D5  Religious governance in local government communication and the
*           halal decline (cell level)
* Data: wechat_panel, report_panel, city_measures_text, cell_panel, mosque_design
* =============================================================================

* ---------------- Table D4 ----------------
rt_open tableD4
local evl `" "Em3|Three or more years before" "Em2|Two years before" "E0|Year of renovation" "E1|One year after" "Ep2|Two or more years after" "'
local k = 0
foreach src in wechat report {
    if "`src'"=="wechat" use "$DATA/wechat_panel.dta", clear
    else use "$DATA/report_panel.dta", clear
    rename year Year
    egen long cid = group(City)
    gen byte treat = (n_fall>0)
    gen int e = Year - g_city if treat
    gen byte post = treat & Year>=g_city
    gen byte Em3 = treat & e<=-3
    gen byte Em2 = treat & e==-2
    gen byte E0 = treat & e==0
    gen byte E1 = treat & e==1
    gen byte Ep2 = treat & e>=2 & !missing(e)
    if "`src'"=="wechat" {
        gen double expo = n
        local vs relgov stab promo renewal
        local sc = 1000
    }
    else {
        gen double expo = nchar
        local vs relgov stab renewal
        local sc = 10000
    }
    foreach v of local vs {
        local k = `k' + 1
        ppmlhdfe `v' post, absorb(cid Year) exposure(expo) vce(cluster cid)
        rt_b "" "After renovation" `k' `=_b[post]' `=_se[post]' "%9.3f"
        local N = e(N)
        local G = e(N_clust)
        ppmlhdfe `v' Em3 Em2 E0 E1 Ep2, absorb(cid Year) exposure(expo) vce(cluster cid)
        foreach t of local evl {
            tokenize "`t'", parse("|")
            rt_b "" "`3'" `k' `=_b[`1']' `=_se[`1']' "%9.3f"
        }
        quietly summarize `v' if treat & e<0
        local a = r(sum)
        quietly summarize expo if treat & e<0
        rt_v "" "Mean before renovation (per 1,000 posts; per 10,000 characters)" `k' `=`sc'*`a'/r(sum)' "%9.2f"
        rt_v "" "City-years" `k' `N' "%12.0fc"
        rt_v "" "Cities" `k' `G' "%12.0fc"
    }
}
rt_close "$OUT_A"

* ---------------- Table D5 ----------------
use "$DATA/city_measures_text.dta", clear
keep City wx_rel rp_rel
tempfile CM
save `CM'
nbhd_sample cell
merge m:1 City using `CM', keep(master match) nogen
egen long gid = group(Grid_ID)
egen long mid = group(Mosque_ID)
gen Ei = gvar if gvar>0
gen byte D = (gvar>0 & Year>=gvar)
gen double SH = 100*Whole_Isolation_Index
foreach m in wx_rel rp_rel {
    quietly summarize `m' if fall
    gen double `m'_std = (`m' - r(mean))/r(sd)
    quietly summarize `m' if fall, detail
    local MED_`m' = r(p50)
}
tempfile CEL
save `CEL'

rt_open tableD5
local PA "(a) Halal effect projected on city characteristics"
local PB "(b) Halal effect by subsample of renovated mosques"
local k = 0
local kb = 0
foreach m in wx_rel rp_rel {
    foreach y in Count_Halal SH {
        local k = `k' + 1
        use `CEL', clear
        quietly drop if D==1 & missing(`m'_std)
        did_imputation `y' gid Year Ei, fe(gid Year) cluster(mid) project(`m'_std)
        local f = cond("`y'"=="SH", "%9.3f", "%9.4f")
        rt_b "`PA'" "Effect of renovation" `k' `=_b[tau_cons]' `=_se[tau_cons]' "`f'"
        rt_b "`PA'" "x city characteristic" `k' `=_b[tau_`m'_std]' `=_se[tau_`m'_std]' "`f'"
        quietly egen byte _m = tag(Mosque_ID) if fall & !missing(`m')
        quietly count if _m==1
        rt_v "`PA'" "Renovated mosques" `k' `=r(N)' "%12.0fc"
    }
    foreach grp in hi lo {
        local kb = `kb' + 1
        use `CEL', clear
        if "`grp'"=="hi" quietly drop if fall & !(`m'>=`MED_`m'' & !missing(`m'))
        if "`grp'"=="lo" quietly drop if fall & !(`m'<`MED_`m'' & !missing(`m'))
        quietly egen byte _m = tag(Mosque_ID) if fall
        quietly count if _m==1
        local nm = r(N)
        csdid Count_Halal $X, ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
        cs_att
        rt_b "`PB'" "Halal restaurants" `kb' `r(b)' `r(se)' "%9.4f"
        quietly summarize Count_Halal if fall & Year<gvar
        rt_v "`PB'" "Mean before renovation" `kb' `=r(mean)' "%9.3f"
        rt_v "`PB'" "Renovated mosques" `kb' `nm' "%12.0fc"
    }
}
rt_close "$OUT_A"
