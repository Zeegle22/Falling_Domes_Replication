* =============================================================================
* master.do -- Falling Domes: replication of all tables and figures
*
* 1. Open Stata (version 18 or later), set the working directory to this folder
*    (File > Change Working Directory, or the cd command below), and run
*        do master.do
* 2. The first time, set INSTALL to 1 to install the user-written commands.
* 3. Results are written to output/main and output/appendix; logs to output/logs.
*
* Switches: RUN_MAIN (main text), RUN_APPENDIX (online appendix),
*           RUN_RI (randomization inference, Table C5, about 45 minutes).
* =============================================================================
clear all
set more off

* ---- folder of the replication package (edit if you do not cd into it) ----
* cd "/path/to/Falling_Domes_Replication"
global ROOT "`c(pwd)'"

global INSTALL      0
global RUN_MAIN     1
global RUN_APPENDIX 1
global RUN_RI       1

if $INSTALL {
    do "$ROOT/code/00_install.do"
}
do "$ROOT/code/00_setup.do"

* The six largest data files are stored as zip archives in data/.
* Unzip each one that has not been unzipped yet.
foreach f in cell_panel entry exit_panel exit_survival frozen_cohort rename_panel {
    capture confirm file "$DATA/`f'.dta"
    if _rc {
        local here "`c(pwd)'"
        quietly cd "$DATA"
        unzipfile "`f'.zip", replace
        quietly cd "`here'"
    }
}

* start from an empty cache of intermediate estimates
local old : dir "$TEMP" files "*"
foreach f of local old {
    erase "$TEMP/`f'"
}

* ------------------------------- main text -------------------------------
if $RUN_MAIN {
    capture log close _all
    log using "$LOGS/main.log", replace text name(main)
    foreach f in M01_table1_figure3 M02_table2_figure5 M03_figure5 M04_figure6 M05_table3 ///
                 M06_table4 M07_table5 M08_table6 M09_table7 M10_table8_figure7_table9 M11_table10 {
        di as res _n "================ `f'  " c(current_date) " " c(current_time) " ================"
        do "$ROOT/code/main/`f'.do"
    }
    log close main
}

* ---------------------------- online appendix ----------------------------
if $RUN_APPENDIX {
    capture log close _all
    log using "$LOGS/appendix.log", replace text name(app)
    foreach f in A01_census_tablesB1_B2_figuresB1_B2 A02_tableC1 A03_tableC2 A04_tableC3_figureC1 ///
                 A05_tableC4 A06_tableC5 A07_tableC7 A08_tableC8_figureC2 A09_tableC9 A10_tableC10 ///
                 A11_tableD1 A12_tableD2 A13_tableD3 A14_tablesD4_D5 A15_tableD6 A16_figureD1 A17_appendixE {
        if "`f'"=="A06_tableC5" & !$RUN_RI continue
        di as res _n "================ `f'  " c(current_date) " " c(current_time) " ================"
        do "$ROOT/code/appendix/`f'.do"
    }
    log close app
}
di as res "Replication finished " c(current_date) " " c(current_time)
