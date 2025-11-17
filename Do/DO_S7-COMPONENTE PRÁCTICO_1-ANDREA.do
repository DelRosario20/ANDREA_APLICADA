cd "C:\Users\AngelM\Downloads\Do series de tiempo"
clear all
set more off
* Import CSV
import delimited using "macro_timeseries_consumption_income.csv", varnames(1) stringcols(1) clear

import excel "C:\Users\USER\Documents\TRABAJO_ANDREA\S7-COMPONENTE PRÁCTICO_1\Data\DATA_S7-COMPONENTE PRÁCTICO-ANDREA.xlsx", firstrow clear

/* Vista previa de los datos"
PERIODO	ExportacionesnopetrolerasFOB	Exporttradicionalesbananoc	Exportacionesnotradicionales	TipocambiorealbilateralUSA	CreditoCFN	CarteraporvencerCFN	Créditoproductivoexportación	TasadeinflaciónUSA
01jan2018	1025409.6	624829.28	400580.31	98.808217	1653.1	1284.3	368.80	2.07
01feb2018	1016298.1	565047.01	451251.13	99.104497	1682.6	1328.2	354.40	2.21
01mar2018	1147568.2	692666.4	454901.78	99.265351	1694.7	1325.8	368.90	2.36
01apr2018	1156716.1	709949.83	446766.25	99.798555	1694.6	1320	374.60	2.46
*/

drop date dly dlc t
gen mes = tm(2015m1) +_n -1
format mes %tm
tsset mes
* Generate linear trend
gen t = _n
* 1) Deterministic components (levels and differences)
reg lc t
reg ly t
gen dlc = D.lc
gen dly = D.ly
reg dlc t
asdoc reg dly t
reg lc ly if tin(2018m1, 2020m12)
* 2) Unit root tests (choose trend/drift based on significance above).
* We run both with trend and with drift for transparency.
* ADF
dfuller lc, trend reg
help dfuller
*Cuando se añade trend es porque la serie tiene constante y tiene tendencia
* Cuando solo tiene constante se añade drift
*Cuando no tiene ni constante ni tendencia se añade la opción noconstant
dfuller ly, trend reg
* PP
pperron lc, trend reg
pperron ly, trend reg
* KPSS
kpss lc, trend
kpss ly, trend
* In differences (should be stationary)
help dfuller 
dfuller dlc, noconstant reg
dfuller dly, noconstant reg
pperron dlc, noconstant reg
pperron dly, noconstant reg
kpss dlc, notrend
kpss dly, notrend
* 3) Short-run model in differences
reg dlc dly
reg dlc dly if tin(2016m1, 2022m12)
* 4) Diagnostics
* Heteroskedasticity
*Ho= no hay heterocedasticidad
*Ho= homocedasticidad
estat hettest
estat imtest, white
* Autocorrelation
*Ho: no hay autocorrelación
estat bgodfrey, lags(1/4)
* Also report Durbin-Watson
estat dwatson
* Specification
*Ho= modelo correctamente especificado
estat ovtest
* Stability (CUSUM and CUSUM of squares)
estat sbcusum 
* Normality of residuals
predict res1, resid
*H0= residuos normales
swilk res1
sktest res1
* Multicolinealidad
vif
