-- History gap checks for one perimeter run (HUE / Impala or Hive).
-- HUE asks for every ${...} variable before running. Enter the real values of your project:
--   ${anomalies_table}  : the anomalies dataset (e.g. <db>.sp_anomalies)
--   ${lines_table}      : the source facility lines dataset (e.g. <db>.<facility lines table>)
--   ${run_perimeter}    : run id of the perimeter to check (the "douteux" run)
--   ${run_all}          : run id of the all-lines run (shown as N/A)
--   ${entity_1}, ${entity_2} : entity codes to check (e.g. PMA_xxx)
--   ${quarter}          : source quarter as in dt_closing (e.g. 2024q2)
--   ${target}           : target variable (e.g. mt_cal_expo_tot)

-- A. Perimeter run: which quarters exist at all (any entity)?
--    A quarter missing here = the run did not process it (partition / version issue).
SELECT period_clone, COUNT(*) AS n_segments
FROM ${anomalies_table}
WHERE id_set_parameters_clone = '${run_perimeter}'
  AND seg_axes = 'entity'
  AND t_variable_clone = '${target}'
  AND model_type = 'basic'
GROUP BY period_clone
ORDER BY period_clone;

-- B. Series of the two entities, perimeter run vs all-lines run.
--    Expected value = median of the 4 previous AVAILABLE observations (missing quarters skipped).
SELECT id_set_parameters_clone, seg_axes_value, period_clone,
       observed_value, expected_value, deviation, anomaly
FROM ${anomalies_table}
WHERE id_set_parameters_clone IN ('${run_perimeter}', '${run_all}')
  AND seg_axes = 'entity'
  AND seg_axes_value IN ('${entity_1}', '${entity_2}')
  AND t_variable_clone = '${target}'
  AND model_type = 'basic'
ORDER BY seg_axes_value, id_set_parameters_clone, period_clone;

-- C. Source lines of entity_1 in the quarter, per version:
--    rating 11 / 12 (douteux), with / without approach code, total target.
--    The run only keeps lines with an approach code, on the version it selected.
SELECT uds_version,
       COUNT(*) AS n_lines,
       SUM(CASE WHEN cd_tp_approche IS NOT NULL AND TRIM(cd_tp_approche) <> '' THEN 1 ELSE 0 END) AS n_with_approach,
       SUM(${target}) AS total_target,
       SUM(CASE WHEN cd_tp_approche IS NOT NULL AND TRIM(cd_tp_approche) <> '' THEN ${target} ELSE 0 END) AS total_target_with_approach
FROM ${lines_table}
WHERE dt_closing = '${quarter}'
  AND cd_pole_pmas_ap_acc = '${entity_1}'
  AND TRIM(cd_note_tiers_cal) IN ('11', '12')
GROUP BY uds_version
ORDER BY uds_version;

-- D. Versions available per quarter in the source (to compare with the version the run used).
SELECT dt_closing, uds_version, COUNT(*) AS n_lines
FROM ${lines_table}
WHERE dt_closing = '${quarter}'
GROUP BY dt_closing, uds_version
ORDER BY uds_version;
