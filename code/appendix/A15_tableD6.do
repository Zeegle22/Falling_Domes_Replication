* =============================================================================
* A15_tableD6.do
* Table D6  Mosque density and the effect of renovation within province
* Imputation estimator with cell and province x year fixed effects; the imputed
* effects are projected on the characteristics of the cell's mosque. Treated
* observations are kept only where an untreated observation exists in the same
* province and year.
* Data: cell_panel, mosque_design, mosque_attributes, mosque_spatial
* =============================================================================

use Mosque_ID Year H using "$DATA/mosque_spatial.dta", clear
keep if inrange(Year, 2015, 2017)
collapse (mean) Hbase = H, by(Mosque_ID)
tempfile HB
save `HB'

nbhd_sample cell
merge m:1 Mosque_ID using "$DATA/mosque_attributes.dta", keep(master match) nogen keepusing(n_mosq_2km share_fall)
merge m:1 Mosque_ID using `HB', keep(master match) nogen
egen long gid = group(Grid_ID)
egen long mid = group(Mosque_ID)
egen long pid = group(Province)
gen Ei = gvar if gvar>0
gen byte D = (gvar>0 & Year>=gvar)
tempfile CEL
save `CEL'

rt_open tableD6
* (1) all mosques
egen byte _u = max(D==0), by(pid Year)
drop if D==1 & _u==0
gen double dens = n_mosq_2km if fall
gen double Hb = Hbase if fall
gen double shf = share_fall if fall
foreach v in dens Hb shf {
    replace `v' = 0 if !fall
}
drop if D==1 & (missing(dens) | missing(Hb) | missing(shf))
did_imputation Count_Halal gid Year Ei, fe(gid pid#Year) cluster(mid) project(dens Hb shf)
rt_b "" "Other mosques within 2 km" 1 `=_b[tau_dens]' `=_se[tau_dens]' "%9.4f"
rt_b "" "Halal restaurants within 2 km, 2015-2017" 1 `=_b[tau_Hb]' `=_se[tau_Hb]' "%9.4f"
rt_b "" "Share of neighboring mosques renovated" 1 `=_b[tau_shf]' `=_se[tau_shf]' "%9.4f"
rt_b "" "Constant" 1 `=_b[tau_cons]' `=_se[tau_cons]' "%9.4f"
rt_v "" "Number of observations" 1 `=e(N)' "%12.0fc"
* (2) renovated mosques only
use `CEL', clear
keep if fall
egen byte _u = max(D==0), by(pid Year)
drop if D==1 & _u==0
drop if D==1 & (missing(n_mosq_2km) | missing(Hbase) | missing(share_fall))
did_imputation Count_Halal gid Year Ei, fe(gid pid#Year) cluster(mid) project(n_mosq_2km Hbase share_fall)
rt_b "" "Other mosques within 2 km" 2 `=_b[tau_n_mosq_2km]' `=_se[tau_n_mosq_2km]' "%9.4f"
rt_b "" "Halal restaurants within 2 km, 2015-2017" 2 `=_b[tau_Hbase]' `=_se[tau_Hbase]' "%9.4f"
rt_b "" "Share of neighboring mosques renovated" 2 `=_b[tau_share_fall]' `=_se[tau_share_fall]' "%9.4f"
rt_b "" "Constant" 2 `=_b[tau_cons]' `=_se[tau_cons]' "%9.4f"
rt_v "" "Number of observations" 2 `=e(N)' "%12.0fc"
rt_close "$OUT_A"
