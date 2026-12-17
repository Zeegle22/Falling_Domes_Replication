* =============================================================================
* A17_appendixE.do
* Appendix E.2  Illustrative exposure calculation (numbers in the text)
* Residents of the neighborhoods of renovated mosques in 2017, residents of
* Muslim nationalities (provincial shares, 2020 census), and the implied
* compensating variation at the national per capita catering spending of 2019
* (4.6721 trillion yuan, 1,400.05 million people), sigma = 4, using the
* density-group effects of Table 8, panel (a).
* Data: welfare_mosque_pop.dta; Table 8 group estimates (from M10)
* =============================================================================

capture confirm file "$TEMP/table8_groups.dta"
if _rc do "$ROOT/code/main/M10_table8_figure7_table9.do"

use "$TEMP/table8_groups.dta", clear
keep if dim=="den" & outcome=="ct_all"
gen double dl = -ln(1 + b/premean)/3
keep grp dl
rename grp zden
tempfile DL
save `DL'

use "$DATA/welfare_mosque_pop.dta", clear
merge m:1 zden using `DL', keep(master match) nogen
local E = 46721e8/140005e4
gen double cvm = muslim*`E'*dl
quietly summarize pop
local pop = r(sum)
quietly summarize muslim
local mus = r(sum)
quietly summarize cvm
local cv = r(sum)
quietly summarize muslim if zden==2
local mus_d = r(sum)
quietly summarize cvm if zden==2
local cv_d = r(sum)

rt_open appendixE
rt_v "" "Residents of the neighborhoods of renovated mosques, 2017 (million)" 1 `=`pop'/1e6' "%9.1f"
rt_v "" "Residents of Muslim nationalities (million)" 1 `=`mus'/1e6' "%9.1f"
rt_v "" "Catering spending per person, 2019 (yuan)" 1 `E' "%9.0f"
rt_v "" "Implied compensating variation, all Muslim residents (billion yuan per year)" 1 `=`cv'/1e9' "%9.1f"
rt_v "" "Implied compensating variation per Muslim resident (yuan)" 1 `=`cv'/`mus'' "%9.0f"
rt_v "" "Share of Muslim residents in dense mosque districts (%)" 1 `=100*`mus_d'/`mus'' "%9.0f"
rt_v "" "Share of the welfare loss in dense mosque districts (%)" 1 `=100*`cv_d'/`cv'' "%9.0f"
rt_close "$OUT_A"
