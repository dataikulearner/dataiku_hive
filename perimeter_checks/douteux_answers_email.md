# Answers on the "douteux" perimeter (entity level) — email draft and queries

Anonymised copy: no names, no real table names, amounts replaced by `<...>`. Fill the `${...}` variables in HUE.

| Variable | Meaning |
|---|---|
| `${anomalies_table}` | anomalies dataset of the flow |
| `${lines_table}` | source facility lines table |
| `${run_douteux}` / `${run_all}` | run id of the douteux perimeter / of the all-lines run |
| `${target}` | exposure target variable |

---

Hello,

Thank you for your checks. Please find our answers below; the queries are at the end so you can reproduce them.

**1. Entity E1 (PMA_08), Douteux, 2026Q2: negative materiality**

The observed exposure is negative (<obs>). The materiality is seg_agg x deviation, where the deviation is always
positive (|obs / exp - 1| = 1.2106), so the materiality keeps the sign of the observed amount:
<obs> x 1.2106 = <materiality>. Your figure is the same value in absolute terms.
- A negative Douteux exposure means large negative lines offset the positive ones on this entity: could you confirm
  this is expected in the source data?
- If you prefer, the dashboard can show the materiality in absolute value.

**2. Entity E2 (PMA_532), Douteux, 2024Q2** (query 2 and 3)

We checked the source lines for 2024q2. In the version used by the run (v3x1), the entity has 8,898 lines: 8,848 with
a rating and 50 without. None of them has a Douteux rating (11 or 12): the ratings go from 1+ to 10-, mainly 3-
(5,423 lines) and 4+ (3,239 lines). This is the same in all 7 available versions (v1x0 to v3x1).

The 8,848 lines you found are therefore all the rated lines of the entity, not Douteux lines. Cross-check: their
total exposure (<total>) is exactly the observed value of the entity in the all-lines perimeter for 2024Q2.

So the entity has no Douteux line in 2024Q2: the quarter is not part of its Douteux series and is skipped, not
counted as 0. For 2025Q1 only 3 Douteux observations are available before it (2024Q1, 2024Q3, 2024Q4), so the
expected value is their median: <expected 2025Q1>, as in our previous answer. Your figure is the median with 2024Q2
counted as 0.

Could you check the filter you used for the Douteux lines? We use cd_note_tiers_cal = '11' or '12'.

**3. Entity E3 (PMA_129), Douteux, 2026Q2** (query 2)

We could not reproduce your figures. In the Douteux perimeter, for this entity and the exposure target, we have:

| | 2025Q2 | 2025Q3 | 2025Q4 | 2026Q1 | 2026Q2 |
|---|---:|---:|---:|---:|---:|
| Observed | <o1> | <o2> | <o3> | <o4> | <o5> |
| Expected | | | | | <e5> |

The expected value for 2026Q2 is the median of the 4 previous quarters (all available): (<o3> + <o2>) / 2 = <e5>.
We also see Douteux lines in 2025Q2.
Could you tell us where you see your expected value in Tableau (worksheet, segment and measure), and which filter
you used for your own calculation? We will then check the same segment.

Best regards,

---

## Queries

```sql
-- 1. Entity E1: observed, expected, deviation and materiality (seg_agg x deviation) in 2026Q2
SELECT seg_axes_value, period_clone, observed_value, expected_value, deviation,
       observed_value * deviation AS materiality
FROM ${anomalies_table}
WHERE id_set_parameters_clone = '${run_douteux}'
  AND seg_axes = 'entity' AND seg_axes_value = 'PMA_08'
  AND t_variable_clone = '${target}' AND model_type = 'basic'
  AND period_clone = '2026Q2';

-- 2. Series of E2 and E3: douteux run vs all-lines run
--    (expected value = median of up to 4 previous AVAILABLE observations; a quarter without lines is skipped)
SELECT id_set_parameters_clone, seg_axes_value, period_clone,
       observed_value, expected_value, deviation, anomaly
FROM ${anomalies_table}
WHERE id_set_parameters_clone IN ('${run_douteux}', '${run_all}')
  AND seg_axes = 'entity' AND seg_axes_value IN ('PMA_532', 'PMA_129')
  AND t_variable_clone = '${target}' AND model_type = 'basic'
ORDER BY seg_axes_value, id_set_parameters_clone, period_clone;

-- 3. Source lines of E2 in 2024q2, per version: all lines, rated lines, douteux lines, total exposure
SELECT uds_version,
       COUNT(*) AS n_lines,
       SUM(CASE WHEN cd_note_tiers_cal IS NOT NULL THEN 1 ELSE 0 END) AS n_rated,
       SUM(CASE WHEN TRIM(cd_note_tiers_cal) IN ('11', '12') THEN 1 ELSE 0 END) AS n_douteux,
       SUM(${target}) AS expo
FROM ${lines_table}
WHERE dt_closing = '2024q2' AND cd_pole_pmas_ap_acc = 'PMA_532'
GROUP BY uds_version
ORDER BY uds_version;

-- 3b. Same entity and quarter, detail per rating (version used by the run)
SELECT cd_note_tiers_cal, COUNT(*) AS n_lines, SUM(${target}) AS expo
FROM ${lines_table}
WHERE dt_closing = '2024q2' AND uds_version = 'v3x1' AND cd_pole_pmas_ap_acc = 'PMA_532'
GROUP BY cd_note_tiers_cal
ORDER BY n_lines DESC;
```
