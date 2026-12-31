# hesim vignette "Partitioned survival models": medical costs matched to the states in alphabetical order

In the vignette "Partitioned survival models", the medical costs of the regression on `state_name` reach the model's states in the alphabetical order of their names, so that each state takes another state's cost.

**Where:** hesim 0.5.8, vignette "Partitioned survival models": the medical cost model, `create_StateVals()` of `lm(costs ~ female + state_name, data = psm4_exdata$costs$medical)`.

**Observed:** the regression's states are named state1 to state3, and hesim matches them to the model's state names, "Progression free (1st line)", "Progression free (2nd line)" and "Progressed (2nd line)", in alphabetical order. As "Progressed (2nd line)" sorts first, the first state takes state2's cost, the second state takes state3's, and the third takes state1's.

**Expected:** each state its own cost: state1's for the first state, and so on, as the vignette intends.

**How PExEasy handled it:** PExEasy's example `lines_psm`, a model of this vignette, gives each state its own cost, and its help says why its medical costs differ from hesim's. To compare, our cross-check gives PExEasy hesim's order; the costs, QALYs and life years of the vignette's three patients under the three strategies then agree within one part in a million. The undiscounted QALYs, life years and drug costs, which the order does not affect, equal hesim's.

Thank you for hesim: its vignettes are among PExEasy's references, and its individual-level hip replacement vignette revealed a problem in the random numbers of the simulation engine that PExEasy uses.

the PExEasy project (https://pexeasy.ipen.page), support@ipen.page
