# The chemotherapy example's code of "Value of Information for Healthcare Decision-Making": a file name in the wrong case

The model run of the book's chemotherapy example sources `02_data/01_data_inputs.R`, but the file is `02_data/01_Data_Inputs.R`, so the script cannot be sourced on a case-sensitive file system, such as most Linux systems use.

**Where:** the code of the book's chemotherapy example (Heath A, Kunst N, Jackson C, eds. *Value of Information for Healthcare Decision-Making*. Chapman and Hall/CRC; 2024. https://doi.org/10.1201/9781003156109), as voi 1.0.3 installs it in its folder `Chemotherapy_Book`: line 7 of `04_analysis/01_model_run.R`, which every later analysis script sources, directly or through `04_analysis/02_baseline_model_output.R`.

**Observed:** sourcing the model run, or any analysis script after it, stops at the file `02_data/01_data_inputs.R`, which does not exist under that name on a case-sensitive file system.

**Expected:** the script names the file as it is, `02_data/01_Data_Inputs.R` (or the file is renamed to match).

**How PExEasy handled it:** we needed the samples' parameters, which voi's data `chemo_cea_501` do not hold, to check PExEasy's EVPPI against voi's plots vignette. Our cross-check therefore sources the book's files one by one (`02_data/01_Data_Inputs.R`, `02_data/02_Assumption_Inputs.R`, `03_R/01_misc_functions.R` and `03_R/02_model_functions.R`), draws the parameters with `generate_psa_parameters(5000)` after `set.seed(123)`, as the model run does, and runs `calculate_costs_effects()` for each sample. This gives `chemo_cea_501`'s effects and costs within 1.1e-14 and 6.8e-13, and voi's `evppi()` on these parameters gives the stored EVPPI within 3.2e-12: apart from the file name, the code reproduces voi's data to within rounding.

Thank you for the book and for publishing its code: it made this check possible, and it is a clear, reusable example of a value of information analysis.

the PExEasy project (https://pexeasy.ipen.page), support@ipen.page
