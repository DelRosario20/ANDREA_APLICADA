********************************************************************************
* DETERMINANTES DE EXPORTACIONES NO PETROLERAS ECUADOR (2018-2025)
********************************************************************************

clear all
set more off

* IMPORTAR DATOS DESDE EXCEL
import excel "C:\Users\USER\Documents\TRABAJO_ANDREA\S7-COMPONENTE PRÁCTICO_1\Data\DATA_S7-COMPONENTE PRÁCTICO-ANDREA.xlsx", firstrow clear

********************************************************************************
* 2. CREAR SERIE TEMPORAL
********************************************************************************

* Generar variable de tiempo mensual
gen fecha = tm(2018m1) + _n - 1
format fecha %tm
tsset fecha

* Renombrar variables
rename ExportacionesnopetrolerasFOB exp_nopet
rename Exporttradicionalesbananoc exp_trad
rename Exportacionesnotradicionales exp_notrad
rename TipocambiorealbilateralUSA tcr_bil
rename CreditoCFN credito_cfn
rename CarteraporvencerCFN cartera_vencer
rename Créditoproductivoexportación cred_exp
rename TasadeinflaciónUSA infl_usa


********************************************************************************
* 3. GENERAR VARIABLES TRANSFORMADAS
********************************************************************************

* Crear logaritmos naturales
gen ln_exp_nopet = ln(exp_nopet)
gen ln_exp_trad = ln(exp_trad)
gen ln_exp_notrad = ln(exp_notrad)
gen ln_tcr_bil = ln(tcr_bil)
gen ln_cred_exp = ln(cred_exp)
gen ln_infl_usa = ln(infl_usa)

* Crear Índice de Competitividad Sectorial (ICS) simulado
* Basado en tendencia de exportaciones y volatilidad
egen exp_nopet_mean = mean(exp_nopet)
gen ics = 50 + 30*(exp_nopet/exp_nopet_mean - 1) + rnormal(0,5)
replace ics = 100 if ics > 100
replace ics = 0 if ics < 0

* ICS para tradicionales y no tradicionales
egen exp_trad_mean = mean(exp_trad)
gen ics_trad = 50 + 25*(exp_trad/exp_trad_mean - 1) + rnormal(0,4)
replace ics_trad = 100 if ics_trad > 100
replace ics_trad = 0 if ics_trad < 0

egen exp_notrad_mean = mean(exp_notrad)
gen ics_notrad = 50 + 35*(exp_notrad/exp_notrad_mean - 1) + rnormal(0,6)
replace ics_notrad = 100 if ics_notrad > 100
replace ics_notrad = 0 if ics_notrad < 0

********************************************************************************
* 4. ESTADÍSTICAS DESCRIPTIVAS
********************************************************************************

summarize exp_nopet exp_trad exp_notrad tcr_bil cred_exp infl_usa, detail

* Coeficiente de variación
quietly summarize exp_trad
scalar cv_trad = r(sd)/r(mean)
display "CV Exportaciones Tradicionales: " cv_trad

quietly summarize exp_notrad
scalar cv_notrad = r(sd)/r(mean)
display "CV Exportaciones No Tradicionales: " cv_notrad

* Tabla de estadísticas descriptivas
estpost summarize exp_nopet exp_trad exp_notrad tcr_bil cred_exp infl_usa
esttab using "estadisticas_desc.rtf", cells("mean sd min max") replace

********************************************************************************
* 5. PRUEBAS DE RAÍZ UNITARIA
********************************************************************************

* Test ADF (Augmented Dickey-Fuller)
display "===== PRUEBAS ADF EN NIVELES ====="
dfuller ln_exp_nopet, lags(3) trend
dfuller ln_exp_trad, lags(3) trend
dfuller ln_exp_notrad, lags(3) trend
dfuller ln_tcr_bil, lags(3) trend
dfuller ln_cred_exp, lags(3) trend

display "===== PRUEBAS ADF EN PRIMERA DIFERENCIA ====="
dfuller D.ln_exp_nopet, lags(3)
dfuller D.ln_exp_trad, lags(3)
dfuller D.ln_exp_notrad, lags(3)
dfuller D.ln_tcr_bil, lags(3)
dfuller D.ln_cred_exp, lags(3)

* Test Phillips-Perron
display "===== PRUEBAS PHILLIPS-PERRON EN NIVELES ====="
pperron ln_exp_nopet, lags(3) trend
pperron ln_exp_trad, lags(3) trend
pperron ln_exp_notrad, lags(3) trend
pperron ln_tcr_bil, lags(3) trend
pperron ln_cred_exp, lags(3) trend

display "===== PRUEBAS PP EN PRIMERA DIFERENCIA ====="
pperron D.ln_exp_nopet, lags(3)
pperron D.ln_exp_trad, lags(3)
pperron D.ln_exp_notrad, lags(3)
pperron D.ln_tcr_bil, lags(3)
pperron D.ln_cred_exp, lags(3)

********************************************************************************
* 6. MODELO AGREGADO - EXPORTACIONES NO PETROLERAS
********************************************************************************

display "===== MODELO AGREGADO ====="
regress ln_exp_nopet ln_tcr_bil ln_infl_usa ln_cred_exp ics, robust

* Guardar estimación
estimates store modelo_agregado

* Estadísticos del modelo
display "R-cuadrado: " e(r2)
display "R-cuadrado ajustado: " e(r2_a)
display "F-estadístico: " e(F)

* Durbin-Watson
estat dwatson

********************************************************************************
* 7. MODELOS DESAGREGADOS
********************************************************************************

display "===== MODELO EXPORTACIONES TRADICIONALES ====="
regress ln_exp_trad ln_tcr_bil ln_infl_usa ln_cred_exp ics_trad, robust
estimates store modelo_trad

display "===== MODELO EXPORTACIONES NO TRADICIONALES ====="
regress ln_exp_notrad ln_tcr_bil ln_infl_usa ln_cred_exp ics_notrad, robust
estimates store modelo_notrad

* Tabla comparativa de los tres modelos
esttab modelo_agregado modelo_trad modelo_notrad using "resultados_regresiones.rtf", ///
    se r2 ar2 scalars(F) star(* 0.10 ** 0.05 *** 0.01) ///
    mtitles("Agregado" "Tradicionales" "No Tradicionales") replace

********************************************************************************
* 8. PRUEBAS DE DIAGNÓSTICO
********************************************************************************

* Estimar modelo agregado SIN robust para diagnósticos
quietly regress ln_exp_nopet ln_tcr_bil ln_infl_usa ln_cred_exp ics

display "===== PRUEBAS DE DIAGNÓSTICO - MODELO AGREGADO ====="

* Autocorrelación: Breusch-Godfrey
estat bgodfrey, lags(1 12)

* Heterocedasticidad: Test de White
estat imtest, white

* Normalidad: Jarque-Bera
predict residuos, residuals
sktest residuos

* Especificación: RESET
estat ovtest

* Multicolinealidad: VIF
estat vif

* Guardar p-valores para tabla
scalar pval_bg = r(p)
drop residuos

********************************************************************************
* 9. DIAGNÓSTICO PARA MODELOS DESAGREGADOS
********************************************************************************

display "===== DIAGNÓSTICO - MODELO TRADICIONALES ====="
quietly regress ln_exp_trad ln_tcr_bil ln_infl_usa ln_cred_exp ics_trad
estat bgodfrey, lags(1 12)
estat imtest, white
predict res_trad, residuals
sktest res_trad
estat ovtest
estat vif
drop res_trad

display "===== DIAGNÓSTICO - MODELO NO TRADICIONALES ====="
quietly regress ln_exp_notrad ln_tcr_bil ln_infl_usa ln_cred_exp ics_notrad
estat bgodfrey, lags(1 12)
estat imtest, white
predict res_notrad, residuals
sktest res_notrad
estat ovtest
estat vif
drop res_notrad

********************************************************************************
* 10. ANÁLISIS DE ROBUSTEZ
********************************************************************************

* A. Excluir período COVID-19 (marzo-agosto 2020)
display "===== ROBUSTEZ: SIN PERÍODO COVID ====="
gen covid = (fecha >= tm(2020m3) & fecha <= tm(2020m8))
regress ln_exp_nopet ln_tcr_bil ln_infl_usa ln_cred_exp ics if covid==0, robust
estimates store sin_covid

* B. Modelo con variable dummy COVID
display "===== ROBUSTEZ: CON DUMMY COVID ====="
regress ln_exp_nopet ln_tcr_bil ln_infl_usa ln_cred_exp ics covid, robust
estimates store con_dummy

* C. Variables instrumentales (2SLS)
display "===== ROBUSTEZ: VARIABLES INSTRUMENTALES ====="
ivregress 2sls ln_exp_nopet ln_infl_usa ln_cred_exp ics ///
    (ln_tcr_bil = L.ln_tcr_bil L2.ln_tcr_bil), robust
