# Sources for what the pages say about other kinds of tool

A reference file of the side chat on the homepage (branch `claude/side-homepage`). It is not meant to be read from start to finish. It keeps the exact published sentences behind what the homepage and the Why PExEasy page say about spreadsheets, programming languages and licensed programs, so that nobody has to search for them again. The story and the copy are in `notes/side-homepage.md`.

## How to use this file

- **Section 1** takes each sentence of ours about another kind of tool and names the sources behind it. It also lists the sentences that were dropped because no source backs them.
- **Section 2** lists the 20 sources, each with its full reference, its DOI and its exact sentences.
- **Section 3** holds the facts that come from our own surveys of the tools: licences, prices, installation, sharing, and what HTA bodies accept.
- **Section 4** says what the sources do not say. Read it before making a claim stronger.
- **Section 5** names sources that are known but have not been checked, and **section 6** records the searches.

How the quotations were checked: all 64 quotations in section 2 are word for word. On 29 December 2026 a script compared each one with the article's record in PubMed (its abstract) or, where marked "full text", with the free full text in PubMed Central, and every one was found. Two things only were changed: curly quotation marks became straight ones, and reference numbers inside a sentence were left out. The script was a working file and is not kept. A quotation that is edited by hand later should be compared with its source again.

Rules for using these on the site:

1. Give the source and its DOI with every statement taken from it.
2. The owner's rule is to name kinds of software, never products. A quotation marked "names a product" or "names products" is put in our own words, by kind, on public pages. Excel and R may be named, because the kinds are called "Excel or other spreadsheets" and "R or other programming languages".
3. Say only what the sentence says. "May", "can" and "often" in a source stay "may", "can" and "often" in our text.
4. Quote a sentence or two, never a whole abstract.

## 1. Our sentences and what backs each

The wording here is the wording of the homepage cards after this check (29 December 2026). The Why PExEasy page says the same at greater length, with the references.

### 1.1 Excel or other spreadsheets

**Good at: "Familiar to almost every modeller, quick for a simple model, and the file many HTA bodies expect."**

- Familiar: S4 ("wide familiarity, accessibility and perceived transparency"), S3 ("an intuitive spreadsheet interface"), S5 and S7 (models are commonly, traditionally built in it).
- Quick for a simple model: S1 ("may be sufficient for relatively simple analyses"), S2 ("good programs for educational purposes and for producing the types of analyses typically required by health technology assessment agencies").
- The file many HTA bodies expect: our first survey's note in section 3.2; S7 lists the formats one body accepts.
- For fairness, also S8: a spreadsheet model is transparent "in the sense that the calculations are presented in the worksheets"; and S6: heterogeneity, time-dependent transitions and the value of information are "currently performed" in spreadsheets.

**The catch, first sentence: "Fine for a simple model. For a complex one, a paper in Value in Health says such tools 'put unnecessary constraints on the analysis that may ultimately limit its credibility and relevance'."**

- The quotation is S1, and "these tools" there means specialised commercial software and spreadsheets together.
- The same point in other words: S3 (training in other tools "is worthwhile for more complex models"), S2 (the advantages of programming languages "become increasingly valuable when more complex analyses are required"), S5 (other software "is better suited to more complex problems, methods, and data"), S4 ("may be better met by the programming language R"), S7.

**The catch, second sentence: "A reader may have to trace the logic cell by cell; patient-level simulations can take very long or become infeasible; the value of information needs macros or other software."**

- Cell by cell: S8 ("for a reader to understand the model structure in more complex models, they may be required to trace the model calculations cell-by-cell"); S6 (links between sheets "can be opaque, unless thoroughly annotated").
- Patient-level simulations: S7 ("can take a very long time to run or become computationally infeasible"); S10 (speed).
- The value of information: S6 (in the spreadsheet the outer loop of the partial value of information "is performed in Visual Basic for Applications", at one threshold at a time, about 11 times slower); S7 (the value of sample information "can hardly be implemented at all", or relies "on exporting results from other programs"); S11 (spreadsheets allow "programming using Visual Basic for Application code"); section 3.1 (add-ins are sold to add simulation to a spreadsheet).

**On the Why page only: "Published comparisons find script-based models more transparent, more reproducible and better suited to complex analyses."**

- S1 ("transparent and reproducible"), S2 ("efficiency and transparency advantages"), S5 ("improved reproducibility and transparency"), S6 ("higher efficiency, transparency and adaptability"), S10 ("more transparent models and reproducible results"), S11 ("model documentation, and analysis reproducibility").
- Read with S4's conclusion: the right software depends on the audience, the complexity, the updates and the run time.

### 1.2 R or other programming languages and their packages

**Good at: "Flexible, transparent and reproducible, free, with the newest methods."**

- S1 (clinically realistic, uncertainty, "transparent and reproducible", "reusable and adaptable"), S11 ("freely available, cross-platform compatible, and open source"), S10, S16 (source code as "the best way to ensure reproducibility").

**The catch: "Only for people who program. For many modellers, coding a model 'can be a large jump', a published tutorial says, and a reviewer has to know the language to check the model."**

- Only for people who program: S7 ("lacks a simple point and click user interface and therefore requires some programming ability"), S5 (adoption "is highly dependent on the ability of the health economic modeller to understand, learn, and apply programming-type skills").
- A large jump: S5, exactly: "R is likely to be less familiar than MS Excel for many modellers and so coding a cost-effectiveness model in R can be a large jump." Note "many modellers", not "most". Also S8 ("a steep learning curve") and S7 (the switch may "seem daunting"; "the challenge of up-skilling").
- A reviewer has to know the language: S8 ("a user or reviewer is required to have knowledge of the language in order to validate, use, or adapt the model"); S16 ("few parties have the skills and resources to review critically or use models, even if they are openly released").

**On the Why page only: code needs good practice too.**

- S9 ("code is often neither well documented nor systematically organized"; "many decision modelers are not formally trained in computer programming"), S17 (authors who declined to share code named the need to document and improve it), S11 ("the lack of a graphical user interface that helps decision analysts to visualize their mathematical models").

### 1.3 Licensed point-and-click desktop programs

**Good at: "No programming for standard models; polished and long established, with training and support."**

- S8 ("the benefit of allowing easy model development and use"), S3 ("Ease of implementation was best" in the licensed decision-analysis program), S9 ("a graphical interface that allows a user to point-and-click their way through an analysis"), S2 (good for teaching and for the analyses HTA bodies typically require). Vendor support and training: section 3.1.

**The catch: "A paid licence and an installation for everyone who builds models. To open a model, others need the program or the vendor's own sharing service."**

- A paid licence: the list prices in section 3.2; S2 compares "the cost of each program to academic users and commercial users".
- An installation: the platforms in section 3.2.
- To open a model: S9 ("proprietary software is required to view/operate the model, which may limit access to those with active licenses and installations"). Section 3.1 shows that four of the six licensed point-and-click tools in our survey document, in full or in part, a way to share a model with people who have no licence, which is why the sentence says "or the vendor's own sharing service".

**On the Why page only, each with its source named in the text:**

- S1: the constraint on complex analyses applies to specialised commercial software as well as to spreadsheets.
- S8: such software "can lack transparency".
- S9: "any manual point-and-click steps are not captured or recorded". This is the authors' general statement about such software. Before it is written as a fact about today's programs, check what each documents (history, logs, scripting).
- S10: the output is limited to what the program generates.

### 1.4 Sentences that were dropped, and why

- **"Errors are easy to make and hard to find" (of spreadsheets), drafts 2 and 3.** No source here measures this for spreadsheet models in health economics. What exists: technical errors are common in the models companies submit (S12), most models are spreadsheets (S1, S4, S5, S7), and a reader may have to trace a complex one cell by cell (S8). S12 does not say which software its models used, so the two facts are set side by side on the Why page, never joined.
- **"Spreadsheet models are less robust than script-based ones."** Not written anywhere. No head-to-head measurement was found (section 4).
- **"Files that usually open only in the same program" (of licensed programs), drafts 2 and 3.** Too strong: section 3.1 shows vendors' own ways of sharing a model with people who have no licence.
- **"A large jump for most modellers", draft 3.** The source says "many modellers" (S5).
- **"They were not made for complex models" (of spreadsheets), draft 3.** Our own inference. Replaced by what S1 says in its own words.

### 1.5 What PExEasy does about each published limit

For the Why PExEasy page. Each line names a limit in a source's own words, what PExEasy does about it, and where a reader can check.

| The published limit | Source | What PExEasy does | Where to check |
|---|---|---|---|
| R "requires some programming ability"; coding a model "can be a large jump" | S7, S5 | The model is built by pointing and clicking, or by answering plain questions | The app |
| "a user or reviewer is required to have knowledge of the language in order to validate, use, or adapt the model" | S8 | A reviewer opens the model file in a browser, reruns it and compares two versions, with no language to learn | The app; the features page |
| "any manual point-and-click steps are not captured or recorded" | S9 | The model is one file holding every input and formula, and every result comes with the R script that rebuilds it | Save and export; the page for R users |
| access limited "to those with active licenses and installations" | S9 | Free, nothing to install; a link opens a model | The homepage |
| a reader "may be required to trace the model calculations cell-by-cell"; links between sheets "can be opaque" | S8, S6 | Inputs are named parameters, formulas sit in one table, the structure is drawn as a diagram, and the checks run as you type | The features page |
| patient-level simulations "can take a very long time to run or become computationally infeasible"; the value of sample information "can hardly be implemented at all" | S7 | Both are built in. The honest limit: a very large simulation runs faster in R on a desktop than in a browser, and the same model runs there | The examples; "When another tool is the better choice" |
| "the lack of a graphical user interface that helps decision analysts to visualize their mathematical models" | S11 | The diagram is drawn as the model is built | The app |
| "a concern about deploying highly sensitive data and methods to an external server" | S7 | R runs inside the web page; the model is not uploaded | The homepage; the About page |
| "code is often neither well documented nor systematically organized" | S9 | The R script is written by the app, in one fixed layout | The page for R users |
| "Double implementation is a practicable validation technique that should be conducted to ensure correct model implementation" | S3 | 7,354 results agree with 11 established R packages | The validation article |

## 2. The sources and their exact sentences

By kind of tool: spreadsheets S1 to S8, S10, S11, S19, S20; code S1, S5, S7 to S11, S16, S17; licensed programs S1 to S3, S8 to S10; errors in models S12 to S15; open models S15 to S18.

### S1. Incerti 2019

Incerti D, Thom H, Baio G, Jansen JP. R You Still Using Excel? The Advantages of Modern Software Tools for Health Technology Assessment. Value Health 2019;22(5):575-579. [doi:10.1016/j.jval.2019.01.003](https://doi.org/10.1016/j.jval.2019.01.003). PubMed 31104737.

A commentary by four authors who build models in code. The strongest published statement of the limits of spreadsheets and of specialised commercial software.

- "Historically, these models have been developed with specialized commercial software (such as TreeAge) or more commonly with spreadsheet software (almost always Microsoft Excel)." (abstract; spreadsheets, licensed programs; names a product)
- "Although these tools may be sufficient for relatively simple analyses, they put unnecessary constraints on the analysis that may ultimately limit its credibility and relevance." (abstract; spreadsheets, licensed programs: the limit)
- "In contrast, modern programming languages such as R, Python, Matlab, and Julia facilitate the development of models that are (i) clinically realistic, (ii) capable of quantifying decision uncertainty, (iii) transparent and reproducible, and (iv) reusable and adaptable." (abstract; code: the strength)

### S2. Hollman 2017

Hollman C, Paulden M, Pechlivanoglou P, McCabe C. A Comparison of Four Software Programs for Implementing Decision Analytic Cost-Effectiveness Models. Pharmacoeconomics 2017;35(8):817-830. [doi:10.1007/s40273-017-0510-8](https://doi.org/10.1007/s40273-017-0510-8). PubMed 28488257.

A comparison of four programs (a licensed decision-analysis program, a spreadsheet and two programming languages) on transparency and validation, learning curve, capability, speed and cost.

- "We find that, whilst Microsoft Excel and TreeAge Pro are good programs for educational purposes and for producing the types of analyses typically required by health technology assessment agencies, the efficiency and transparency advantages of programming languages such as MATLAB and R become increasingly valuable when more complex analyses are required." (abstract; all three kinds; names products)
- "We also consider the cost of each program to academic users and commercial users." (abstract; cost)

### S3. Menn and Holle 2009

Menn P, Holle R. Comparing three software tools for implementing markov models for health economic evaluations. Pharmacoeconomics 2009;27(9):745-53. [doi:10.2165/11313760-000000000-00000](https://doi.org/10.2165/11313760-000000000-00000). PubMed 19757868.

One Markov model built three times: in a licensed decision-analysis program, in a spreadsheet and in a general simulation program.

- "Ease of implementation was best in TreeAge, whereas Arena offered the highest flexibility." (abstract; licensed programs: the strength; names products)
- "Excel offers an intuitive spreadsheet interface, but the acquisition of and the training in TreeAge or Arena is worthwhile for more complex models." (abstract; spreadsheets: strength and limit; names products)
- "Double implementation is a practicable validation technique that should be conducted to ensure correct model implementation." (abstract; validation)

### S4. Hart 2020

Hart R, Burns D, Ramaekers B, et al. R and Shiny for Cost-Effectiveness Analyses: Why and When? A Hypothetical Case Study. Pharmacoeconomics 2020;38(7):765-776. [doi:10.1007/s40273-020-00903-9](https://doi.org/10.1007/s40273-020-00903-9). PubMed 32236891.

The same cost-effectiveness model built twice, in a spreadsheet and in R with a point-and-click front. Written by a consultancy that builds both.

- "Health economics models are typically built in Microsoft Excel® owing to its wide familiarity, accessibility and perceived transparency." (abstract; spreadsheets: the strength)
- "However, given the increasingly rapid and analytically complex decision-making needs of both the pharmaceutical industry and the field of health economics and outcomes research (HEOR), the demands of cost-effectiveness analyses may be better met by the programming language R." (abstract; spreadsheets: the limit; code: the strength)
- "We conclude that selection of appropriate modelling software needs to consider case-by-case modelling requirements, particularly (i) intended audience, (ii) complexity of analysis, (iii) nature and frequency of updates and (iv) anticipated model run time." (abstract; the fair conclusion)

### S5. Green 2023

Green N, Lamrock F, Naylor N, Williams J, Briggs A. Health Economic Evaluation Using Markov Models in R for Microsoft Excel Users: A Tutorial. Pharmacoeconomics 2023;41(1):5-19. [doi:10.1007/s40273-022-01199-7](https://doi.org/10.1007/s40273-022-01199-7). PubMed 36336774.

A tutorial that moves a Markov model from a spreadsheet to R, written for spreadsheet users.

- "Cost-effectiveness analyses are commonly performed using Microsoft (MS) Excel." (abstract; spreadsheets: how common)
- "However, there is current interest in using other software that is better suited to more complex problems, methods, and data, as well as improved reproducibility and transparency." (abstract; spreadsheets: the limit; code: the strength)
- "The adoption of R for the purpose of cost-effectiveness analysis is highly dependent on the ability of the health economic modeller to understand, learn, and apply programming-type skills." (abstract; code: the limit)
- "R is likely to be less familiar than MS Excel for many modellers and so coding a cost-effectiveness model in R can be a large jump." (abstract; code: the limit (the "large jump"))

### S6. Naylor 2023

Naylor NR, Williams J, Green N, Lamrock F, Briggs A. Extensions of Health Economic Evaluations in R for Microsoft Excel Users: A Tutorial for Incorporating Heterogeneity and Conducting Value of Information Analyses. Pharmacoeconomics 2023;41(1):21-32. [doi:10.1007/s40273-022-01203-0](https://doi.org/10.1007/s40273-022-01203-0). PubMed 36437359; free full text in PubMed Central, PMC9702728.

The companion tutorial: heterogeneity and the value of information, spreadsheet against R, side by side.

- "Advanced health economic analysis techniques currently performed in Microsoft Excel, such as incorporating heterogeneity, time-dependent transitions and a value of information analysis, can be easily transferred to R." (abstract; spreadsheets: what they can do (for fairness))
- "Whilst Microsoft (MS) Excel and TreeAge are visual graphical user interfaces and therefore useful software for learning purposes, R (alongside other programming language-based software such as MATLAB) has higher efficiency, transparency and adaptability in comparison." (full text, Introduction; all three kinds; names a product)
- "An advantage of using R for this process over MS Excel is, as it is a script language, users can see which 'named values' come from which source, and in what order they are assigned and used, instead of having various sheets for which the inter-sheet dependency can be opaque, unless thoroughly annotated." (full text, Defining hazard coefficient and covariance values; spreadsheets: the limit (links between sheets))
- "Note that in MS Excel, the selection of each outer loop partial parameter is performed in Visual Basic for Applications (see ESM)." (full text, Run EVPPI simulations; spreadsheets: the value of information needs macros)
- "Note that in MS Excel, the EVPPI is only calculated at one WTP threshold at a time, and therefore, the values for each parameter are only shown at the particular WTP selected." (full text, Run EVPPI simulations; spreadsheets: the limit)
- "This was approximately 11 times quicker in R than MS Excel, even when MS Excel calculated the EVPPI for only one WTP threshold, whereas this is calculated for 501 WTP values in R (£0–£50,000, in increments of £100)." (full text, Discussion and conclusions; spreadsheets: speed)

### S7. Smith and Schneider 2020

Smith R, Schneider P. Making health economic models Shiny: A tutorial. Wellcome Open Res 2020;5:69. [doi:10.12688/wellcomeopenres.15807.2](https://doi.org/10.12688/wellcomeopenres.15807.2). PubMed 32904933; free full text in PubMed Central, PMC7459889.

A tutorial on giving an R model a point-and-click front.

- "Health economic evaluation models have traditionally been built in Microsoft Excel, but more sophisticated tools are increasingly being used as model complexity and computational requirements increase." (abstract; spreadsheets: how common, and the limit)
- "However, even with an integrated development environment such as R Studio, R lacks a simple point and click user interface and therefore requires some programming ability." (abstract; code: the limit)
- "This might make the switch from Microsoft Excel to R seem daunting, and it might make it difficult to directly communicate results with decisions makers and other stakeholders." (abstract; code: the limit)
- "Depending on the model that is being used, Microsoft Excel can be relatively slow." (full text, Introduction; spreadsheets: speed)
- "Certain types of models (e.g. individual-level simulations) can take a very long time to run or become computationally infeasible, and some essential statistical methods can hardly be implemented at all (e.g. survival modelling, network meta-analysis, value of sample information), or rely on exporting results from other programs (e.g. R, STATA, WinBUGs)." (full text, Introduction; spreadsheets: patient-level simulation and the value of sample information)
- "Importantly for the UK, R is also currently the only programming environment accepted by NICE for HTA submissions, the alternative submission formats Excel, DATA, Treeage, and WinBUGs are all software applications." (full text, Introduction; HTA bodies and file formats; names products)
- "The first is the challenge of up-skilling health economic modellers used to working in Microsoft Excel." (full text, Discussion; code: the limit)
- "A second, and crucial challenge to overcome, is a concern about deploying highly sensitive data and methods to an external server." (full text, Discussion; web apps on a server: the limit (privacy))

### S8. Sampson 2019

Sampson CJ, Arnold R, Bryan S, et al. Transparency in Decision Modelling: What, Why, Who and How?. Pharmacoeconomics 2019;37(11):1355-1369. [doi:10.1007/s40273-019-00819-z](https://doi.org/10.1007/s40273-019-00819-z). PubMed 31240636; free full text in PubMed Central, PMC8237575.

A review by 13 authors of what transparency in modelling means and what stands in its way, with a section on software.

- "Purpose-built software, such as TreeAge Pro, may have the benefit of allowing easy model development and use but can lack transparency." (full text, Removing barriers: software; licensed programs: strength and limit; names a product)
- "Microsoft Excel can be used to generate models that are transparent in the sense that the calculations are presented in the worksheets, and spreadsheet models are sometimes recommended on this basis." (full text, Removing barriers: software; spreadsheets: the strength)
- "However, for a reader to understand the model structure in more complex models, they may be required to trace the model calculations cell-by-cell." (full text, Removing barriers: software; spreadsheets: the limit (cell by cell))
- "Thus, the choice of software can be a barrier to transparency or to the cost of deriving value from that transparency." (full text, Removing barriers: software; all kinds)
- "Furthermore, the statistical limitations of Excel mean that often more sophisticated calculations are conducted in specialist statistical software such as Stata, which may be a further hindrance to transparency." (full text, Removing barriers: software; spreadsheets: the limit (statistics done elsewhere))
- "However, transparency depends on the code being well-structured and clearly commented and a user or reviewer is required to have knowledge of the language in order to validate, use, or adapt the model." (full text, Removing barriers: knowledge; code: the limit (a reviewer must know the language))
- "There is a steep learning curve for analysts unfamiliar with script-based models (many of whom principally use Microsoft Excel), which can act as a barrier to transparency." (full text, Removing barriers: knowledge; code: the limit (learning curve))
- "This allows a user without any R knowledge to use or, in part, validate the model." (full text, Removing barriers: knowledge; the remedy the authors name: a point-and-click front)

### S9. Alarid-Escudero 2019

Alarid-Escudero F, Krijkamp EM, Pechlivanoglou P, et al. A Need for Change! A Coding Framework for Improving Transparency in Decision Modeling. Pharmacoeconomics 2019;37(11):1329-1339. [doi:10.1007/s40273-019-00837-x](https://doi.org/10.1007/s40273-019-00837-x). PubMed 31549359; free full text in PubMed Central, PMC6871515.

A proposal for how to organise model code, which starts from what is wrong with shared models today.

- "Consequently, code is often neither well documented nor systematically organized in a comprehensible and shareable approach." (abstract; code: the limit (undocumented code))
- "Moreover, many decision modelers are not formally trained in computer programming and may lack good coding practices, further compounding the problem of model transparency." (abstract; code: the limit (training))
- "All these issues may be further obscured when proprietary software is required to view/operate the model, which may limit access to those with active licenses and installations." (full text, Introduction; licensed programs: the limit (licence and installation))
- "The appeal of proprietary software is often in the facilitation of model construction through a graphical interface that allows a user to point-and-click their way through an analysis." (full text, Introduction; licensed programs: the strength)
- "However, despite the initial user-friendliness of these software platforms, sharing the model alone still does not necessarily achieve transparency or reproducibility, as any manual point-and-click steps are not captured or recorded." (full text, Introduction; licensed programs: the limit (clicks are not recorded))

### S10. Krijkamp 2018

Krijkamp EM, Alarid-Escudero F, Enns EA, Jalal HJ, Hunink MGM, Pechlivanoglou P. Microsimulation Modeling for Health Decision Sciences Using R: A Tutorial. Med Decis Making 2018;38(3):400-422. [doi:10.1177/0272989X18754513](https://doi.org/10.1177/0272989X18754513). PubMed 29587047; free full text in PubMed Central, PMC6349385.

A tutorial on patient-level (microsimulation) models in R.

- "It has the capacity to perform microsimulation models more efficiently than software commonly used for decision modeling, incorporate statistical analyses within decision models, and produce more transparent models and reproducible results." (abstract; code: the strength; other software: the limit)
- "In addition, computational efficiency can be achieved in decision modeling when relying on numerical and statistical computing software, such as Matlab or R, versus either spreadsheet software (e.g. Microsoft Excel) or common specialized software, such as TreeAge." (full text, Introduction; spreadsheets, licensed programs: speed; names products)
- "The output obtained from the model in R is not limited to the output generated by the proprietary software; it is possible to extract every specific outcome estimate (e.g. incidence, prevalence and average time spent in a certain state)." (full text, Discussion; licensed programs: the limit (only the outputs the program gives))

### S11. Jalal 2017

Jalal H, Pechlivanoglou P, Krijkamp E, Alarid-Escudero F, Enns E, Hunink MGM. An Overview of R in Health Decision Sciences. Med Decis Making 2017;37(7):735-746. [doi:10.1177/0272989X16686559](https://doi.org/10.1177/0272989X16686559). PubMed 28061043; free full text in PubMed Central, PMC12185038.

An overview of R for decision models, with a frank paragraph on its drawbacks.

- "These programming languages facilitate sophisticated modeling, model documentation, and analysis reproducibility." (abstract; code: the strength)
- "R is freely available, cross-platform compatible, and open source." (abstract; code: the strength)
- "Applications of decision analysis in health have predominantly been conducted with software that mostly use a 'point-and-click' approach (e.g., TreeAge, TreeAge Software, Inc., Williamstown, MA) or 'hybrid' software that have interfaces and to some extent support programming languages such as Microsoft Excel (Microsoft Corporation, Redmond, WA), which allows programming using Visual Basic for Application code." (full text, opening paragraphs; spreadsheets need macros for programming; names products)
- "One major limitation is the lack of a graphical user interface that helps decision analysts to visualize their mathematical models." (full text, Discussion; code: the limit (no picture of the model))
- "Although these trees can be represented with mathematical formulae, these formulae tend to become nested and very complicated to visualize, interpret, or debug without a graphical user interface." (full text, Discussion; code: the limit (no picture of the model))

### S12. Radeva 2020

Radeva D, Hopkin G, Mossialos E, Borrill J, Osipenko L, Naci H. Assessment of technical errors and validation processes in economic models submitted by the company for NICE technology appraisals. Int J Technol Assess Health Care 2020 (online 3 July 2020), pages 1-6. [doi:10.1017/S0266462320000422](https://doi.org/10.1017/S0266462320000422). PubMed 32618536.

A count of the technical errors that review groups reported in the models companies sent to NICE. It does not say which software the models were built in.

- "Two STAs (5 percent) had no reported errors, nineteen (46 percent) had between one and four errors, sixteen (39 percent) had between five and nine errors, and four (10 percent) had more than ten errors." (abstract; errors in submitted models (software not stated))
- "The most common errors were transcription errors (29 percent), logic errors (29 percent), and computational errors (25 percent)." (abstract; errors in submitted models (software not stated))
- "Technical errors are common in the economic models submitted to NICE." (abstract; errors in submitted models (software not stated))

### S13. Tappenden and Chilcott 2014

Tappenden P, Chilcott JB. Avoiding and identifying errors and other threats to the credibility of health economic models. Pharmacoeconomics 2014;32(10):967-79. [doi:10.1007/s40273-014-0186-2](https://doi.org/10.1007/s40273-014-0186-2). PubMed 25027943.

A classification of the errors and other threats to the credibility of models.

- "The presence of a single error or inappropriate judgement within a model may lead to inappropriate decisions, an inefficient allocation of healthcare resources and ultimately suboptimal outcomes for patients." (abstract; why an error matters)

### S14. Chilcott 2010

Chilcott J, Tappenden P, Rawdin A, et al. Avoiding and identifying errors in health technology assessment models: qualitative study and methodological review. Health Technol Assess 2010;14(25):iii-iv, ix-xii, 1-107. [doi:10.3310/hta14250](https://doi.org/10.3310/hta14250). PubMed 20501062.

Interviews with 12 modellers and a review of the literature on errors in models.

- "Errors in mathematical decision models or simulation exercises are unavoidable but little attention has been paid to processes in model development." (abstract; errors, whatever the software)
- "It should also be noted that the identified literature concerning programming errors was very narrow despite broad searches being undertaken." (abstract; a limit of the evidence)

### S15. Pouwels 2022

Pouwels XGLV, Sampson CJ, Arnold RJG, Open Source Models Special Interest Group. Opportunities and Barriers to the Development and Use of Open Source Health Economic Models: A Survey. Value Health 2022;25(4):473-479. [doi:10.1016/j.jval.2021.10.001](https://doi.org/10.1016/j.jval.2021.10.001). PubMed 35365297.

A survey of 230 members of the professional society for health economics on open-source models.

- "Health economic (HE) models are routinely used to support health policy and resource allocation decisions but are often considered 'black boxes' that may be prone to error and bias." (abstract; models as black boxes)
- "Most agreed that OSMs would improve transparency (92%), efficiency (76%), and HE model reuse (86%) and promote confidence in using HE models (75%)." (abstract; open source: what modellers expect of it)

### S16. Cohen 2017

Cohen JT, Neumann PJ, Wong JB. A Call for Open-Source Cost-Effectiveness Analysis. Ann Intern Med 2017;167(6):432-433. [doi:10.7326/M17-1153](https://doi.org/10.7326/M17-1153). PubMed 28847014; free full text in PubMed Central, PMC8269019.

A short call for publishing the source code of cost-effectiveness models.

- "For simulation models developed for CEA, the best way to ensure reproducibility is to release the computer instructions that are readable by humans (that is, the model's 'source code')." (full text; open source: reproducibility)
- "Finally, we realize that few parties have the skills and resources to review critically or use models, even if they are openly released." (full text; code: the limit (few can review it))

### S17. Emerson 2019

Emerson J, Bacon R, Kent A, Neumann PJ, Cohen JT. Publication of Decision Model Source Code: Attitudes of Health Economics Authors. Pharmacoeconomics 2019;37(11):1409-1410. [doi:10.1007/s40273-019-00796-3](https://doi.org/10.1007/s40273-019-00796-3). PubMed 31065916; free full text in PubMed Central, PMC6860460.

A letter: 248 authors of published models were asked to post their model code.

- "The 13 responding authors who declined to post their code selected the following reasons for their decision (responses not mutually exclusive): need to document code (6), need to improve code before release (3), and intellectual property concerns (3)." (full text; code: why authors do not share it)

### S18. Dunlop 2017

Dunlop WCN, Mason N, Kenworthy J, Akehurst RL. Benefits, Challenges and Potential Strategies of Open Source Health Economic Models. Pharmacoeconomics 2017;35(1):125-128. [doi:10.1007/s40273-016-0479-8](https://doi.org/10.1007/s40273-016-0479-8). PubMed 27928759; free full text in PubMed Central, PMC5209409.

A letter with a small survey (41 respondents) on access to health economic models.

- "Among the respondents, 26/41 (63%) had experienced challenges in accessing full details of a health economic model." (full text, Exploratory expert survey; access to models)

### S19. Ziemann 2016

Ziemann M, Eren Y, El-Osta A. Gene name errors are widespread in the scientific literature. Genome Biol 2016;17(1):177. [doi:10.1186/s13059-016-1044-7](https://doi.org/10.1186/s13059-016-1044-7). PubMed 27552985; free full text in PubMed Central, PMC4994289.

Outside health economics: a scan of genomics papers for a well-known spreadsheet fault.

- "A programmatic scan of leading genomics journals reveals that approximately one-fifth of papers with supplementary Excel gene lists contain erroneous gene name conversions." (abstract; spreadsheets outside health economics)

### S20. Abeysooriya 2021

Abeysooriya M, Soria M, Kasu MS, Ziemann M. Gene name errors: Lessons not learned. PLoS Comput Biol 2021;17(7):e1008984. [doi:10.1371/journal.pcbi.1008984](https://doi.org/10.1371/journal.pcbi.1008984). PubMed 34329294; free full text in PubMed Central, PMC8357140.

The follow-up scan five years later.

- "An improved scanning software we developed identified gene name errors in 30.9% (3,436/11,117) of articles with supplementary Excel gene lists; a figure significantly higher than previously estimated." (abstract; spreadsheets outside health economics)

## 3. Facts from our own surveys of the tools

These are not published studies. They are what the project's two surveys of the tools recorded from the vendors' and the packages' own public pages. Product names appear here because they are the sources; on public pages the facts are given by kind of tool.

### 3.1 Second survey (`notes/tools-survey-2/matrix.csv`, snapshot of 26 December 2026)

Each line is a tool's mark for one feature, the sentence of its documentation that was recorded as evidence, and the page it came from. Only the licensed tools and the spreadsheet are listed.

**N02, Paid commercial license**

- `arena`, Yes: "20 hours of Consulting can be purchased with your initial Arena license subscription." <https://commerce.rockwellautomation.com/rockwell/en/CAD/p/9502-AR/bundleBrand>
- `crystal_ball`, Yes: "you longer need a license key to activate Crystal Ball. You can use the application without entering a key" <https://docs.oracle.com/cd/F54702_01/English/user_guides/whats_new/10300432.htm>
- `excel`, Yes: "Microsoft 365 Personal ... $99.99 ... Microsoft 365 Family $129.99/year" <https://www.microsoft.com/en-us/microsoft-365/buy/compare-all-microsoft-365-products>
- `risk_decisiontools`, Yes: "DecisionTools Suite Professional $3,680 Annual ... DecisionTools Suite Industrial $4,790" <https://shop.lumivero.com/risk-and-decision/decisiontools-suite>
- `simul8`, Yes: "Simul8 is offered as a subscription software license via annual payment." <https://www.simul8.com/software/faqs>
- `treeage`, Yes: "Annual License - 12-month license includes upgrades and support. | $660 | $760" <https://www.treeage.com/pricing/>

**L30, Runs on several operating systems**

- `anylogic`, Yes: "Microsoft Windows 11, x64 ... Apple macOS 12-15, x64 or ARM ... Ubuntu Linux 18, 20, and 22, x64" <https://anylogic.help/anylogic/ui/system-requirements.html>
- `basecase`, Yes: "BaseCase apps are available for iOS, Android, and Windows, giving field teams offline access to approved tools and presentations" <https://www.certara.com/basecase/apps-download/>
- `crystal_ball`, No: "Supported only with locally installed desktop Excel on Windows; not Office Web Apps." <https://docs.oracle.com/cd/F54702_01/English/user_guides/whats_new/10300415.htm>
- `risk_decisiontools`, No: "@RISK runs only on Windows Excel; no native Mac version, and not compatible with Office web apps or non-Microsoft spreadsheets." <https://help-risk.lumivero.com/v8_14/en/@RISK/About/About/System-Requirements.htm>
- `simul8`, Partial: "ARM processors are not supported; the desktop edition runs on 64-bit x86 Windows." <https://www.simul8.com/software/system-requirements>
- `treeage`, Yes: "64-bit OS required ... Current version requires Mac OS Big Sur (11) or later." <https://www.treeage.com/products/system-requirements/>

**L29, Runs in a web browser**

- `anylogic`, Yes: "When exporting to AnyLogic Cloud, you upload the model itself along with the explicitly specified inputs, outputs, and properties" <https://anylogic.help/cloud/export-cloud.html>
- `basecase`, Yes: "creation and editing are handled via a modern web browser or the BaseCase Windows app with an active internet connection." <https://www.certara.com/basecase/apps-download/>
- `crystal_ball`, No: "Supported only with locally installed desktop Excel on Windows; not Office Web Apps." <https://docs.oracle.com/cd/F54702_01/English/user_guides/whats_new/10300415.htm>
- `excel`, Yes: "A workbook in this format can be opened but macros do not run in a browser window." <https://support.microsoft.com/en-us/excel/differences-between-using-a-workbook-in-the-browser-and-in-excel>
- `risk_decisiontools`, No: "@RISK runs only on Windows Excel; no native Mac version, and not compatible with Office web apps or non-Microsoft spreadsheets." <https://help-risk.lumivero.com/v8_14/en/@RISK/About/About/System-Requirements.htm>
- `simul8`, Yes: "Simulations built in Simul8 Online can be modified and run on a desktop version and vice versa." <https://support.minitab.com/en-us/simul8/help-and-how-to/simul8-online/online-and-desktop/>
- `treeage`, Yes: "Reviewers of the model do not need TreeAge Pro desktop to review your model, edit model inputs and run analyses." <https://www.treeage.com/help/Content/67-TPWeb-and-Model-Sharing/0-Intro-TPWeb.htm>

**K31, Models shared with people without the tool**

- `anylogic`, Yes: "When exporting to AnyLogic Cloud, you upload the model itself along with the explicitly specified inputs, outputs, and properties" <https://anylogic.help/cloud/export-cloud.html>
- `arena`, Partial: "The models also can be shared throughout the enterprise by publishing on an intranet directly from Visio." <https://staff.emu.edu.tr/adhammackieh/Documents/courses/ieng461-mane461/lab-and-tutorials/Arena_Basic_Edition_User_s_Guide.pdf>
- `risk_decisiontools`, Yes: "The Swap-Out @RISK command allows all the @RISK functions in a spreadsheet to be temporarily replaced (i.e. 'swapped-out') with fixed values." <https://help-risk.lumivero.com/v8_14/en/@RISK/4-Tools/3-Utilities/Swap-Out-Swap-In-RISK-Functions.htm>
- `simul8`, Yes: "Share simulations with colleagues, even those without a Simul8 license ... You can share one simulation file with up to 5 others." <https://support.minitab.com/en-us/simul8/help-and-how-to/tips/share_simulations/share-a-simulation-using-simul8-online-legacy/>
- `treeage`, Yes: "Reviewers of the model do not need TreeAge Pro desktop to review your model, edit model inputs and run analyses." <https://www.treeage.com/help/Content/67-TPWeb-and-Model-Sharing/0-Intro-TPWeb.htm>

What these lines back:

- A paid licence: every licensed tool with a mark under N02.
- An installation, often on one operating system only: L30 (two add-ins and the desktop edition of one simulation program run on Windows only).
- A model can sometimes be shared with people who have no licence: K31 (four of the six licensed point-and-click tools, in full or in part; one by a web platform for reviewers, one with up to five other people). So the homepage says "the program or the vendor's own sharing service", not "only the same program".
- Vendor support: feature N08 in the same file (five of the six licensed point-and-click tools).

### 3.2 First survey (`notes/tools-comparison.md`, pages read on 25 December 2026)

Lines copied word for word from that file:

- "License and price: Commercial. Store list prices: annual license US$660 (academic, non-profit, government) or US$760 (commercial); perpetual US$2,050 / US$2,300 plus maintenance US$425 a year; student research US$400; 6-month student coursework US$75."
- "License and price: Commercial (Microsoft 365 subscription or Office license); price varies by plan and region."
- "License and price: Commercial. Shop list prices (annual): @RISK Professional US$2,900, Industrial US$3,500; DecisionTools Suite Professional US$3,680, Industrial US$4,790; student DecisionTools Suite US$115."
- "Platform: Windows and macOS desktop; TPWeb (tpweb.treeage.com) shares models for review in a browser."
- "Platform: Windows and macOS desktop; Excel for the web (VBA macros cannot run there)."
- "Platform: Windows only (Excel for Windows; not Excel for Mac or the web)."
- "Model types: General-purpose: any cohort, tree, partitioned survival or patient-level model can be programmed; nothing health-economic is built in."
- "Model types: Adds Monte Carlo simulation to any Excel model; decision trees through PrecisionTree."
- "HTA acceptance is per agency and changes. Excel is the default almost everywhere (required by CDA-AMC and the Danish Medicines Council); TreeAge is accepted by PBAC, PHARMAC and AIFA without pre-arrangement and listed by NICE; R models are accepted by NICE, IQWiG, TLV and Zorginstituut Nederland (which lists approved packages), and by others with prior agreement. CDA-AMC states that a submitted model must run without access to a web-based platform, which matters for any browser-based tool."

What these lines back:

- The range of list prices for the Why page: from US$660 a year (academic) to US$4,790 a year, with several vendors giving prices on request only. Say the date the prices were read, and that they are list prices.
- "The file many HTA bodies expect" and the limit "your HTA body asks for a live spreadsheet model". The agencies' own wording was not copied into the survey; fetch it before quoting an agency (section 5).
- A spreadsheet has nothing for health economics built in, and add-ins are sold to add simulation to it.

## 4. What the sources do not say

- **No study counts errors in spreadsheet models against script-based models of the same decision problem.** Nothing here supports "spreadsheet models are less robust" as a measured fact. The sources support: sufficient for simple analyses, a constraint on complex ones (S1); harder to follow when complex (S8, S6); slow or infeasible for patient-level simulation (S7, S10); macros or other software for the value of information (S6, S7).
- **S12 does not say which software the submitted models were built in.** It counts errors in company models, most of which are spreadsheets by every account (S1, S4, S5, S7), but it does not make that link, and neither may we.
- **Most of these papers are written by people who build models in code**: tutorials, commentaries and proposals (S1, S5 to S11). They are published and peer reviewed, and they are also advocates. The comparative studies are S3 (one model, three tools), S2 (four programs, ranked on stated criteria) and S4 (one model, built twice).
- **Nobody measured the transparency of the licensed programs.** "Can lack transparency" (S8) and "not captured or recorded" (S9) are the authors' judgement, and both are from 2019.
- **The evidence on programming errors is thin too.** S14 says its review found the literature on programming errors "very narrow". Code is not shown to be free of errors; S9 and S17 say it is often undocumented.
- **S3 is from 2009 and S2 from 2017.** The programs have changed since.
- **S19 and S20 are about gene lists, not models.** They show a spreadsheet fault that is common in published science. They say nothing about health economic models, and they belong at most in a footnote.
- **Prices are list prices read on one day** (section 3.2). Discounts, academic and student licences exist.

## 5. Known sources that have not been checked

No quotation is recorded for these. They are named from memory or from the first survey's list of sources, so that the next search starts here. Check each before citing it.

- Baio G, Heath A. A commentary arguing that Excel should lose its leading place in health economic modelling; Global and Regional Health Technology Assessment, 2017. Not in PubMed (searched 29 December 2026: no result). The title and the details are from memory and must be verified.
- The NICE Decision Support Unit's Technical Support Document 15 on patient-level simulation (2014), with example code in a spreadsheet with macros, in R and in two licensed programs: <https://sheffield.ac.uk/nice-dsu/tsds/patient-level-simulation> (the first survey's source list).
- The NICE Decision Support Unit's review of software for decision modelling (Tosh and Wailoo, 2008). From memory; to verify.
- The general research on spreadsheet errors outside health (for example Panko's reviews, and the European Spreadsheet Risks Interest Group). From memory; to verify. It would back "errors in spreadsheets are common" in general, not for health economic models.
- The agencies' own wording on the software they accept: NICE's manual for health technology evaluations, and the procedures of CDA-AMC ("must run without access to a web-based platform" is the first survey's summary, not a quotation).

## 6. Search record

PubMed, 29 December 2026, through the PubMed tools of the session; full texts from PubMed Central through the National Library of Medicine's public interface.

- The first round (earlier the same day) searched for comparisons of spreadsheets and programming languages for health economic models, for errors in submitted models, and for open-source models. It found S1, S2, S4, S5, S9, S12 to S15.
- The second round looked up known papers by author and title (S3, S7, S8, S10, S11, S16 to S18) and ran: `(Excel[Title/Abstract] OR spreadsheet[Title/Abstract]) AND ("health economic model"[Title/Abstract] OR "cost-effectiveness model"[Title/Abstract] OR "decision model"[Title/Abstract]) AND (R[Title] OR "programming"[Title/Abstract])` (4 results: S5, S6, S7 and one paper on a screening model that says nothing about kinds of tool); and `spreadsheet errors[Title] OR ("spreadsheet"[Title] AND "errors"[Title] AND (prevalence OR audit OR review))` (22 results, of which S14, S19 and S20 were used).
- Not searched: Embase, EconLit, Google Scholar, conference abstracts, the agencies' sites.
