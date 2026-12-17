* =============================================================================
* A03_tableC2.do
* Table C2  Sensitivity to violations of parallel trends (Rambachan-Roth)
* Target: average effect over the first four post-renovation years.
* Breakdown value: smallest M at which the Delta^RM interval includes zero,
* interpolated linearly between grid points.
* Data: cell_panel.dta, mosque_design.dta
* =============================================================================

rt_open tableC2
foreach r in "HDM_shw|shw|mosque|Mosque level: halal share, all|%9.4f" ///
             "HDM_shn|shn|mosque|Mosque level: halal share, with restaurants|%9.4f" ///
             "HDM_ct|ct|mosque|Mosque level: halal count|%9.3f" ///
             "HDC_shw|shw|cell|Cell level: halal share, all|%9.4f" ///
             "HDC_ct|ct|cell|Cell level: halal count|%9.4f" {
    tokenize "`r'", parse("|")
    honest_cs `1' `3' `5'
    preserve
    use "$TEMP/honest_`1'.dta", clear
    * original confidence interval (M missing) and the interval at M = 0
    quietly summarize lb if missing(M)
    rt_v "" "`7'" 1 `=r(mean)' "`9'"
    quietly summarize ub if missing(M)
    rt_v "" "`7'" 2 `=r(mean)' "`9'"
    quietly summarize lb if M==0
    rt_v "" "`7'" 3 `=r(mean)' "`9'"
    quietly summarize ub if M==0
    rt_v "" "`7'" 4 `=r(mean)' "`9'"
    drop if missing(M)
    sort M
    local bd = .
    forvalues i = 1/`=_N-1' {
        if `bd'==. & ub[`i']<0 & ub[`i'+1]>=0 {
            local bd = M[`i'] + (M[`i'+1]-M[`i'])*(-ub[`i'])/(ub[`i'+1]-ub[`i'])
        }
    }
    rt_v "" "`7'" 5 `bd' "%9.2f"
    restore
}
rt_close "$OUT_A"
