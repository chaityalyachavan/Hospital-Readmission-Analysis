Hospital Readmission Analysis

Project Overview:
This project explores hospital readmission patterns among patients with diabetes using Microsoft SQL Server. It uses the Diabetes 130-US Hospitals for Years 1999–2008 dataset from the UCI Machine Learning Repository.

The analysis focuses on early readmission (within 30 days of discharge) and examines how readmission rates vary across age groups, diagnoses, admission and discharge information, medication changes, and HbA1c test-result groups. The objective is to turn encounter-level healthcare data into understandable operational insights that could help hospital teams identify areas for further review and improve discharge and follow-up planning.

Important: This is a retrospective exploratory analysis, not a clinical risk-prediction model. The SQL queries identify patterns and associations; they do not establish that a factor causes readmission.

Business Problem:
Unplanned hospital readmissions can increase healthcare costs, place additional pressure on hospital resources, and indicate that some patients may need closer monitoring or follow-up after discharge.

The project addresses the following analytical question:
What patient, diagnosis, and care-process characteristics are associated with readmission within 30 days among hospital encounters involving patients with diabetes?

Dataset:
Source: UCI Machine Learning Repository – Diabetes 130-US Hospitals for Years 1999–2008 (https://archive.ics.uci.edu/dataset/296/diabetes+130-us+hospitals+for+years+1999-2008)
Each row represents a hospital encounter, not necessarily a unique person. The dataset includes a patient identifier (patient_nbr) and a separate encounter identifier (encounter_id), so one patient can have more than one encounter.

Tools and Technologies:
Microsoft SQL Server – database creation, data preparation, querying, and analysis.
SQL Server Management Studio (SSMS) – importing the CSV files and executing SQL scripts.
SQL – filtering, aggregation, joins, CASE expressions, common table expressions (CTEs), window functions (RANK, NTILE)..

Data Extraction and Loading:
The source data was obtained from the UCI Machine Learning Repository. The SQL script supplied with this project starts after the CSV files have been loaded into SQL Server.

Data Cleaning and Preparation:
The preparation process creates a working table called `diabetic_data_dedup` from `diabetic_data_raw`. The main steps in the supplied SQL are described below.
1. Inspect the raw data
The script checks the total row count, previews records with `TOP`.

Why this step matters: Initial profiling confirms that the data was imported, helps identify unexpected data types, and provides a baseline for comparing row counts after cleaning.

2. Standardize missing-value markers
The raw file uses `?` as a missing-value marker in selected fields. The script makes fields nullable and converts `?` into SQL `NULL` for:
 race, weight, payer_code, medical_specialty, diag_1, diag_2, diag_3
It then calculates missing-value percentages for `weight`, `payer_code`, and `medical_specialty`.

Why this step matters: SQL treats the literal `?` as a text value, not as a missing value. Converting it to `NULL` makes missingness easier to measure and prevents placeholder values from being interpreted as valid categories.

3. Retain one selected encounter per patient
The script groups records by patient_nbr, selects the minimum encounter_id, and creates diabetic_data_dedup by joining those selected identifiers back to the raw table.

Why this step was used: It reduces repeated patient records and creates a one-record-per-patient analysis table, making patient-level segmentation easier.

4. Exclude selected discharge dispositions
The script reviews `discharge_disposition_id` values using the mapping table and deletes these IDs from `diabetic_data_dedup`

Why this step was used: Encounters ending in death or hospice are not directly comparable with routine discharges when examining the opportunity for a subsequent hospital readmission.

5. Create lookup tables for coded fields
The script creates and populates:
discharge_disposition_map
admission_source_map
admission_type_map
These tables translate numeric identifiers into readable descriptions.

Why this step matters: Descriptive labels make grouped results easier for analysts, operational teams, and other non-technical stakeholders to interpret. The UCI mapping file should be treated as the reference for identifier meanings.

6. Add an age-group midpoint
The `age` field is supplied as ten-year bands. The script adds `age_midpoint` and assigns values 5, 15, 25, …, 95 to the corresponding bands.

Why this step matters: A numeric midpoint makes it easier to sort age bands and display their order in charts or grouped analysis.

Exploratory Data Analysis (EDA):
Established baseline readmission rates by age, admission type, and diagnosis category.

Why compare rates as well as counts?
Counts show how many encounters belong to each group, while rates show the proportion of that group with the outcome. A group can have a high number of readmissions simply because it contains many encounters.
Looking at both the denominator and the rate helps prevent that volume effect from being mistaken for a higher likelihood of readmission.

Advanced SQL Analysis:
The project also uses SQL techniques to make the analysis more structured and accessible.
Common Table Expressions (CTEs):
The `patient_risk_base` CTE selects relevant patient and encounter attributes and creates a binary indicator, `is_readmitted_30`, equal to 1 when `readmitted = '<30'` and 0 otherwise.

Purpose: A reusable base dataset simplifies later calculations and makes the outcome definition explicit. 

Window functions: RANK()
The medication-ranking query applies `RANK()` partitioned by `age_midpoint` and ordered by `num_medications` descending.

Purpose: It ranks encounters by medication count within each age band, allowing comparisons within rather than across age groups.

Window functions: NTILE(4)
The quartile query divides records into four groups according to `number_inpatient`, sorted in descending order.

Purpose: It segments records by prior inpatient utilization. With descending order, quartile 1 contains the highest values of `number_inpatient`.

Business-friendly categories using `CASE`:
The script creates readable tiers for:
Medication burden: Low (10 or fewer), Medium (11–20), and High (more than 20).
Diagnosis complexity: Low (5 or fewer), Moderate (6–9), and High (more than 9).

Purpose: These labels make numeric fields easier to communicate to non-technical stakeholders. The thresholds are project-defined rules, not official clinical severity standards.

Primary diagnosis grouping:
The diagnosis query uses `diag_1` to classify selected ICD-9 ranges into Diabetes, Circulatory, Respiratory, Digestive, Genitourinary, Injury, and Other. It then returns categories whose `<30` readmission rate is above the overall average for records included in that diagnosis query.

Purpose: This highlights diagnosis categories that may deserve more detailed investigation.

Analytical Findings:
1. Readmission by primary diagnosis category
The diagnosis query returned categories whose readmission rate was above the average for the diagnosis records included in the query.
Finding: Injury has the highest observed 30-day readmission rate among the categories returned (10.78%), followed by circulatory conditions (9.69%) and diabetes (9.12%).
Analytical reasoning:The result suggests that these primary-diagnosis groups may warrant additional investigation into patient complexity, coexisting conditions, treatment plans, and post-discharge support. Business recommendation: Consider a deeper review of discharge-planning and follow-up processes for patients in these diagnosis groups.

2. Medication change and 30-day readmission
Finding: The group marked `Ch` has a 0.84 percentage-point higher observed 30-day readmission rate than the group marked `No`.
Analytical reasoning: A medication change may occur because treatment needs or patient conditions are more complex. The higher rate in the change group does not mean the change caused readmission; patient condition and other confounding factors may explain the difference.
Business recommendation: Use the medication-change indicator as a prompt to review medication reconciliation, patient counselling, and follow-up planning—not as evidence that medication changes should be avoided. 

3. Readmission by discharge disposition
Observation: The two highest displayed rates belong to transfer-to-rehabilitation (26%, 1,410 records) and another type of inpatient care (20%, 913 records). These groups are much smaller than the home-discharge group (44,317 records), so both the denominator and the rate should be considered.
Business recommendation: Review care-transition processes for patients transferred to rehabilitation or another inpatient care setting, but do not rank facilities or make policy decisions from the current truncated rates.

 4. HbA1c result and 30-day readmission
A1C testing during the stay both align with the original clinical research question this dataset was collected to investigate.

Conclusion:
In the selected 69,973-record, 6,277 records (8.97%) are labelled as readmitted within 30 days. The `[80-90)` age band has the highest observed age-specific rate (10.76%), while `[70-80)` has the largest number of early readmissions (1,817). Among the primary-diagnosis categories returned by the above-average query, injury has the highest rate (10.78%), followed by circulatory conditions (9.69%) and diabetes (9.12%). Encounters marked with a diabetic medication change show a rate of 9.43%, compared with 8.59% for those without a change; this is an observed association, not proof of causation.

These findings suggest areas for further operational review, including transitions for older patients, care planning for selected diagnosis groups, medication reconciliation, and data quality. 

Acknowledgements and Citation:
Dataset: Clore, J., Cios, K., DeShazo, J., & Strack, B. (2014). Diabetes 130-US Hospitals for Years 1999–2008. UCI Machine Learning Repository. https://doi.org/10.24432/C5230J







