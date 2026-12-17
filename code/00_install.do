* =============================================================================
* 00_install.do -- user-written commands used by the replication code
* Versions used for the paper: csdid 1.81, drdid 1.7, did_imputation
* (22 Nov 2023), reghdfe 6.12.3, ftools 2.49.1, ppmlhdfe 2.3.3, honestdid 1.3.4.
* =============================================================================
foreach p in ftools reghdfe ppmlhdfe drdid csdid did_imputation moremata {
    ssc install `p', replace
}
* honestdid is distributed through GitHub
net install honestdid, from("https://raw.githubusercontent.com/mcaceresb/stata-honestdid/main") replace
* compile the Mata libraries of ftools and reghdfe
ftools, compile
reghdfe, compile
