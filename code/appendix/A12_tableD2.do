* =============================================================================
* A12_tableD2.do
* Table D2  Rules on signs and the timing of the halal decline, panel (b)
* Row 1: control mosques and mosques renovated in 2021-2022, 2015-2020; the
*        coefficient on the latter mosques in 2019-2020 (unit and year FE).
* Rows 2-3: Callaway-Sant'Anna effect for the 2021-2022 cohorts, and with
*        Ningxia excluded.
* Data: cell_panel, mosque_design, mosque_panel
* =============================================================================

rt_open tableD2
foreach level in cell mosque {
    if "`level'"=="mosque" {
        use "$DATA/mosque_panel.dta", clear
        quietly keep if R==2000
        quietly gen byte fall = (Mosque_Status=="Falling")
        quietly gen int gvar = 0
        quietly replace gvar = Renov_Year if fall & !missing(Renov_Year)
        quietly drop if fall & (gvar>2022 | gvar<2018)
        quietly drop if !fall & clean4==0
        quietly egen long mid = group(Mosque_ID)
        local U mid
        local XC "$X Total_Dining"
        local CL ""
        local c0 = 2
    }
    else {
        nbhd_sample cell
        quietly egen long gid = group(Grid_ID)
        quietly egen long mid = group(Mosque_ID)
        local U gid
        local XC "$X"
        local CL "cluster(mid)"
        local c0 = 0
    }
    quietly gen double SH = 100*Whole_Isolation_Index
    quietly gen byte late = fall & inlist(gvar, 2021, 2022)
    tempfile BASE
    quietly save `BASE'
    local k = 0
    foreach y in Count_Halal SH {
        local k = `k' + 1
        local f = cond("`y'"=="SH", "%9.2f", cond("`level'"=="cell", "%9.4f", "%9.3f"))
        local xs = cond("`y'"=="SH", "$X", "`XC'")
        * row 1
        use `BASE', clear
        quietly keep if !fall | late
        quietly keep if Year<=2020
        quietly gen byte D19 = late*(Year>=2019)
        reghdfe `y' D19 $X, absorb(`U' Year) vce(cluster mid)
        rt_b "" "Renovated in 2021-2022: 2019-2020, before renovation" `=`c0'+`k'' `=_b[D19]' `=_se[D19]' "`f'" `=2*ttail(e(df_r),abs(_b[D19]/_se[D19]))'
        * row 2
        use `BASE', clear
        quietly keep if !fall | late
        csdid `y' `xs', ivar(`U') time(Year) gvar(gvar) method(dripw) long2 `CL'
        cs_att
        rt_b "" "Renovated in 2021-2022: effect of renovation" `=`c0'+`k'' `r(b)' `r(se)' "`f'"
        * row 3
        use `BASE', clear
        quietly drop if Province=="Ningxia"
        csdid `y' `xs', ivar(`U') time(Year) gvar(gvar) method(dripw) long2 `CL'
        cs_att
        rt_b "" "Excluding Ningxia: effect of renovation" `=`c0'+`k'' `r(b)' `r(se)' "`f'"
    }
}
rt_close "$OUT_A"
