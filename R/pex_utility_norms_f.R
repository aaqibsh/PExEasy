# Utilities of the general population by age and sex (D226): the EQ-5D
# index values that NICE's Decision Support Unit recommends for the QALY
# shortfall (Technical Support Document 23, updated September 2026), from
# the Health Survey for England, and Ara and Brazier's regression (2010).

#' Utilities of the general population by age
#'
#' The general population's mean utility (EQ-5D index value) at each age
#' from `start_age` to 100, for men, women or both: a lookup table for
#' utilities that fall with age ([pex_settings()]'s `utility_norms`) or the
#' utilities of [pex_general_qalys()].
#'
#' The UK tables are those that NICE's Decision Support Unit recommends for
#' the QALY shortfall (Technical Support Document 23, updated September
#' 2026): `"uk_5l"`, the EQ-5D-5L valued with the UK value set of 2026 (Rowen
#' et al. 2026, [pex_eq5d()]'s `"uk_5l"`) in the Health Survey for England of
#' 2017 and 2018 (Hernández Alava and Wailoo 2026), as NICE adopted that value
#' set in August 2026, and `"uk_3l"`, the
#' EQ-5D-3L in the Health Survey for England of 2014 (Hernández Alava, Pudney
#' and Wailoo 2022). Both are their models' means for each year of age from
#' 16 (the youngest age surveyed) to 100. `"ara_brazier"` is Ara and
#' Brazier's (2010) regression on the EQ-5D-3L of the Health Survey for
#' England of 2003 and 2006, 0.9508566 + 0.0212126 male - 0.0002587 age -
#' 0.0000332 age^2, at each whole age. As the Decision Support Unit does,
#' every source takes the value at 16 for younger ages.
#'
#' Other countries (D281): `"argentina_3l"`, `"denmark_3l"`, `"france_3l"`,
#' `"germany_3l"`, `"italy_3l"`, `"netherlands_3l"`, `"spain_3l"` and
#' `"us_3l"` are the EQ-5D-3L norms of Janssen et al. (2019), valued with each
#' country's time trade-off value set, for men and women together in the age
#' groups 18-24, 25-34, ..., 65-74 and 75 and over: each age takes its group's
#' value, and younger ages the value at 18. Their surveys date from 2000 to
#' 2005 (Argentina 2005, the United States 2000-2002), so newer national norms
#' may be better where they exist.
#'
#' With `sex = "both"`, each age's utility is the mean of men's and women's
#' weighted by `male_share`, the same at every age.
#'
#' Sources: Hernández Alava M, Wailoo A (2026). EQ-5D-5L age adjustment
#' estimates using the health survey for England. Policy Research Unit in
#' Economic Evaluation of Health and Social Care Interventions, report 081
#' (\doi{10.15131/shef.data.31889488}), and its supplementary predictions.
#' Hernández Alava M, Pudney S, Wailoo A (2022). Estimating EQ-5D by age and
#' sex for the UK. NICE Decision Support Unit report, and its spreadsheet.
#' Ara R, Brazier JE (2010). Populating an economic model with health state
#' utility values: moving toward better practice. Value in Health 13(5),
#' 509-518 (\doi{10.1111/j.1524-4733.2010.00700.x}). Wailoo A (2024, updated
#' 2026). A guide to calculating severity shortfall for NICE evaluations. NICE
#' Decision Support Unit Technical Support Document 23
#' (\doi{10.15131/shef.data.33850720}). Janssen MF, Szende A, Cabases J,
#' Ramos-Goni JM, Vilagut G, Konig HH (2019). Population norms for the
#' EQ-5D-3L: a cross-country analysis of population surveys for 20 countries.
#' European Journal of Health Economics 20(2), 205-216
#' (\doi{10.1007/s10198-018-0955-5}), Table 6.
#'
#' @param source `"uk_5l"`, `"uk_3l"`, `"ara_brazier"` or another country's
#'   norms (see Details).
#' @param sex `"both"` (men and women in the share `male_share`), `"male"` or
#'   `"female"`.
#' @param male_share With `sex = "both"`, the share of men, from 0 to 1.
#' @param start_age The first age of the table, a whole number from 0 to 100.
#' @param model A `pex_model`.
#' @param name The lookup table's name in the model. A table of that name is
#'   replaced.
#'
#' @return `pex_utility_norms()`: a data frame with columns `age` (from
#'   `start_age` to 100) and `utility`. `pex_add_utility_norms()`: the model
#'   with the table.
#' @seealso [pex_settings()] (`utility_norms`), [pex_general_qalys()],
#'   [pex_life_table()]
#' @export
#'
#' @examples
#' pex_utility_norms("uk_3l", "both", male_share = 0.6, start_age = 60)[1:3, ]
#' m <- pex_add_utility_norms(pex_example("hiv"), "uk_5l", start_age = 30)
#' head(m$tables[m$tables$name == "utility_norms", ])
pex_utility_norms <- function(source = c("uk_5l", "uk_3l", "ara_brazier", "argentina_3l",
                                         "denmark_3l", "france_3l", "germany_3l", "italy_3l",
                                         "netherlands_3l", "spain_3l", "us_3l"),
                              sex = c("both", "male", "female"), male_share = 0.5,
                              start_age = 0) {
  source <- match.arg(source)
  sex <- match.arg(sex)
  fail <- function(...) stop("pex_utility_norms(): ", ..., call. = FALSE)
  if (!is.numeric(start_age) || length(start_age) != 1L || !is.finite(start_age) ||
      start_age != round(start_age) || start_age < 0 || start_age > 100) {
    fail("'start_age' must be a whole number from 0 to 100.")
  }
  if (sex == "both" && (!is.numeric(male_share) || length(male_share) != 1L ||
                        !is.finite(male_share) || male_share < 0 || male_share > 1)) {
    fail("'male_share' must be a number from 0 to 1.")
  }
  age <- seq.int(start_age, 100L)
  # Another country's norms by age group, men and women together (D281).
  g <- .pex_norms_groups
  if (source %in% names(g)) {
    if (sex != "both") {
      fail("the norms of ", .pex_q(source), " are for men and women together: use ",
           "sex = \"both\".")
    }
    k <- findInterval(pmax(age, 18L), .pex_norms_from)
    return(data.frame(age = age, utility = g[[source]][k]))
  }
  # Every source from 16, the youngest age surveyed, whose value younger
  # ages take.
  at <- pmax(age, 16L)
  by_sex <- function(male) {
    if (source == "ara_brazier") {
      b <- .pex_ara_brazier
      b[["intercept"]] + b[["male"]] * male + b[["age"]] * at + b[["age2"]] * at^2
    } else {
      .pex_norms_uk[[paste0(source, if (male == 1) "_male" else "_female")]][at - 15L]
    }
  }
  utility <- switch(sex, male = by_sex(1), female = by_sex(0),
                    both = male_share * by_sex(1) + (1 - male_share) * by_sex(0))
  data.frame(age = age, utility = utility)
}

#' @rdname pex_utility_norms
#' @export
pex_add_utility_norms <- function(model, source = c("uk_5l", "uk_3l", "ara_brazier", "argentina_3l",
                                         "denmark_3l", "france_3l", "germany_3l", "italy_3l",
                                         "netherlands_3l", "spain_3l", "us_3l"),
                                  sex = c("both", "male", "female"), male_share = 0.5,
                                  start_age = 0, name = "utility_norms") {
  model <- .pex_read_model(model, "pex_add_utility_norms")
  if (!is.character(name) || length(name) != 1L || is.na(name) ||
      !grepl("^[A-Za-z][A-Za-z0-9_.]*$", name)) {
    stop("pex_add_utility_norms(): 'name' must start with a letter and use only letters, ",
         "numbers, '_' and '.'.", call. = FALSE)
  }
  un <- pex_utility_norms(source, sex, male_share, start_age)
  x <- unclass(model)
  tables <- x$tables[x$tables$name != name, , drop = FALSE]
  x$tables <- rbind(tables, data.frame(name = name, x = as.numeric(un$age), y = un$utility))
  rownames(x$tables) <- NULL
  .pex_as_model(x)
}

# The app's choices of sources.
.pex_norms_choices <- c(
  "UK, EQ-5D-5L (Health Survey for England 2017-18)" = "uk_5l",
  "UK, EQ-5D-3L (Health Survey for England 2014)" = "uk_3l",
  "UK, EQ-5D-3L (Ara and Brazier 2010)" = "ara_brazier",
  "Argentina, EQ-5D-3L (Janssen et al. 2019)" = "argentina_3l",
  "Denmark, EQ-5D-3L (Janssen et al. 2019)" = "denmark_3l",
  "France, EQ-5D-3L (Janssen et al. 2019)" = "france_3l",
  "Germany, EQ-5D-3L (Janssen et al. 2019)" = "germany_3l",
  "Italy, EQ-5D-3L (Janssen et al. 2019)" = "italy_3l",
  "Netherlands, EQ-5D-3L (Janssen et al. 2019)" = "netherlands_3l",
  "Spain, EQ-5D-3L (Janssen et al. 2019)" = "spain_3l",
  "United States, EQ-5D-3L (Janssen et al. 2019)" = "us_3l")

# EQ-5D-3L norms of men and women together by age group, from the first age
# of each group (18-24, ..., 75 and over), valued with each country's time
# trade-off value set: Janssen et al. (2019), Table 6 (D281).
.pex_norms_from <- c(18L, 25L, 35L, 45L, 55L, 65L, 75L)
.pex_norms_groups <- list(
  argentina_3l = c(0.951, 0.936, 0.919, 0.898, 0.874, 0.835, 0.756),
  denmark_3l = c(0.928, 0.927, 0.901, 0.882, 0.870, 0.847, 0.794),
  france_3l = c(0.948, 0.946, 0.913, 0.922, 0.853, 0.810, 0.735),
  germany_3l = c(0.972, 0.973, 0.966, 0.945, 0.922, 0.891, 0.839),
  italy_3l = c(0.984, 0.978, 0.973, 0.955, 0.936, 0.904, 0.839),
  netherlands_3l = c(0.950, 0.927, 0.935, 0.890, 0.890, 0.886, 0.830),
  spain_3l = c(0.982, 0.975, 0.949, 0.923, 0.901, 0.891, 0.781),
  us_3l = c(0.924, 0.912, 0.889, 0.855, 0.830, 0.817, 0.755))

# Ara and Brazier (2010), model 1: the general population's EQ-5D-3L (UK
# value set) by sex (male 1, female 0) and age, Health Survey for England
# 2003 and 2006 (HEDS Discussion Paper 09/11, page 7).
.pex_ara_brazier <- c(intercept = 0.9508566, male = 0.0212126, age = -0.0002587,
                      age2 = -0.0000332)

# Each year of age's mean EQ-5D, ages 16 to 100, as their sources store them:
# uk_5l from Hernandez Alava and Wailoo (2026), sheet "Predictions"; uk_3l
# from Hernandez Alava, Pudney and Wailoo (2022), sheet "Expected EQ-5D-3L"
# (NICE's severity calculator holds the same values).
.pex_norms_uk <- list(
  age = 16:100,
  uk_5l_male = c(
    0.95193332759043714, 0.95090560143127845, 0.94984532231111662, 0.94875233730404374,
    0.94762652066660658, 0.94646777458532327, 0.94527602990012538, 0.94405124680178909,
    0.94279341550140905, 0.94150255686993789, 0.94017872304581518, 0.93882199800868826,
    0.93743249811724294, 0.93601037260914888, 0.93455580406115168, 0.93306900880734989,
    0.93155023731373032, 0.92999977450705529, 0.92841794005625033, 0.92680508860447641,
    0.92516160995013164, 0.92348792917509437, 0.92178450671858325, 0.92005183839509908,
    0.91829045535500031, 0.91650092398635352, 0.91468384575681727, 0.91283985699442372,
    0.91096962860624509, 0.90907386573406379, 0.90715330734630062, 0.90520872576559996,
    0.90324092613162121, 0.90125074579874731, 0.89923905366857959, 0.89720674945726731,
    0.89515476289788032, 0.89308405287823389, 0.89099560651473564, 0.88889043816303193,
    0.88676958836640773, 0.8846341227430905, 0.88248513081380242, 0.88032372477109999,
    0.87815103819222728, 0.8759682246974082, 0.87377645655568981, 0.87157692324063663,
    0.86937082993835646, 0.8671593960105235, 0.86494385341522995, 0.862725445088669,
    0.86050542329080992, 0.85828504791837723, 0.85606558478858807, 0.85384830389723576,
    0.85163447765482647, 0.84942537910458871, 0.84722228012627687, 0.84502644962976758,
    0.84283915174253266, 0.84066164399511722, 0.8384951755088127, 0.83634098518972988,
    0.83420029993350164, 0.832074332844846, 0.82996428147619683, 0.82787132608958847,
    0.82579662794593023, 0.82374132762574592, 0.82170654338537685, 0.81969336955255878,
    0.8177028749651698, 0.81573610145683673, 0.8137940623929425, 0.81187774126043666,
    0.80998809031469055, 0.80812602928646238, 0.80629244415186097, 0.80448818596799754,
    0.80271406977681659, 0.80097087357938324, 0.79925933738268562, 0.79758016232078621,
    0.79593400985192675
  ),
  uk_5l_female = c(
    0.92385148697011243, 0.9232171339980344, 0.92255696204296078, 0.92187042591949053,
    0.92115696564136307, 0.92041600616611796, 0.9196469571586332, 0.91884921277550069,
    0.91802215147231148, 0.91716513583602566, 0.91627751244470523, 0.91535861175700795,
    0.9144077480339422, 0.91342421929550888, 0.91240730731495523, 0.91135627765350447,
    0.91027037973851399, 0.90914884698815435, 0.90799089698579472, 0.90679573170740646,
    0.90556253780538942, 0.90429048695234204, 0.90297873624837688, 0.90162642869568832,
    0.90023269374414405, 0.89879664791175706, 0.89731739548393696, 0.89579402929548402,
    0.89422563159930224, 0.89261127502582949, 0.89095002363717979, 0.88924093407995763,
    0.88748305684066398, 0.88567543760753675, 0.88381711874256341, 0.88190714086728261,
    0.8799445445658185, 0.87792837220841125, 0.87585766989846459, 0.8737314895458701,
    0.87154889106906397, 0.86930894472791775, 0.86701073358918157, 0.86465335612576022,
    0.8622359289506234, 0.85975758968563132, 0.85721749996497509, 0.85461484857232395,
    0.85194885471009452, 0.84921877139855151, 0.84642388900168819, 0.84356353887603175,
    0.84063709713767532, 0.83764398854195043, 0.83458369046923786, 0.83145573700944775,
    0.82825972313673191, 0.82499530896496731, 0.82166222407353162, 0.81826027189185213,
    0.81478933413015364, 0.81124937524280138, 0.80764044690958814, 0.80396269251930152,
    0.80021635163891691, 0.79640176445080202, 0.79251937613941226, 0.78856974120809586,
    0.78455352770583675, 0.78047152134304054, 0.77632462947484093, 0.77211388492984834,
    0.76784044966182896, 0.7635056182014609, 0.75911082088510118, 0.7546576268373919,
    0.75014774668457307, 0.7455830349755217, 0.74096549228783926, 0.73629726699673015,
    0.73158065668498118, 0.72681810917304357, 0.72201222314903934, 0.71716574837945579,
    0.71228158548234688
  ),
  uk_3l_male = c(
    0.94464086367223365, 0.94333138608604639, 0.94198997076931312, 0.9406161238889591,
    0.93920935112836179, 0.93776915804191585, 0.93629505042565797, 0.9347865347022688,
    0.93324311831953022, 0.93166431016177687, 0.93004962097422483, 0.92839856380026731,
    0.92671065443199574, 0.92498541192227313, 0.92322235885464288, 0.9214210221791197,
    0.91958093346535175, 0.91770162949985601, 0.91578265282666838, 0.91382355230580303,
    0.91182388369045175, 0.90978321022395769, 0.90770110325769915, 0.9055771428911138,
    0.9034109186351984, 0.90120203010090827, 0.89895008771398732, 0.89665471345785075,
    0.89431554164623805, 0.8919322197274524, 0.88950440912208806, 0.88703178609623312,
    0.88451404267222233, 0.88195088757908124, 0.87934204724487242, 0.8766872669178013,
    0.87398631142650451, 0.87123896677377421, 0.86844504102538878, 0.86560436561714504,
    0.86271679664746304, 0.85978221622828555, 0.85680053389657107, 0.8537716880885966,
    0.85069564767920225, 0.84757241358798718, 0.84440202045433277, 0.84118453838295104,
    0.83792007476147012, 0.834608776151337, 0.83125083025307378, 0.82784646794662797,
    0.82439596540725901, 0.82089964629704903, 0.81735788403175902, 0.81377110412234288,
    0.81013978659000796, 0.80646446845324027, 0.80274574628473194, 0.79898427871327504,
    0.79518078961910266, 0.7913360700952079, 0.78745098179652229, 0.7835264596559548,
    0.77956351478707164, 0.77556323742667665, 0.77152679991059259, 0.76745545967532069,
    0.76335056227763065, 0.7592135444235103, 0.75504593699730127, 0.75084936808125757,
    0.74662556595518814, 0.74237636206531343, 0.73810369395095132, 0.73380960811718754,
    0.72949626284126556, 0.72516593090007575, 0.72082100220583567, 0.71646398633685437,
    0.71209751495019313, 0.70772434373599324, 0.70334735566289686, 0.69896956146944778,
    0.69459410235675989
  ),
  uk_3l_female = c(
    0.91032568106526324, 0.91087275609971652, 0.91123900111657263, 0.91143329598075806,
    0.91146388954291657, 0.91133843299119155, 0.91106401274719695, 0.91064718268122458,
    0.91009399546364411, 0.9094100329195185, 0.90860043514095679, 0.90766992884679776,
    0.90662285356648509, 0.90546318758799416, 0.90419457185147389, 0.90282033279311869,
    0.90134350382897011, 0.89976684554163122, 0.8980928645973949, 0.89632383142779259,
    0.89446179671453496, 0.89250860672047283, 0.89046591751173476, 0.88833520811782929,
    0.88611779267735891, 0.8838148316172727, 0.88142734191339522, 0.87895620647944872,
    0.87640218273104487, 0.87376591037025508, 0.87104791843546558, 0.86824863166037813,
    0.8653683761852824, 0.86240738466318589, 0.85936580080309843, 0.85624368339278534,
    0.85304100984367404, 0.84975767930139345, 0.84639351536665686, 0.84294826847292703,
    0.83942161796957326, 0.83581317396204891, 0.83212247896402158, 0.82834900942041512,
    0.82449217716494849, 0.82055133088099752, 0.81652575764045987, 0.81241468460171218,
    0.80821728095468726, 0.80393266020849752, 0.79955988292476654, 0.79509796000782273,
    0.790545856670962, 0.78590249720592842, 0.78116677069035201, 0.77633753777485359,
    0.77141363869754775, 0.76639390267838015, 0.76127715884873504, 0.75606224887254814,
    0.75074804141329965, 0.74533344859619988, 0.73981744460605992, 0.73419908654822019,
    0.72847753768191992, 0.72265209311213519, 0.71672220799670971, 0.71068752829018167,
    0.7045479240038226, 0.69830352491295433, 0.69195475858767741, 0.68550239056211104,
    0.67894756639068377, 0.67229185526889201, 0.66553729482150259, 0.65868643658508863,
    0.65174239163600534, 0.64470887574184876, 0.63759025334671304, 0.63039157943784974,
    0.62311864015044738, 0.61577798539722217, 0.60837696463245394, 0.60092374972811924,
    0.59342735648422795
  )
)

# EQ-5D value sets (D287): decrements by dimension (rows MO, SC, UA, PD, AD)
# and level (columns 2 to the last), a constant taken off any state but full
# health and, for the 3L, a term taken off when any dimension is at level 3.
.pex_eq5d_sets <- list(
  # Dolan (1997), the UK's EQ-5D-3L time trade-off value set (MVH study).
  uk_3l = list(levels = 3L, constant = 0.081, worst = 0.269,
               decrements = rbind(MO = c(0.069, 0.314), SC = c(0.104, 0.214),
                                  UA = c(0.036, 0.094), PD = c(0.123, 0.386),
                                  AD = c(0.071, 0.236))),
  # Rowen et al. (2026), the UK's EQ-5D-5L value set (Table 4, as in EuroQol's
  # scoring code), NICE's from 27 August 2026; EuroQol: "The value set is an
  # ancillary product that is free to use by anyone" (D394).
  uk_5l = list(levels = 5L, constant = 0, worst = 0,
               decrements = rbind(MO = c(0.032, 0.058, 0.179, 0.279),
                                  SC = c(0.038, 0.060, 0.162, 0.206),
                                  UA = c(0.049, 0.086, 0.184, 0.212),
                                  PD = c(0.056, 0.066, 0.371, 0.479),
                                  AD = c(0.041, 0.126, 0.313, 0.391))),
  # Devlin et al. (2018), England's EQ-5D-5L value set (Table 2, CC BY 4.0).
  england_5l = list(levels = 5L, constant = 0, worst = 0,
                    decrements = rbind(MO = c(0.058, 0.076, 0.207, 0.274),
                                       SC = c(0.050, 0.080, 0.164, 0.203),
                                       UA = c(0.050, 0.063, 0.162, 0.184),
                                       PD = c(0.063, 0.084, 0.276, 0.335),
                                       AD = c(0.078, 0.104, 0.285, 0.289))))

#' Utilities from EQ-5D answers
#'
#' The index value of each EQ-5D health state (D287), such as `"11223"`, from
#' a value set: a model of decrements for each dimension's level, with a
#' constant taken off any state other than full health and, for value sets
#' such as the UK's EQ-5D-3L, a further decrement when any dimension is at its
#' worst level. Built in: `"uk_3l"`, the UK's EQ-5D-3L time trade-off value set
#' (Dolan 1997; 33333 is -0.594); `"uk_5l"`, the UK's EQ-5D-5L value set of
#' Rowen et al. (2026; 55555 is -0.567), which NICE's reference case uses for
#' topics started after 27 August 2026, valuing EQ-5D-5L answers directly
#' rather than mapped to the EQ-5D-3L (D394); `"england_5l"`, England's
#' EQ-5D-5L value set of Devlin et al. (2018; 55555 is -0.285), which NICE does
#' not recommend; the EQ-5D-5L value sets of 45 other countries (D414, D416),
#' such as `"india_5l"`, India's of Jyani et al. (2022; 55555 is -0.923),
#' `"usa_5l"`, `"canada_5l"` or `"japan_5l"`; and the EQ-5D-3L value sets of 31
#' other countries by time trade-off (such as `"usa_3l"`, Shaw et al. 2005)
#' and 11 sets by a visual analogue scale (such as `"europe_3l_vas"`), which
#' [pex_eq5d_value_sets()] lists with their papers. Check which value set your
#' HTA body's reference case asks for. Other value sets can be given as a list
#' in the same form, from their publications.
#'
#' @param states The health states: five-digit text such as `"11223"`, or a
#'   matrix or data frame of five columns (mobility, self-care, usual
#'   activities, pain or discomfort, anxiety or depression).
#' @param value_set A built-in value set's name, or a list with `levels` (3 or
#'   5), `decrements` (a 5 x (levels - 1) matrix, the rows in the order of the
#'   dimensions, the columns levels 2 up), `constant` and `worst` (the
#'   decrement when any dimension is at the worst level; 0 if none). Optional
#'   parts, for value sets that have them (D416): `start`, the value before
#'   any decrement (1 if not given; Canada's EQ-5D-5L set values full health
#'   at 0.949); `terms`, a named vector of further decrements: `D1` (the number
#'   of dimensions above level 1, less one, or 0), `I2` and `I3` (the number at
#'   level 2 or 3, less one, or 0), `I2square`, `I3square`, `C2square` and
#'   `C3square` (the squares of those numbers, and of the numbers themselves),
#'   `O2` (some dimension at level 2 and none at 3), `O3` (at 3 and none at 2),
#'   `X5` (every dimension at level 2 or 3), `Z2` (some at 2 and some at 3),
#'   `Z3` (the number at level 2 when some is at 3), `N4` (some dimension at
#'   level 4 or 5), `Num45sq` (the number at level 4 or 5, less one, squared),
#'   `MO45` to `AD45` (that dimension at level 4 or 5), `MOAD` and `PDAD` (the
#'   products of the two dimensions' levels less one) and pairs of levels such
#'   as `MO3SC3` (both dimensions at those levels), as the eq5d package defines
#'   them; `multiplicative = TRUE`, where the value is `start` times one less
#'   each decrement (a proportion), as in Germany's visual analogue scale set;
#'   and `states`, values some states have whatever the model gives, named by
#'   state (Australia's time trade-off set fixes 22).
#'
#' @return The index values, one for each state.
#' @references Dolan P (1997). Modeling valuations for EuroQol health states.
#'   Medical Care 35(11), 1095-1108. Devlin NJ, Shah KK, Feng Y, Mulhern B,
#'   van Hout B (2018). Valuing health-related quality of life: an EQ-5D-5L
#'   value set for England. Health Economics 27(1), 7-22
#'   (\doi{10.1002/hec.3564}). Rowen D, Mukuria C, Bray N, Carlton J,
#'   Longworth L, Meads D, Oluboyede Y, O'Neill C, Yang Y (2026). A United
#'   Kingdom value set for the EQ-5D-5L. Value in Health 29(5), 858-869
#'   (\doi{10.1016/j.jval.2026.03.008}). Shaw JW, Johnson JA, Coons SJ (2005).
#'   US valuation of the EQ-5D health states: development and testing of the
#'   D1 valuation model. Medical Care 43(3), 203-220
#'   (\doi{10.1097/00005650-200503000-00003}). The other sets' papers:
#'   [pex_eq5d_value_sets()].
#' @seealso [pex_eq5d_value_sets()], [pex_utility_norms()]
#' @export
#'
#' @examples
#' pex_eq5d(c("11111", "11112", "21232", "33333"))
#' pex_eq5d(c("12121", "55555"), "india_5l")
#' pex_eq5d(c("21111", "32432", "55555"), "uk_5l")
#' pex_eq5d(c("11111", "21232", "33333"), "usa_3l")
pex_eq5d <- function(states, value_set = "uk_3l") {
  fn <- "pex_eq5d"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  vs <- if (is.character(value_set) && length(value_set) == 1L) {
    .pex_eq5d_sets[[value_set]] %||% .pex_eq5d_sets_5l[[value_set]] %||%
      .pex_eq5d_sets_3l[[value_set]] %||%
      refuse("'value_set' must be a built-in value set, as pex_eq5d_value_sets() lists ",
             "them (such as \"uk_3l\", \"uk_5l\" or \"india_5l\"), or a list.")
  } else {
    value_set
  }
  L <- vs$levels
  one_number <- \(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  ok <- is.list(vs) && length(L) == 1L && L %in% c(3L, 5L) && is.matrix(vs$decrements) &&
    all(dim(vs$decrements) == c(5L, L - 1L)) && all(is.finite(vs$decrements)) &&
    one_number(vs$constant %||% 0) && one_number(vs$worst %||% 0) &&
    one_number(vs$start %||% 1) &&
    (isTRUE(vs$multiplicative) || isFALSE(vs$multiplicative %||% FALSE))
  if (!ok) refuse("a value set needs levels (3 or 5), a 5 x (levels - 1) matrix of ",
                  "decrements, a constant and a worst-level term.")
  terms <- vs$terms
  if (length(terms) && !(is.numeric(terms) && all(is.finite(terms)) && !is.null(names(terms)) &&
                         all(.pex_eq5d_term_ok(names(terms))))) {
    refuse("a value set's terms must be numbers named as pex_eq5d()'s help lists them, ",
           "such as D1, I3square, N4 or MO3SC3.")
  }
  if (length(terms) && isTRUE(vs$multiplicative)) {
    refuse("a multiplicative value set takes no further terms.")
  }
  fixed <- vs$states
  if (length(fixed) && !(is.numeric(fixed) && all(is.finite(fixed)) && !is.null(names(fixed)) &&
                         all(grepl("^[1-9]{5}$", names(fixed))))) {
    refuse("a value set's states must be values named by five-digit states, such as \"33333\".")
  }
  m <- if (is.character(states)) {
    if (any(!grepl("^[1-9]{5}$", states))) {
      refuse("each state must be five digits, such as \"11223\".")
    }
    matrix(as.integer(unlist(strsplit(states, ""))), ncol = 5L, byrow = TRUE)
  } else {
    as.matrix(states)
  }
  if (ncol(m) != 5L || any(!m %in% seq_len(L))) {
    refuse("each state needs five levels from 1 to ", L, ".")
  }
  storage.mode(m) <- "integer"
  dec <- matrix(cbind(0, vs$decrements)[cbind(rep(1:5, each = nrow(m)), as.vector(m))],
                ncol = 5L)
  ill <- rowSums(m > 1L) > 0L
  worst <- rowSums(m == L) > 0L
  start <- vs$start %||% 1
  out <- if (isTRUE(vs$multiplicative)) {
    start * (1 - dec[, 1L]) * (1 - dec[, 2L]) * (1 - dec[, 3L]) * (1 - dec[, 4L]) *
      (1 - dec[, 5L]) * (1 - ill * (vs$constant %||% 0)) * (1 - worst * (vs$worst %||% 0))
  } else {
    start - rowSums(dec) - ill * (vs$constant %||% 0) - worst * (vs$worst %||% 0)
  }
  if (length(terms)) out <- out - .pex_eq5d_term_loss(m, terms)
  if (length(fixed)) {
    hit <- match(paste0(m[, 1L], m[, 2L], m[, 3L], m[, 4L], m[, 5L]), names(fixed))
    out[!is.na(hit)] <- fixed[hit[!is.na(hit)]]
  }
  out
}

# The further terms of some EQ-5D value sets (D416), as the eq5d package
# defines them: whether each name is one, and the decrement they take off.
.pex_eq5d_terms <- c("D1", "I2", "I2square", "I3", "I3square", "C2square", "C3square", "O2",
                     "O3", "X5", "Z2", "Z3", "N4", "Num45sq", "MOAD", "PDAD")
.pex_eq5d_term_ok <- function(x) {
  x %in% .pex_eq5d_terms | grepl("^(MO|SC|UA|PD|AD)45$", x) |
    grepl("^(MO|SC|UA|PD|AD)[1-9](MO|SC|UA|PD|AD)[1-9]$", x)
}
.pex_eq5d_term_loss <- function(m, terms) {
  dims <- c("MO", "SC", "UA", "PD", "AD")
  n2 <- rowSums(m == 2L)
  n3 <- rowSums(m == 3L)
  n45 <- rowSums(m >= 4L)
  level <- \(d) m[, match(d, dims)]
  loss <- numeric(nrow(m))
  for (k in seq_along(terms)) {
    term <- names(terms)[k]
    x <- switch(term,
                D1 = pmax(rowSums(m > 1L) - 1L, 0L), I2 = pmax(n2 - 1L, 0L),
                I2square = pmax(n2 - 1L, 0L)^2, I3 = pmax(n3 - 1L, 0L),
                I3square = pmax(n3 - 1L, 0L)^2, C2square = n2^2, C3square = n3^2,
                O2 = n2 > 0L & n3 == 0L, O3 = n3 > 0L & n2 == 0L, X5 = n2 + n3 == 5L,
                Z2 = n2 > 0L & n3 > 0L, Z3 = (n3 > 0L) * n2, N4 = n45 > 0L,
                Num45sq = (n45 > 0L) * (n45 - 1L)^2,
                MOAD = (level("MO") - 1L) * (level("AD") - 1L),
                PDAD = (level("PD") - 1L) * (level("AD") - 1L),
                if (grepl("45$", term)) {
                  level(substr(term, 1L, 2L)) >= 4L
                } else {
                  level(substr(term, 1L, 2L)) == as.integer(substr(term, 3L, 3L)) &
                    level(substr(term, 4L, 5L)) == as.integer(substr(term, 6L, 6L))
                })
    loss <- loss + terms[[k]] * x
  }
  loss
}

#' The EQ-5D value sets built into pex_eq5d()
#'
#' Each value set that [pex_eq5d()] has built in (D394, D414, D416): its name,
#' the country whose general population valued the states, the version of the
#' EQ-5D, the value of the worst state (33333 or 55555), the DOI of its paper
#' and, where the paper has none, the book or report that gives it. Besides
#' the UK's and England's, every value set of the eq5d package's tables of
#' published value sets (Morton and Nijjar, version 0.17.1, MIT licence):
#' the EQ-5D-5L sets of 45 countries and a pooled Western preference pattern
#' (Japan's and Peru's also by discrete choice alone, Sweden's of 2020 beside
#' its current one), and the EQ-5D-3L sets of 31 countries by time trade-off
#' (the Netherlands' of 2006 beside its current one) and of 11 by a visual
#' analogue scale (marked VAS, 8 of them from Szende, Oppe and Devlin, eds.,
#' 2007, EQ-5D Value Sets: Inventory, Comparative Review and User Guide,
#' Springer), checked against the values the papers give. Cite the paper of
#' the value set you use.
#'
#' @return A data frame with `name`, `country`, `version`, `worst`, `doi` and
#'   `reference`.
#' @seealso [pex_eq5d()]
#' @export
#'
#' @examples
#' sets <- pex_eq5d_value_sets()
#' sets[sets$country %in% c("India", "United States", "Germany"), ]
pex_eq5d_value_sets <- function() {
  own <- data.frame(name = c("uk_3l", "uk_5l", "england_5l"),
                    country = c("United Kingdom", "United Kingdom", "England"),
                    version = c("EQ-5D-3L", "EQ-5D-5L", "EQ-5D-5L"),
                    doi = c("10.1097/00005650-199711000-00002", "10.1016/j.jval.2026.03.008",
                            "10.1002/hec.3564"), reference = NA_character_)
  out <- rbind(own, .pex_eq5d_set_papers)
  out$worst <- vapply(seq_len(nrow(out)), function(k) {
    pex_eq5d(if (out$version[k] == "EQ-5D-3L") "33333" else "55555", out$name[k])
  }, numeric(1))
  rownames(out) <- NULL
  out[, c("name", "country", "version", "worst", "doi", "reference")]
}

#' Map EQ-5D-3L answers to EQ-5D-5L values, or back, by the NICE DSU's mapping
#'
#' The NICE Decision Support Unit's mapping between the EQ-5D-3L and the
#' EQ-5D-5L (Hernández Alava, Pudney and Wailoo 2023; L39): the expected value
#' of a health state's answers, for a person of an age band and sex, on the
#' value set of the other version, from the DSU's own lookup tables. NICE's
#' interim methods statement of 27 August 2026 asks for it where only
#' EQ-5D-3L data are available: EQ-5D-3L answers mapped to the UK EQ-5D-5L
#' value set of Rowen et al. (2026), which the DSU's release of April 2026
#' uses (`from = "3L"`); EQ-5D-5L answers are valued directly with
#' [pex_eq5d()]'s `"uk_5l"`. The mapping from the EQ-5D-5L to the UK EQ-5D-3L
#' value set (`from = "5L"`) remains for topics started before that date. A
#' mean value, such as a group's published mean, maps as the DSU's commands
#' map it: the weighted mean of the other version's values over the states of
#' the age band and sex, each state weighted by Epanechnikov's kernel in the
#' distance of its value from the mean, within the bandwidth `bwidth`.
#'
#' PExEasy ships the United Kingdom's columns of the DSU's two tables of
#' April 2026, the values unchanged (D401). For another country's value sets,
#' or another release, download the DSU's R commands (free) from [its page on
#' the mapping between the EQ-5D-5L and the EQ-5D-3L](
#' https://www.sheffield.ac.uk/nice-dsu/methods-development/mapping-eq-5d-5l-3l)
#' and give its table `EQ5Dmap_table3.csv` (`from = "3L"`) or
#' `EQ5Dmap_table5.csv` (`from = "5L"`). Cite the mapping as the DSU asks:
#' Hernández Alava, Pudney and Wailoo (2023) and Hernández-Alava and Pudney
#' (2017), with Rowen et al. (2026) for the value set.
#'
#' @param x The health states: five-digit text such as `"11223"`, or a matrix
#'   or data frame of five columns (mobility, self-care, usual activities, pain
#'   or discomfort, anxiety or depression); with `bwidth`, mean values on the
#'   value set of the `from` version instead.
#' @param age Ages in years, from 16 to 100: one for each state or one for
#'   all. The DSU's age bands are 16 to 34, 35 to 44, 45 to 54, 55 to 64 and
#'   65 to 100.
#' @param sex `"male"` or `"female"` (or `"m"` and `"f"`, in any case): one for
#'   each state or one for all.
#' @param from The version of the answers: `"3L"`, mapped to the EQ-5D-5L
#'   value set, or `"5L"`, mapped to the EQ-5D-3L one.
#' @param table `NULL` for the UK's columns of the DSU's tables, built in; or
#'   the DSU's table of another release or country: the path of its CSV file,
#'   or a data frame read from it.
#' @param country The table's code of the country of the value sets: `"UK"`,
#'   or another country of the table, such as `"NL"`.
#' @param bwidth `NULL` for health states; for mean values, `"default"` (0.1
#'   for a mean above 0.6 and 0.4 otherwise, as the DSU's commands) or a
#'   number of 0 or more (0 as the DSU's 1e-6).
#'
#' @return The mapped values, one for each state or mean; `NA`, with a
#'   warning, for a mean that no state's value comes within the bandwidth of.
#' @references Hernández Alava M, Pudney S, Wailoo A (2023). Estimating the
#'   relationship between EQ-5D-5L and EQ-5D-3L: results from a UK population
#'   study. PharmacoEconomics 41, 199-207 (\doi{10.1007/s40273-022-01218-7}).
#'   Hernández-Alava M, Pudney S (2017). Econometric modelling of multiple
#'   self-reports of health states: the switch from EQ-5D-3L to EQ-5D-5L in
#'   evaluating drug therapies for rheumatoid arthritis. Journal of Health
#'   Economics 55, 139-152 (\doi{10.1016/j.jhealeco.2017.06.013}). Rowen D et
#'   al. (2026). A United Kingdom value set for the EQ-5D-5L. Value in Health
#'   29(5), 858-869 (\doi{10.1016/j.jval.2026.03.008}).
#' @seealso [pex_eq5d()]
#' @export
#'
#' @examples
#' pex_eq5d_map(c("11111", "21232", "33333"), age = 60, sex = "female")
#' pex_eq5d_map(c("11111", "21232"), age = 70, sex = "male", from = "5L")
#' pex_eq5d_map(0.692, age = 40, sex = "male", bwidth = "default")
#'
#' # The DSU's table of another country, here a made-up one in its form
#' bands <- c("18-34", "35-44", "45-54", "55-64", "65+")
#' tab <- expand.grid(state = c("11111", "21111"), band = bands, male = 0:1,
#'                    stringsAsFactors = FALSE)
#' dsu <- data.frame(
#'   `_Y3_1` = as.integer(substr(tab$state, 1, 1)), `_Y3_2` = 1L, `_Y3_3` = 1L,
#'   `_Y3_4` = 1L, `_Y3_5` = 1L, `_age5grp` = tab$band, `_male` = tab$male,
#'   `_U3UK` = ifelse(tab$state == "11111", 1, 0.883),
#'   `_EUUKcopula` = ifelse(tab$state == "11111", 0.98, 0.9) - 0.001 * tab$male,
#'   check.names = FALSE)
#' pex_eq5d_map(c("11111", "21111"), age = 60, sex = "female", table = dsu)
pex_eq5d_map <- function(x, age, sex, from = "3L", table = NULL, country = "UK", bwidth = NULL) {
  fn <- "pex_eq5d_map"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!(is.character(from) && length(from) == 1L && from %in% c("3L", "5L"))) {
    refuse("'from' must be \"3L\" or \"5L\".")
  }
  L <- if (from == "3L") 3L else 5L
  tab <- if (is.null(table)) {
    if (!identical(country, "UK")) {
      refuse("PExEasy has the UK's columns of the DSU's tables only: for the country '", country,
             "', give the DSU's table EQ5Dmap_table", L, ".csv from its R commands, free from ",
             "https://www.sheffield.ac.uk/nice-dsu/methods-development/mapping-eq-5d-5l-3l.")
    }
    key <- paste0("eq5d_map_", L)
    .pex_data_cache[[key]] <- .pex_data_cache[[key]] %||% .pex_eq5d_map_table(
      .pex_data("eq5d_map_uk.rds", "EQ-5D mapping tables")[[paste0("table", L)]], L, "UK", refuse)
  } else {
    .pex_eq5d_map_table(table, L, country, refuse)
  }
  means <- !is.null(bwidth)
  if (means) {
    if (!is.numeric(x) || length(x) == 0L || anyNA(x) || any(!is.finite(x))) {
      refuse("'x' must be mean values, finite numbers, where 'bwidth' is given.")
    }
    n <- length(x)
  } else {
    m <- if (is.character(x)) {
      if (any(!grepl("^[1-9]{5}$", x))) refuse("each state must be five digits, such as \"11223\".")
      matrix(as.integer(unlist(strsplit(x, ""))), ncol = 5L, byrow = TRUE)
    } else {
      as.matrix(x)
    }
    if (ncol(m) != 5L || nrow(m) == 0L || any(!m %in% seq_len(L))) {
      refuse("each EQ-5D-", L, "L state needs five levels from 1 to ", L, ".")
    }
    n <- nrow(m)
  }
  recycle <- function(v, what) {
    if (!(length(v) %in% c(1L, n))) refuse("give one '", what, "' for each value, or one for all.")
    rep_len(v, n)
  }
  if (!is.numeric(age) || anyNA(age) || any(age < 16 | age > 100)) {
    refuse("'age' must be ages in years from 16 to 100.")
  }
  age <- recycle(age, "age")
  s <- if (is.character(sex)) tolower(sex) else sex
  if (!is.character(s) || any(!s %in% c("male", "female", "m", "f"))) {
    refuse("'sex' must be \"male\" or \"female\".")
  }
  male <- as.integer(recycle(s, "sex") %in% c("male", "m"))
  band <- findInterval(age, c(16, 35, 45, 55, 65))
  if (!means) {
    storage.mode(m) <- "integer"
    out <- tab$target[tab$pos[.pex_eq5d_map_index(m, band, male, L)]]
    if (anyNA(out)) {
      warning(fn, "(): the table gives no value for ", sum(is.na(out)), " of the states.",
              call. = FALSE)
    }
    return(out)
  }
  bw <- if (identical(bwidth, "default")) {
    ifelse(x > 0.6, 0.1, 0.4)
  } else {
    if (!is.numeric(bwidth) || anyNA(bwidth) || any(bwidth < 0)) {
      refuse("'bwidth' must be \"default\" or a number of 0 or more.")
    }
    recycle(bwidth, "bwidth")
  }
  bw[bw == 0] <- 1e-6
  group <- paste(band, male)
  out <- vapply(seq_len(n), function(i) {
    r <- tab$groups[[group[i]]]
    d <- tab$u[r] - x[i]
    w <- ifelse(abs(d) >= bw[i], 0, 1 - (d / bw[i])^2)
    stats::weighted.mean(tab$target[r], w)
  }, numeric(1))
  bad <- !is.finite(out)
  if (any(bad)) {
    warning(fn, "(): no state's value comes within the bandwidth of ", sum(bad), " of the ",
            "means; give a larger 'bwidth'.", call. = FALSE)
    out[bad] <- NA_real_
  }
  out
}

# The position of each state (a matrix of five levels from 1 to L), age band
# (1 to 5) and sex (male 1 or 0) among the 10 L^5 of a mapping table.
.pex_eq5d_map_index <- function(m, band, male, L) {
  (drop((m - 1L) %*% L^(4:0)) * 5 + band - 1) * 2 + male + 1
}

# The NICE DSU's mapping table for answers of L levels and the value sets of
# `country`: each row's value on its own version's set `u` (rounded to 10
# places, as the DSU's commands round it) and expected value on the other's
# `target`; the row of each state, age band and sex (`pos`, by
# .pex_eq5d_map_index()); and the rows of each age band (1 to 5, the order
# of its labels, as the DSU's commands number them) and sex (`groups`, named
# "band male"). Its columns are named as in the DSU's file (_Y3_1) or as
# read.csv() renames them (X_Y3_1).
.pex_eq5d_map_table <- function(table, L, country, refuse) {
  if (is.character(table) && length(table) == 1L) {
    if (!file.exists(table)) refuse("there is no file '", table, "'.")
    table <- utils::read.csv(table, check.names = FALSE, stringsAsFactors = FALSE)
  }
  if (!is.data.frame(table)) refuse("'table' must be the path of the DSU's CSV file or a data frame.")
  names(table) <- sub("^X_", "_", names(table))
  if (!(is.character(country) && length(country) == 1L && !is.na(country))) {
    refuse("'country' must be one code, such as \"UK\".")
  }
  dims <- paste0("_Y", L, "_", 1:5)
  own <- paste0("_U", L, country)
  other <- paste0("_EU", country, "copula")
  need <- c(dims, "_age5grp", "_male")
  if (!all(need %in% names(table))) {
    refuse("this is not the DSU's table EQ5Dmap_table", L, ".csv: it lacks ",
           paste(setdiff(need, names(table)), collapse = ", "), ".")
  }
  if (!all(c(own, other) %in% names(table))) {
    refuse("the table has no columns ", own, " and ", other, " for the country '", country, "'.")
  }
  band <- as.integer(factor(table[["_age5grp"]]))
  male <- as.integer(table[["_male"]])
  levels <- as.matrix(table[dims])
  if (max(band) != 5L || !all(male %in% 0:1) || !all(levels %in% seq_len(L))) {
    refuse("the table must have the DSU's five age bands, sexes 0 and 1 and levels 1 to ", L, ".")
  }
  pos <- rep(NA_integer_, 10L * L^5)
  pos[.pex_eq5d_map_index(levels, band, male, L)] <- seq_along(band)
  list(pos = pos, u = round(as.numeric(table[[own]]), 10), target = as.numeric(table[[other]]),
       groups = split(seq_along(band), paste(band, male)))
}

# The app's choices of value set (D414, D416): the UK's and England's, then
# every other set by country and version.
.pex_eq5d_set_choices <- function() {
  own <- c("UK, EQ-5D-3L (Dolan 1997)" = "uk_3l", "UK, EQ-5D-5L (Rowen et al. 2026)" = "uk_5l",
           "England, EQ-5D-5L (Devlin et al. 2018)" = "england_5l")
  p <- .pex_eq5d_set_papers
  c(own, stats::setNames(p$name, paste0(p$country, ", ", p$version)))
}
