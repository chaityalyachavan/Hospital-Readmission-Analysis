
---CREAT DATABASE
CREATE DATABASE hospital_readmissions;
USE hospital_readmissions;

---CHECK TOTAL ROWS
SELECT COUNT(*)
FROM diabetic_data_raw;

SELECT Top 10 * FROM
diabetic_data_raw;

-- DATA CLEANING
-- STEP 1
---CHECK DATATYPE OF COLUMN AND IS_NULLABLE VALUE
SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'diabetic_data_raw'
AND COLUMN_NAME = 'weight'
or COLUMN_NAME = 'payer_code'
or COLUMN_NAME = 'diag_1'
or COLUMN_NAME = 'diag_2'
or COLUMN_NAME = 'diag_3'
or COLUMN_NAME = 'medical_specialty'
or COLUMN_NAME = 'race';

---SET IS_NULLABLE VALUE AS YES
ALTER TABLE diabetic_data_raw
ALTER COLUMN weight VARCHAR(50) NULL

ALTER TABLE diabetic_data_raw
ALTER COLUMN payer_code VARCHAR(50) NULL;

ALTER TABLE diabetic_data_raw
ALTER COLUMN diag_1 VARCHAR(50) NULL

ALTER TABLE diabetic_data_raw
ALTER COLUMN diag_2 VARCHAR(50) NULL

ALTER TABLE diabetic_data_raw
ALTER COLUMN diag_3 VARCHAR(50) NULL;

ALTER TABLE diabetic_data_raw
ALTER COLUMN medical_specialty VARCHAR(50) NULL;

ALTER TABLE diabetic_data_raw
ALTER COLUMN race VARCHAR(50) NULL;

---CONVERT PLACEHOLDER QUESTION MARKS INTO ACTUAL NULL VALUES
UPDATE diabetic_data_raw
SET race = NULLIF(race, '?'),
	weight = NULLIF(weight, '?'),
    payer_code = NULLIF(payer_code, '?'),
    medical_specialty = NULLIF(medical_specialty, '?'),
    diag_1 = NULLIF(diag_1, '?'),
    diag_2 = NULLIF(diag_2, '?'),
    diag_3 = NULLIF(diag_3, '?');


---CHECKING PERCENTAGE OF MISSING DATA
SELECT
    CAST(COUNT(CASE WHEN weight IS NULL THEN 1 END) * 100/ COUNT(*)AS DECIMAL(10,1)) 
    AS missing_weight_percentage,
    CAST(COUNT(CASE WHEN payer_code IS NULL THEN 1 END) * 100/COUNT(*) AS DECIMAL(10,1))
    AS missing_missing_payer_percentage,
    CAST(COUNT(CASE WHEN medical_specialty IS NULL THEN 1 END) * 100/COUNT(*) AS DECIMAL(10,1))
    AS missing_missing_medical_specialty
FROM diabetic_data_raw;

-- STEP 2
---CHECK EACH PATIENT ENTRY WHO HAS BEEN ENCOUNTER MORE THAN 1 TIME

SELECT 
	patient_nbr, 
    COUNT(*) as encounter_count
FROM diabetic_data_raw
GROUP BY patient_nbr
HAVING COUNT(*) >1 
ORDER BY encounter_count DESC;

---CHECK FIRST ENCOUNTER ID FOR EACH PATIENT
SELECT 
	patient_nbr, 
    MIN(encounter_id) as first_encounter
FROM diabetic_data_raw
GROUP BY patient_nbr

---JOIN THE ABOVE TABLE WHICH HAVING DATA OF FIRST ENCOUNTER OF PATIENT.
SELECT t.*
INTO diabetic_data_dedup
FROM diabetic_data_raw AS t
INNER JOIN
(
    SELECT
        patient_nbr,
        MIN(encounter_id) AS first_encounter
    FROM diabetic_data_raw
    GROUP BY patient_nbr
) AS first_enc
ON t.patient_nbr = first_enc.patient_nbr
AND t.encounter_id = first_enc.first_encounter;

select count(*) from diabetic_data_dedup;

select count(*) FROM diabetic_data_raw;

----- STEP 3
---extracting the data where there is no chance to readmit the patients. 
SELECT 
	discharge_disposition_id, 
    COUNT(*) as encounter_count
FROM diabetic_data_raw
GROUP BY discharge_disposition_id
ORDER BY encounter_count DESC;

--above query provide the dischange_disposition_id now we need to check the meaning of that ID
SELECT * FROM ids_mapping_raw

--Rename the column name from column2 to description
EXEC sp_rename
    'dbo.ids_mapping_raw.column2',
    'description',
    'COLUMN';

EXEC sp_help 'ids_mapping_raw';


SELECT *
FROM ids_mapping_raw
WHERE description LIKE '%hospice%'
   OR description LIKE '%expired%'
   OR description LIKE '%deceased%';

---11,13,14,19,10,21,26

---deleting the IDs
DELETE FROM diabetic_data_dedup 
WHERE discharge_disposition_id IN (11, 13, 14, 19, 20, 21, 26);

select * from diabetic_data_dedup

-- STEP 4
SELECT * FROM ids_mapping_raw;

CREATE TABLE discharge_disposition_map (
	discharge_disposition_id INT, 
    description VARCHAR(150));

CREATE TABLE admission_source_map (
	admission_source_id INT, 
    description VARCHAR(150));

CREATE TABLE admission_type_map (
    admission_type_id INT PRIMARY KEY,
    description VARCHAR(100));


EXEC sp_help discharge_disposition_map;
EXEC sp_help admission_source_map;

INSERT INTO discharge_disposition_map (discharge_disposition_id, description) VALUES
(1, 'Discharged to home'),
(2, 'Discharged/transferred to another short term hospital'),
(3, 'Discharged/transferred to SNF'),
(4, 'Discharged/transferred to ICF'),
(5, 'Discharged/transferred to another type of inpatient care institution'),
(6, 'Discharged/transferred to home with home health service'),
(7, 'Left AMA'),
(8, 'Discharged/transferred to home under care of Home IV provider'),
(9, 'Admitted as an inpatient to this hospital'),
(10, 'Neonate discharged to another hospital for neonatal aftercare'),
(11, 'Expired'),
(12, 'Still patient or expected to return for outpatient services'),
(13, 'Hospice / home'),
(14, 'Hospice / medical facility'),
(15, 'Discharged/transferred within this institution to Medicare approved swing bed'),
(16, 'Discharged/transferred/referred another institution for outpatient services'),
(17, 'Discharged/transferred/referred to this institution for outpatient services'),
(18, 'NULL'),
(19, 'Expired at home. Medicaid only, hospice.'),
(20, 'Expired in a medical facility. Medicaid only, hospice.'),
(21, 'Expired, place unknown. Medicaid only, hospice.'),
(22, 'Discharged/transferred to another rehab fac including rehab units of a hospital.'),
(23, 'Discharged/transferred to a long term care hospital.'),
(24, 'Discharged/transferred to a nursing facility certified under Medicaid but not certified under Medicare.'),
(25, 'Not Mapped'),
(26, 'Unknown/Invalid'),
(27, 'Discharged/transferred to a federal health care facility.'),
(28, 'Discharged/transferred/referred to a psychiatric hospital of psychiatric distinct part unit of a hospital'),
(29, 'Discharged/transferred to a Critical Access Hospital (CAH).');

INSERT INTO admission_source_map (admission_source_id, description) VALUES
(1, 'Physician Referral'),
(2, 'Clinic Referral'),
(3, 'HMO Referral'),
(4, 'Transfer from a hospital'),
(5, 'Transfer from a Skilled Nursing Facility (SNF)'),
(6, 'Transfer from another health care facility'),
(7, 'Emergency Room'),
(8, 'Court/Law Enforcement'),
(9, 'Not Available'),
(10, 'Transfer from critial access hospital'),
(11, 'Normal Delivery'),
(12, 'Premature Delivery'),
(13, 'Sick Baby'),
(14, 'Extramural Birth'),
(15, 'Not Available'),
(17, 'NULL'),
(18, 'Transfer From Another Home Health Agency'),
(19, 'Readmission to Same Home Health Agency'),
(20, 'Not Mapped'),
(21, 'Unknown/Invalid'),
(22, 'Transfer from hospital inpt/same fac reslt in a sep claim'),
(23, 'Born inside this hospital'),
(24, 'Born outside this hospital'),
(25, 'Transfer from Ambulatory Surgery Center'),
(26, 'Transfer from Hospice'); 

INSERT INTO admission_type_map (admission_type_id, description) VALUES
(1, 'Emergency'),
(2, 'Urgent'),
(3, 'Elective'),
(4, 'Newborn'),
(5, 'Not Available'),
(6, 'NULL'),
(7, 'Trauma Center'),
(8, 'Not Mapped');

SELECT * FROM discharge_disposition_map;
SELECT * FROM admission_source_map;
SELECT * FROM admission_type_map;


-- STEP 5
SELECT top 20 * FROM diabetic_data_dedup;

---Adding a new age_midpoint column to convert age brackets into numeric midpoints

ALTER TABLE diabetic_data_dedup 
ADD age_midpoint INT


UPDATE diabetic_data_dedup
SET age_midpoint = CASE 
WHEN age = '[0-10)' THEN 5
WHEN age = '[10-20)'THEN 15
WHEN age = '[20-30)'THEN 25
WHEN age = '[30-40)'THEN 35
WHEN age = '[40-50)'THEN 45
WHEN age = '[50-60)'THEN 55
WHEN age = '[60-70)'THEN 65
WHEN age = '[70-80)'THEN 75
WHEN age = '[80-90)'THEN 85
WHEN age = '[90-100)'THEN 95
END;

-- EXPLORATORY ANALYSIS
---Readmission Breakdown: Calculated the percentage of patients readmitted in <30 days vs. >30 days vs. not at all
SELECT readmitted, 
COUNT(*) as encounter_count, 
CAST (COUNT(*) * 100 / (SELECT COUNT(*) FROM diabetic_data_dedup) AS decimal(10,1) ) as pct_of_total 
FROM diabetic_data_dedup
GROUP BY readmitted
ORDER BY encounter_count DESC;

---Analyzed readmission rates by age groups
SELECT age, age_midpoint, 
COUNT(*) as total_encounters, 
SUM(CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END) as readmitted_under_30,
CAST(100 * SUM(CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END) / COUNT(*) as decimal(10,1)) as readmission_rate_pct
FROM diabetic_data_dedup
GROUP BY age, age_midpoint
ORDER BY age_midpoint;

--Analyzed readmission rates by admission types 
SELECT
m.description as admission_type, 
COUNT(*) as total_encounters, 
CAST(100 * SUM(CASE WHEN d.readmitted = '<30' THEN 1 ELSE 0 END)/ COUNT(*) as decimal(10,1)) as readmission_rate_pct
FROM diabetic_data_dedup AS d
JOIN admission_source_map AS m
ON d.admission_type_id = m.admission_source_id
GROUP BY m.description
ORDER BY readmission_rate_pct DESC;

-----Analyzed readmission rates by discharge types 
SELECT
m.description as discharge_type, 
COUNT(*) as total_encounters, 
CAST(100 * SUM(CASE WHEN d.readmitted = '<30' THEN 1 ELSE 0 END) / COUNT(*) as decimal(10,1)) as readmission_rate_pct
FROM diabetic_data_dedup AS d
JOIN discharge_disposition_map AS m
ON d.discharge_disposition_id = m.discharge_disposition_id
GROUP BY m.description
ORDER BY readmission_rate_pct DESC;

SELECT
    m.description AS admission_type,
    COUNT(*) AS total_encounters,
    CAST(
        100 * SUM(CASE WHEN d.readmitted = '<30' THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS readmission_rate_pct
FROM diabetic_data_dedup AS d
JOIN admission_type_map AS m
    ON d.admission_type_id = m.admission_type_id
GROUP BY m.description
ORDER BY readmission_rate_pct DESC;

-- ADVANCED TECHNIQUES

WITH patient_risk_base AS(
SELECT encounter_id, 
patient_nbr, 
age_midpoint, 
time_in_hospital, 
num_medications, 
num_lab_procedures, 
number_diagnoses, 
number_inpatient, 
number_emergency, 
number_outpatient, 
diag_1, 
readmitted, 
CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END AS is_readmitted_30
FROM diabetic_data_dedup)

Select TOP 50 * from patient_risk_base

---medication burden within their respective age groups.
WITH patient_risk_base AS (
SELECT encounter_id, 
age_midpoint, 
num_medications, 
readmitted, 
CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END AS is_readmitted_30
FROM diabetic_data_dedup)

SELECT Top 50 encounter_id, 
age_midpoint, 
num_medications, 
RANK() OVER (PARTITION BY age_midpoint ORDER BY num_medications DESC) as med_rank_age_group
FROM patient_risk_base
ORDER BY age_midpoint, med_rank_age_group


--Spliting the entire population to the highest risk group
WITH patient_risk_base AS (
SELECT encounter_id, 
number_inpatient, 
readmitted, 
CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END AS is_readmitted_30
FROM diabetic_data_dedup)

SELECT encounter_id, 
number_inpatient, 
NTILE(4) OVER (ORDER BY number_inpatient DESC) as risk_quartile
FROM patient_risk_base;

-- converting number input into text fomat so non-technical team can understand 
SELECT encounter_id, 
num_medications, 
CASE
	WHEN num_medications <= 10 THEN 'Low'
    WHEN num_medications BETWEEN 11 AND 20 THEN 'Medium'
    ELSE 'HIGH'
END AS medication_burden_tier, 
CASE
    WHEN number_diagnoses <= 5 THEN 'Low Complexity'
    WHEN number_diagnoses BETWEEN 6 AND 9 THEN 'Moderate Complexity'
    ELSE 'High Complexity'
END AS diagnosis_complexity_tier
FROM diabetic_data_dedup;

---diag_1
---List of ICD-9 codes 001–139: infectious and parasitic diseases
---List of ICD-9 codes 140–239: neoplasms
---List of ICD-9 codes 240–279: endocrine, nutritional and metabolic diseases, and immunity disorders
---List of ICD-9 codes 280–289: diseases of the blood and blood-forming organs
---List of ICD-9 codes 290–319: mental disorders
---List of ICD-9 codes 320–389: diseases of the nervous system and sense organs
---List of ICD-9 codes 390–459: diseases of the circulatory system
---List of ICD-9 codes 460–519: diseases of the respiratory system
---List of ICD-9 codes 520–579: diseases of the digestive system
---List of ICD-9 codes 580–629: diseases of the genitourinary system
---List of ICD-9 codes 630–679: complications of pregnancy, childbirth, and the puerperium
---List of ICD-9 codes 680–709: diseases of the skin and subcutaneous tissue
---List of ICD-9 codes 710–739: diseases of the musculoskeletal system and connective tissue
---List of ICD-9 codes 740–759: congenital anomalies
---List of ICD-9 codes 760–779: certain conditions originating in the perinatal period
---List of ICD-9 codes 780–799: symptoms, signs, and ill-defined conditions
---List of ICD-9 codes 800–999: injury and poisoning
---List of ICD-9 codes E and V codes: external causes of injury and supplemental classification

WITH diag_categorized AS (
SELECT encounter_id, readmitted, 
CASE
    WHEN diag_1 LIKE '250%' THEN 'Diabetes'
    WHEN TRY_CONVERT(INT, LEFT(LTRIM(RTRIM(diag_1)),3)) BETWEEN 390 AND 459 THEN 'Circulatory'
	WHEN TRY_CONVERT(INT, LEFT(LTRIM(RTRIM(diag_1)),3)) BETWEEN 460 AND 519 THEN 'Respiratory'
    WHEN TRY_CONVERT(INT, LEFT(LTRIM(RTRIM(diag_1)),3)) BETWEEN 520 AND 579 THEN 'Digestive'
    WHEN TRY_CONVERT(INT, LEFT(LTRIM(RTRIM(diag_1)),3)) BETWEEN 580 AND 629 THEN 'Genitourinary'
    WHEN TRY_CONVERT(INT, LEFT(LTRIM(RTRIM(diag_1)),3)) BETWEEN 800 AND 999 THEN 'Injury'
	ELSE 'Other'
END AS diagnosis_cateogry, 
CASE 
    WHEN readmitted = '<30' THEN CAST( 1 AS DECIMAL (10,4))
    ELSE CAST (0 AS DECIMAL (10,4))
END AS is_readmitted_30
FROM diabetic_data_dedup
WHERE diag_1 IS NOT NULL)

SELECT diagnosis_cateogry,
COUNT(*) AS total_encounters,
SUM(is_readmitted_30) AS readmitted_within_30,
CAST(AVG(is_readmitted_30) * 100 AS DECIMAL(10,2)) AS readmission_rate_pct
FROM diag_categorized
GROUP BY diagnosis_cateogry
HAVING AVG(is_readmitted_30) >
( SELECT AVG(is_readmitted_30) 
FROM diag_categorized)
ORDER BY readmission_rate_pct DESC;


-- KEY FINDINGS

-- Finding 1. Top diagnosis categories driving readmission

-- Finding 2. Does a medication change at discharge affect readmission?
SELECT [change],
COUNT(*) AS total_encounters,
CAST(100* SUM(
CASE
    WHEN readmitted = '<30' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(10,2)) AS readmission_rate_pct
FROM diabetic_data_dedup
GROUP BY [change];

-- Finding 3. Discharge disposition impact
Select * from diabetic_data_dedup
Select * from discharge_disposition_map

SELECT
m.description as discharge_disposition, 
COUNT(*) AS total_encounters, 
CAST (100 * SUM(CASE
WHEN d.readmitted = '<30' THEN 1 ELSE 0 END) /COUNT(*) AS DECIMAL (10,2))  AS readmission_rate_pct
FROM diabetic_data_dedup as d
JOIN discharge_disposition_map as m
ON d.discharge_disposition_id = m.discharge_disposition_id
GROUP BY m.description
HAVING COUNT(*) > 100
ORDER BY readmission_rate_pct DESC;

-- Finding 4. A1C testing and readmission

SELECT
A1Cresult, 
COUNT(*) as total_encounters, 
CAST (100 * SUM(CASE
WHEN readmitted = '<30' THEN 1 ELSE 0 END)  /COUNT(*) AS DECIMAL (10,2))  AS readmission_rate_pct	
FROM diabetic_data_dedup
GROUP BY A1Cresult;



