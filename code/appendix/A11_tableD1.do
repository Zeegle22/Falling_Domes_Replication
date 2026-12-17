* =============================================================================
* A11_tableD1.do
* Table D1  The effect by region
* Baseline cell-level specification on subsamples of provinces and of Muslim
* ethnic autonomous prefectures (mus_pref) and counties (mus_cnty).
* Data: cell_panel, mosque_design
* =============================================================================

rt_open tableD1
foreach r in "all|All provinces" "notxj|Excluding Xinjiang" "onlyxj|Xinjiang only" ///
             "hui|Gansu, Ningxia and Qinghai" "nogsnx|Excluding Gansu and Ningxia" ///
             "nopref|Excluding Muslim autonomous prefectures" ///
             "noauto|Excluding Muslim autonomous prefectures and counties" {
    tokenize "`r'", parse("|")
    local k = 0
    foreach oc in ct sh {
        local k = `k' + 1
        mksample withzero `oc' disk 2000 clean4
        if "`1'"=="notxj"  quietly keep if Province!="Xinjiang"
        if "`1'"=="onlyxj" quietly keep if Province=="Xinjiang"
        if "`1'"=="hui"    quietly keep if inlist(Province, "Gansu", "Ningxia", "Qinghai")
        if "`1'"=="nogsnx" quietly drop if inlist(Province, "Gansu", "Ningxia")
        if "`1'"=="nopref" quietly drop if mus_pref==1
        if "`1'"=="noauto" quietly drop if mus_pref==1 | mus_cnty==1
        quietly egen long g2 = group(gid)
        quietly drop gid
        quietly rename g2 gid
        quietly egen long m2 = group(mid)
        quietly drop mid
        quietly rename m2 mid
        quietly egen byte _mt = tag(mid)
        quietly count if _mt & gvar>0
        local nt = r(N)
        quietly count if _mt & gvar==0
        local nc = r(N)
        csdid $Y $X, ivar(gid) time(Year) gvar(gvar) method(dripw) long2 cluster(mid)
        cs_att
        local sc = cond("`oc'"=="sh", 100, 1)
        local f = cond("`oc'"=="sh", "%9.2f", "%9.4f")
        rt_b "" "`3'" `k' `=`sc'*r(b)' `=`sc'*r(se)' "`f'"
    }
    rt_v "" "`3'" 3 `nt' "%12.0fc"
    rt_v "" "`3'" 4 `nc' "%12.0fc"
}
rt_close "$OUT_A"
