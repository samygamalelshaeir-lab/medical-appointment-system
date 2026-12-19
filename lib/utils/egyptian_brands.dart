/// Egyptian brand names, resolved to the active ingredient the label source
/// indexes.
///
/// Every row here is data, not judgement. A row exists only when all of these
/// hold, and the build that produced it checked each one:
///
/// * Two separately published Egyptian drug datasets list the same brand with
///   the same active ingredient: eg-drugs (github.com/mahmoudfalous/eg-drugs,
///   CC BY 4.0) and egyptian-drug-database
///   (github.com/karem505/egyptian-drug-database, CC0). The row records the
///   product names each dataset used in
///   docs/egyptian-brands-sources.csv.
/// * The ingredient is one openFDA answers for. The exact name in `searched`
///   returns at least one label from api.fda.gov. An ingredient the source has
///   no label for is not mapped, because the screen would still end in "not
///   found".
/// * Combination products keep every ingredient, in the order the register
///   lists them; `searched` is the first of them.
///
/// Brand families: when every product sold under a brand shares one active
/// ingredient (PONSTAN, whose only registered product is PONSTAN FORTE), the
/// bare brand is also a row, flagged `family`. A family that mixes ingredients
/// gets no bare-brand row, so nothing is guessed.
///
/// A row is never added by hand and an ingredient is never recalled from
/// memory. Anything not in this table keeps the honest "not found" answer.
library;

/// One Egyptian brand name and the ingredient it resolves to.
class EgyptianBrand {
  /// The brand as a person types it, lower case.
  final String brand;

  /// The Arabic brand name, empty when the sources disagree on it.
  final String arabic;

  /// Active ingredients, in the order the register lists them.
  final List<String> ingredients;

  /// The ingredient actually sent to the label source.
  final String searched;

  /// True when the row stands for a whole brand family rather than one product.
  final bool family;

  const EgyptianBrand({
    required this.brand,
    required this.arabic,
    required this.ingredients,
    required this.searched,
    required this.family,
  });
}

/// The rows. One per line: brand | ingredients | searched | arabic | p or f.
const String _rows = '''
abilia|aripiprazole|aripiprazole|ابيليا|p
abilify maintena|aripiprazole|aripiprazole|أبيليفي ماينتينا . بريفيلليد سيرينجي|p
abilify|aripiprazole|aripiprazole|ابيليفاي|p
abimol|acetaminophen|acetaminophen|ابيمول|p
acetalgan|acetaminophen|acetaminophen|اسيتالجان|p
acetasee|prednisolone|prednisolone|اسيتاسى|p
actifast|diclofenac|diclofenac|اكتيفاست|p
actimaxvit|vitamins|vitamins|اكتيماكس فيت|p
actimoxiflox|moxifloxacin|moxifloxacin|اكتيموكسيفلوكس|p
activent|albuterol|albuterol|اكتيفنت|p
acti|vonoprazan|vonoprazan|اكتي|p
actriazole|fluconazole|fluconazole|أكتريازولي|p
adant|hyaluronate|hyaluronate|ادانت|p
adaptan|gabapentin|gabapentin|ادابتان|p
adcoclindace|clindamycin|clindamycin|ادكوكلينداس|p
adol|acetaminophen|acetaminophen|ادول|p
adrobega|atorvastatin|atorvastatin|ادروبيجا|p
advanced vitamin|vitamin c|vitamin c|ادفانسد فيتامين سي|f
advancrib|moxifloxacin|moxifloxacin|ادفانكريب|p
advochol|rosuvastatin|rosuvastatin|ادفوكول|p
advoxin|moxifloxacin|moxifloxacin|ادفوكسين|p
adwiflam|diclofenac|diclofenac|ادويفلام|p
adwifloxacen|moxifloxacin|moxifloxacin|ادويفلوكساسين|p
adwiprazole|aripiprazole|aripiprazole|ادويبرازول|p
adwisept|povidone iodine|povidone iodine|ادويسيبت|p
aerius|desloratadine|desloratadine|ايريوس|p
aerolin|albuterol|albuterol|ايرولين|p
alcofan|ketoprofen|ketoprofen|الكوفان|p
alemox|amoxicillin|amoxicillin|اليموكس|p
alergaway|desloratadine|desloratadine|الرجاواي|p
alertam|fexofenadine|fexofenadine|اليرتام|p
alexgenta|gentamicin|gentamicin|اليكسجينتا|p
alexodiab|metformin|metformin|اليكسودياب|p
alfacef|levofloxacin|levofloxacin|الفاسيف|p
alfaclindamycin|clindamycin|clindamycin|الفاكلينداميسين|p
alfaspect|levofloxacin|levofloxacin|الفاسبكت|p
alkanazole|fluconazole|fluconazole|الكانازول|p
alkor plus|ezetimibe+simvastatin|ezetimibe|الكور بلس|p
all one vitamin|vitamin c|vitamin c|ال ون فيتامين سى|f
allerex|fexofenadine|fexofenadine|اليريكس|p
allerfen|fexofenadine|fexofenadine|اليرفين|p
allergyna|fexofenadine|fexofenadine|اليرجينا|p
alphafen|ibuprofen|ibuprofen|الفافين|p
altomanira|ezetimibe+simvastatin|ezetimibe|التومانيرا|p
alveotrack|albuterol|albuterol|الفيوتراك|p
amaryl|glimepiride|glimepiride|اماريل|p
amavarol|cholecalciferol|cholecalciferol|امافارول|p
amoclawin|amoxicillin+clavulanic acid|amoxicillin|اموكلاوين|p
amocomb cream|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|اموكومب كريم|p
amocomb|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|اموكومب كريم|f
amophage|metformin|metformin|اموفاج|p
amovit c|vitamin c|vitamin c|اموفيت سي|p
amoxicid|amoxicillin|amoxicillin|اموكسيسيد|p
amoxil fort|amoxicillin|amoxicillin|اموكسيل فورت|p
amoxilanic|amoxicillin+clavulanic acid|amoxicillin|اموكسيلانيك|p
amoxil|amoxicillin|amoxicillin|اموكسيل|p
amoxycillin|amoxicillin|amoxicillin|اموكسيسيلين|p
ampictam|ampicillin+sulbactam|ampicillin|امبيكتام|p
ampofer|iron|iron|امبوفير|p
amriflucan|fluconazole|fluconazole|امريفلوكان|p
amrizole|metronidazole|metronidazole|امريزول|p
analgiprof|ibuprofen|ibuprofen|انالجي بروف|p
andagra|sildenafil|sildenafil|انداجرا|p
andequepine|quetiapine|quetiapine|انديكويبين|p
andogablin|pregabalin|pregabalin|اندوجابلين|p
andoglycemic xr|metformin|metformin|أندوجليسيميك كسر|p
andoglycemic|metformin|metformin|أندوجليسيميك كسر|f
andopentene xr|gabapentin|gabapentin|أندوبينتيني كسر|p
andopentene|gabapentin|gabapentin|أندوبينتيني كسر|f
andorivaban|rivaroxaban|rivaroxaban|اندوريفابان|p
anestacon|fluconazole|fluconazole|انيستاكون|p
anschlarin syrup|iron|iron|انشلارين شراب|p
anschlarin|iron|iron|انشلارين شراب|f
antichol|atorvastatin|atorvastatin|انتيكول|p
antiflam|diclofenac|diclofenac|انتيفلام|p
antopral|pantoprazole|pantoprazole|انتوبرال|p
anuva|diclofenac|diclofenac|انوفا|p
anzatax|paclitaxel|paclitaxel|أنزاتاكس /مل|p
anzoptima|acetaminophen|acetaminophen|انزوبتيما|p
aperitif syrup|multivitamins+minerals|multivitamins|ابريتيف شراب|p
aperitif|multivitamins+minerals|multivitamins|ابريتيف شراب|f
apexidone|risperidone|risperidone|ابيكسيدون|p
apicorte forte|prednisolone|prednisolone|ابيكورت فورت|p
apicorte|prednisolone|prednisolone|ابيكورت فورت|f
apigent|gentamicin|gentamicin|ابيجينت|p
apilipex|aripiprazole|aripiprazole|ابيليبكس|p
apipe|aripiprazole|aripiprazole|ابيب|p
aqualarm intensive ud eye drops|hyaluronate|hyaluronate|اكوالارم يو دى قطرة للعين|p
aqualarm intensive ud eye|hyaluronate|hyaluronate|اكوالارم يو دى قطرة للعين|f
aqualarm intensive ud|hyaluronate|hyaluronate|اكوالارم يو دى قطرة للعين|f
aqualarm intensive|hyaluronate|hyaluronate|اكوالارم يو دى قطرة للعين|f
aqualarm u p intensive eye drops|hyaluronate|hyaluronate|اكوالارم انتنسف قطرة عين|p
aqualarm u p intensive eye|hyaluronate|hyaluronate|اكوالارم انتنسف قطرة عين|f
aqualarm u p intensive|hyaluronate|hyaluronate|اكوالارم انتنسف قطرة عين|f
aqualarm u p|hyaluronate|hyaluronate|اكوالارم انتنسف قطرة عين|f
aqualarm u|hyaluronate|hyaluronate|اكوالارم انتنسف قطرة عين|f
aqualarm|hyaluronate|hyaluronate|اكوالارم يو دى قطرة للعين|f
arabcofloroquin|ciprofloxacin|ciprofloxacin|ارابكوفلوروكين|p
ardoximag|esomeprazole|esomeprazole|اردوكسيماج|p
arepexane|aripiprazole|aripiprazole|اريبكسان|p
arilobe|aripiprazole|aripiprazole|اريلوب|p
aripipracare|aripiprazole|aripiprazole|اريبيبراكير|p
aripiprex|aripiprazole|aripiprazole|أريبيبريكس|p
arkadolow|acetaminophen|acetaminophen|اركادولو|p
arromaprazan|vonoprazan|vonoprazan|ارومابرازان|p
arthrofast|diclofenac|diclofenac|ارثروفاست|p
articavol|diclofenac|diclofenac|ارتيكافول|p
ascokarm|vitamin c|vitamin c|اسكوكارم|p
ascor cream|vitamin c|vitamin c|اسكور كريم|p
ascorbacil|vitamin c|vitamin c|اسكورباسيل|p
ascorbic acid oral drops|vitamin c|vitamin c|اسكوربيك اسيد نقط بالفم|p
ascorbic acid oral|vitamin c|vitamin c|اسكوربيك اسيد نقط بالفم|f
ascorbic acid|vitamin c|vitamin c|اسكوربيك اسيد نقط بالفم|f
ascorbic|vitamin c|vitamin c|اسكوربيك اسيد نقط بالفم|f
ascorbovit|vitamin c|vitamin c|اسكوربافيت|p
ascor|vitamin c|vitamin c|اسكور كريم|f
asmakast paediatric|montelukast|montelukast|ازماكاست اطفال|p
asmakast|montelukast|montelukast|ازماكاست|p
asmalair|montelukast|montelukast|ازمالير|p
asthmarelief|albuterol|albuterol|ازماريليف|p
atcolipox|atorvastatin|atorvastatin|اتكوليبوكس|p
atcovomset|ondansetron|ondansetron|اتكوفوميست|p
atmecipia|escitalopram|escitalopram|اتميسيبيا|p
atmiprazole|esomeprazole|esomeprazole|اتميبرازول|p
atorstat|atorvastatin|atorvastatin|اتورستات|p
ator|atorvastatin|atorvastatin|اتور|p
augicetamide|acetaminophen|acetaminophen|اوجيسيتاميد|p
augmacillin|amoxicillin+clavulanic acid|amoxicillin|اوجماسيللين|p
augmentin adults|amoxicillin+clavulanic acid|amoxicillin|اوجمنتين|p
augmentin duo|amoxicillin+clavulanic acid|amoxicillin|اوجمنتين ديو|p
augmentin|amoxicillin+clavulanic acid|amoxicillin|اوجمنتين|p
augram|amoxicillin+clavulanic acid|amoxicillin|اوجرام|p
aujed|amoxicillin+clavulanic acid|amoxicillin|اوجيد|p
avalox|moxifloxacin|moxifloxacin|افالوكس|p
averobios|amoxicillin+clavulanic acid|amoxicillin|افيروبيوس|p
averopreg|pregabalin|pregabalin|افيروبريج|p
awadicipro|ciprofloxacin|ciprofloxacin|اواديسيبرو|p
awadilevo|levofloxacin|levofloxacin|اوادايليفو|p
awadist joint|acetaminophen|acetaminophen|اواديست جوينت|p
awadist|acetaminophen|acetaminophen|اواديست|p
azalide|azithromycin|azithromycin|أزاليدي|p
azatribact|azithromycin|azithromycin|ازاتريباكت|p
azetasine|ezetimibe+simvastatin|ezetimibe|ازيتاسين|p
azgoflox|moxifloxacin|moxifloxacin|ازجوفلوكس|p
azi once|azithromycin|azithromycin|أزي-أونسي|p
azimacron|azithromycin|azithromycin|ازيماكرون|p
azindamon|azithromycin|azithromycin|ازيندامون|p
azirowa|azithromycin|azithromycin|ازيروا|p
azitanad|azithromycin|azithromycin|ازيتاناد|p
azithrochidia|azithromycin|azithromycin|ازيثرو كيديا|p
azithroglob|azithromycin|azithromycin|ازيثروجلوب|p
azithromash|azithromycin|azithromycin|ازيثروماش|p
azithromin|azithromycin|azithromycin|ازيثرومين|p
azithrotreat|azithromycin|azithromycin|ازيثروتريت|p
aziwok|azithromycin|azithromycin|ازيووك|p
azomycin|azithromycin|azithromycin|ازومايسين|p
azrolanta|azithromycin|azithromycin|ازرولانتا|p
azrolid|azithromycin|azithromycin|ازروليد|p
baby relief|diclofenac|diclofenac|بيبي ريليف|p
bactiflox|ciprofloxacin|ciprofloxacin|باكتيفلوكس|p
badozithro|azithromycin|azithromycin|بادوزيثرو|p
balanceron drops|iron|iron|بالانسيرون نقط فم|p
balanceron|iron|iron|بالانسيرون نقط فم|f
balinozar|pregabalin|pregabalin|بالينوزار|p
bana cal syrup|multivitamins+minerals|multivitamins|بانا كال شراب|p
bana cal|multivitamins+minerals|multivitamins|بانا كال شراب|f
bana|multivitamins+minerals|multivitamins|بانا كال شراب|f
baskinta|ketoprofen|ketoprofen|باسكينتا|p
beco c syrup|vitamins|vitamins|بيكو-سي شراب|p
beco c|vitamins|vitamins|بيكو-سي شراب|f
bemastrim|rosuvastatin|rosuvastatin|بيماستريم|p
betadine antiseptic soln|povidone iodine|povidone iodine|بيتادين مطهر|p
betadine antiseptic solution|povidone iodine|povidone iodine|بيتادين محلول مطهر|p
betadine antiseptic|povidone iodine|povidone iodine|بيتادين مطهر|f
betadine dry powder spray|povidone iodine|povidone iodine|بيتادين بودرة جافة سبراي بخاخ|p
betadine dry powder|povidone iodine|povidone iodine|بيتادين بودرة جافة سبراي بخاخ|f
betadine dry|povidone iodine|povidone iodine|بيتادين بودرة جافة سبراي بخاخ|f
betadine mouth wash gargle|povidone iodine|povidone iodine|بيتادين غرغرة للفم|p
betadine mouth wash|povidone iodine|povidone iodine|بيتادين غرغرة للفم|f
betadine mouth|povidone iodine|povidone iodine|بيتادين غرغرة للفم|f
betadine shampoo|povidone iodine|povidone iodine|بيتادين شامبو|p
betadine skin cleanser|povidone iodine|povidone iodine|بيتادين منظف للجلد|p
betadine skin|povidone iodine|povidone iodine|بيتادين منظف للجلد|f
betadine surgical scrub|povidone iodine|povidone iodine|بيتادين منظف جراحي|p
betadine surgical|povidone iodine|povidone iodine|بيتادين منظف جراحي|f
betadine vaginal douche|povidone iodine|povidone iodine|بيتادين دش مهبلي|p
betadine vaginal|povidone iodine|povidone iodine|بيتادين دش مهبلي|f
betadine|povidone iodine|povidone iodine|بيتاديني|p
betanil|povidone iodine|povidone iodine|بيتانيل|p
betasept antiseptic soln|povidone iodine|povidone iodine|بيتاسيبت|p
betasept antiseptic|povidone iodine|povidone iodine|بيتاسيبت|f
betasept|povidone iodine|povidone iodine|بيتاسيبت|f
betavidone|povidone iodine|povidone iodine|بيتافيدون|p
bi alcofan|ketoprofen|ketoprofen|باي-الكوفان|p
bi ketogesic|ketoprofen|ketoprofen|باي-كيتوجيسيك|p
bi profenid|ketoprofen|ketoprofen|باي بروفينيد|p
biocorneal|hyaluronate|hyaluronate|بيوكورنيل|p
biogentacin|gentamicin|gentamicin|بيوجنتاسين|p
biomox|amoxicillin|amoxicillin|بيوموكس|p
biorazo|esomeprazole|esomeprazole|بيورازو|p
biorosuvin|rosuvastatin|rosuvastatin|بيوروزوفين|p
bioticaflox|levofloxacin|levofloxacin|بيوتيكافلوكس|p
biovanic|levofloxacin|levofloxacin|بيوفانيك|p
bioworld|levofloxacin|levofloxacin|بيوورلد|p
bone d|cholecalciferol|cholecalciferol|بون دي|p
bonediviton|cholecalciferol|cholecalciferol|بونيديفيتون|p
bonefit|cholecalciferol|cholecalciferol|بونفيت|p
borgastatin|atorvastatin|atorvastatin|بورجاستاتين|p
boston bostofer|iron|iron|بوسطن بوستوفير|p
bravodine|povidone iodine|povidone iodine|برافوديني|p
brevy|desloratadine|desloratadine|بريفي|p
brilliant|sildenafil|sildenafil|بريليانت|p
broadasept|povidone iodine|povidone iodine|بروداسبت|p
bromed d|cholecalciferol|cholecalciferol|بروميد د|p
bromed|cholecalciferol|cholecalciferol|بروميد د|f
broncal|albuterol|albuterol|برونكال اس ار|p
broncholin s|albuterol|albuterol|برونكولين اس|p
broncholin|albuterol|albuterol|برونكولين اس|f
bronchoterol syrup|albuterol|albuterol|برونكوتيرول شراب|p
bronchoterol|albuterol|albuterol|برونكوتيرول شراب|f
bronchovent|albuterol|albuterol|برونكوفنت|p
brufemol n susp|ibuprofen|ibuprofen|بروفيمول ان معلق|p
brufemol n|ibuprofen|ibuprofen|بروفيمول ان معلق|f
brufemol|ibuprofen|ibuprofen|بروفيمول ان معلق|f
brufen retard|ibuprofen|ibuprofen|بروفين ريتارد|p
brufen|ibuprofen|ibuprofen|بروفين|p
bumexazole|metronidazole|metronidazole|بوميكسازول|p
butalin|albuterol|albuterol|بوتالين بخاخة|p
c apex|vitamin c|vitamin c|ك-أبيكس|p
c retard|vitamin c|vitamin c|سي-ريتارد|p
c safe|vitamin c|vitamin c|سي-سيف|p
c vit drops|vitamin c|vitamin c|سي فيت نقط|p
c viton|vitamin c|vitamin c|سي فيتون|p
c vit|vitamin c|vitamin c|سي فيت نقط|f
cadepro d|cholecalciferol|cholecalciferol|كاديبرو دى|p
cadepro|cholecalciferol|cholecalciferol|كاديبرو دى|f
calcipcort oint|betamethasone+calcipotriol|betamethasone|كالسيبكورت مرهم|p
calcipcort|betamethasone+calcipotriol|betamethasone|كالسيبكورت مرهم|f
calcipoheal cort oint|betamethasone+calcipotriol|betamethasone|كالسيبوهيل-كورت مرهم|p
calcipoheal cort|betamethasone+calcipotriol|betamethasone|كالسيبوهيل-كورت مرهم|f
candeurazole|fluconazole|fluconazole|كانديورازول|p
catafast|diclofenac|diclofenac|كتافاست|p
cataflam|diclofenac|diclofenac|كتافلام|p
catafly|diclofenac|diclofenac|كتافلاي معلق زجاجة|p
cazet|ezetimibe+simvastatin|ezetimibe|كازيت|p
cebion|vitamin c|vitamin c|سيبيون|p
cedem c|vitamin c|vitamin c|سيدم سي|p
cedem|vitamin c|vitamin c|سيدم سي|f
cefalomash|cefotaxime|cefotaxime|سيفالوماش|p
cefause|cefotaxime|cefotaxime|سيفايوز|p
cefaxim|cefotaxime|cefotaxime|سيفاكسيم|p
cefaxone|ceftriaxone|ceftriaxone|سيفاكسون|p
cefaxotrez|ceftriaxone|ceftriaxone|سيفاكسوتريز|p
cefomerican|cefotaxime|cefotaxime|سيفومريكان|p
ceforan|cefotaxime|cefotaxime|سيفوران|p
cefotax|cefotaxime|cefotaxime|سيفوتاكس|p
cefotrix|ceftriaxone|ceftriaxone|سيفوتريكس|p
cemicresto|rosuvastatin|rosuvastatin|سيميكريستو|p
centalify|aripiprazole|aripiprazole|سنتاليفاي|p
centravita vit d|cholecalciferol|cholecalciferol|سنترافيتا فيت د|p
centrum silver with lutein|multivitamins+minerals|multivitamins|سينتروم سيلفر باللوتين|p
centrum silver with|multivitamins+minerals|multivitamins|سينتروم سيلفر باللوتين|f
centrum silver|multivitamins+minerals|multivitamins|سينتروم سيلفر باللوتين|f
centrum|multivitamins+minerals|multivitamins|سينتروم سيلفر باللوتين|f
cetal|acetaminophen|acetaminophen|سيتال|p
cetamol|acetaminophen|acetaminophen|سيتامول|p
cevarol|vitamin c|vitamin c|سيفارول|p
cevatron|vitamin c|vitamin c|سيفاترون|p
cevilene|vitamin c|vitamin c|سيفيلين|p
cevitil|vitamin c|vitamin c|سيفيتيل|p
chenaromita|clindamycin|clindamycin|كيناروميتا من|p
cholerose|rosuvastatin|rosuvastatin|كوليروز|p
cholestglob|atorvastatin|atorvastatin|كوليستجلوب|p
cialis|tadalafil|tadalafil|سياليس|p
cialong|tadalafil|tadalafil|سيالونج|p
cidomycin|gentamicin|gentamicin|سيدومايسين|p
cidophage|metformin|metformin|سيدوفاج|p
ciloxan|ciprofloxacin|ciprofloxacin|سيلوكسان|p
cinoflokeen|levofloxacin|levofloxacin|سينوفلوكين|p
cipalafil|tadalafil|tadalafil|سيبالافيل|p
cipralex|escitalopram|escitalopram|سيبرالكس|p
cipramaline|escitalopram|escitalopram|سيبرامالين|p
ciprapro|escitalopram|escitalopram|سيبرابرو|p
cipro sol|ciprofloxacin|ciprofloxacin|سيبرو سول|p
ciprobay|ciprofloxacin|ciprofloxacin|سيبروباي|p
ciprocinoro|ciprofloxacin|ciprofloxacin|سيبروسينورو|p
ciprocin|ciprofloxacin|ciprofloxacin|سيبروسين|p
ciprofar|ciprofloxacin|ciprofloxacin|سيبروفار|p
ciprofloxiraz|ciprofloxacin|ciprofloxacin|سيبروفلوكسيراز|p
ciprofox|ciprofloxacin|ciprofloxacin|سيبروفوكس قطرة عين|p
cipromax|ciprofloxacin|ciprofloxacin|سيبروماكس|p
cipromega xl|ciprofloxacin|ciprofloxacin|سيبروميجا اكس ال|p
cipromega|ciprofloxacin|ciprofloxacin|سيبروميجا اكس ال|f
ciproquin|ciprofloxacin|ciprofloxacin|سيبروكين|p
ciprotak xl|ciprofloxacin|ciprofloxacin|سيبروتاك اكس ال|p
ciprotak|ciprofloxacin|ciprofloxacin|سيبروتاك اكس ال|f
ciproxil xl|ciprofloxacin|ciprofloxacin|سيبروكسيل -اكس ال|p
ciproxil|ciprofloxacin|ciprofloxacin|سيبروكسيل -اكس ال|f
cipro|ciprofloxacin|ciprofloxacin|سيبرو|p
citalomep|escitalopram|escitalopram|سيتالوميب|p
citapronex|escitalopram|escitalopram|سيتابرونكس|p
citrivol|vitamin c|vitamin c|سيتريفول|p
claforan|cefotaxime|cefotaxime|كلافوران|p
clasynmo|amoxicillin+clavulanic acid|amoxicillin|كلاسينمو|p
clavimox|amoxicillin+clavulanic acid|amoxicillin|كلافيموكس|p
claviperdone|risperidone|risperidone|كلافيبيردون|p
clavocillin|amoxicillin+clavulanic acid|amoxicillin|كلافوسيلين|p
clavosigma|amoxicillin+clavulanic acid|amoxicillin|كلافوسيجما|p
clavucin|amoxicillin+clavulanic acid|amoxicillin|كلافوسين|p
clear air|montelukast|montelukast|كلير اير|p
clinacyn t|clindamycin|clindamycin|كليناسين تي محلول|p
clinacyn|clindamycin|clindamycin|كليناسين|p
clincin|clindamycin|clindamycin|كلينسين|p
clindacin adco|clindamycin|clindamycin|كلينداسين أدكو|p
clindacin kahira|clindamycin|clindamycin|كلينداسين|p
clindacine art|clindamycin|clindamycin|كلينداسيني أرت|p
clindacine|clindamycin|clindamycin|كلينداسيني أرت|f
clindacin|clindamycin|clindamycin|كلينداسين|f
clindam|clindamycin|clindamycin|كليندام|p
clindasol|clindamycin|clindamycin|كلينداسول|p
clindaval|clindamycin|clindamycin|كليندافال|p
clindavert|clindamycin|clindamycin|كليندافيرت|p
clinocid|clindamycin|clindamycin|كلينوسيد|p
closeas|cod liver oil|cod liver oil|كلوسيز|p
co avazir eye oint|dexamethasone+tobramycin|dexamethasone|كو افازير مرهم للعين|p
co avazir eye susp drops|dexamethasone+tobramycin|dexamethasone|كو- افازير قطرة عين معلق|p
co avazir eye susp|dexamethasone+tobramycin|dexamethasone|كو- افازير قطرة عين معلق|f
co avazir eye|dexamethasone+tobramycin|dexamethasone|كو افازير مرهم للعين|f
co avazir|dexamethasone+tobramycin|dexamethasone|كو افازير مرهم للعين|f
combilow eye drops|dorzolamide+timolol|dorzolamide|كومبيلو قطرة عين|p
combilow eye|dorzolamide+timolol|dorzolamide|كومبيلو قطرة عين|f
combilow|dorzolamide+timolol|dorzolamide|كومبيلو قطرة عين|f
concor|bisoprolol|bisoprolol|كونكور|p
congestal|chlorpheniramine+acetaminophen+pseudoephedrine|chlorpheniramine|كونجستال|p
conida|glimepiride|glimepiride|كونيدا|p
contafever n|ibuprofen|ibuprofen|كونتافيفر ان|p
contafever|ibuprofen|ibuprofen|كونتافيفر ان|f
controloc|pantoprazole|pantoprazole|كونترولوك|p
conventin xr|gabapentin|gabapentin|كونفنتين اكس ار|p
conventin|gabapentin|gabapentin|كونفينتين|p
convugabalin|pregabalin|pregabalin|كونفوجابالين|p
copadavon|vonoprazan|vonoprazan|كوبادافون|p
copadtada|tadalafil|tadalafil|كوبادتادا|p
copagaramon|metronidazole|metronidazole|كوباجارامون|p
cosmofer|iron|iron|كوزموفير|p
cosopt eye drops|dorzolamide+timolol|dorzolamide|كوسوبت قطرة عين|p
cosopt eye|dorzolamide+timolol|dorzolamide|كوسوبت قطرة عين|f
cosopt|dorzolamide+timolol|dorzolamide|كوسوبت قطرة عين|f
crestatin|rosuvastatin|rosuvastatin|كريستاتين|p
crestolip|rosuvastatin|rosuvastatin|كريستوليب|p
crestor|rosuvastatin|rosuvastatin|كريستور|p
curam|amoxicillin+clavulanic acid|amoxicillin|كيورام|p
curapergix|pregabalin|pregabalin|كيورابيرجيكس|p
curavisc|hyaluronate|hyaluronate|كيورافيسك|p
cyanaro|azithromycin|azithromycin|سيانارو|p
d dep|cholecalciferol|cholecalciferol|د.ديب|p
d life|cholecalciferol|cholecalciferol|دي لايف|p
d trol|cholecalciferol|cholecalciferol|دي ترول|p
daivobet topical gel|betamethasone+calcipotriol|betamethasone|دايفوبيت جل موضعي|p
daivobet topical oint|betamethasone+calcipotriol|betamethasone|دايفوبيت|p
daivobet topical|betamethasone+calcipotriol|betamethasone|دايفوبيت|f
daivobet|betamethasone+calcipotriol|betamethasone|دايفوبيت|f
dajuanofen|ibuprofen|ibuprofen|داجوانوفين|p
dal port|cholecalciferol|cholecalciferol|دال-بورت|p
dalacin c|clindamycin|clindamycin|دالاسين سي|p
dalacin t|clindamycin|clindamycin|دالاسين تي|p
dalacin|clindamycin|clindamycin|دالاسين|p
daldrop|cholecalciferol|cholecalciferol|دالدروب|p
dally mez|cholecalciferol|cholecalciferol|دالي ميز نقط بالفم|p
dally|cholecalciferol|cholecalciferol|دالي ميز نقط بالفم|f
dalukan|cholecalciferol|cholecalciferol|دالوكان|p
danasetron|ondansetron|ondansetron|داناسيترون|p
danofran|ondansetron|ondansetron|دانوفران|p
danset|ondansetron|ondansetron|دانست|p
davalindi|cholecalciferol|cholecalciferol|دافاليندي|p
debacolev|levofloxacin|levofloxacin|ديباكوليف|p
debedone antiseptic sol|povidone iodine|povidone iodine|ديبيدون|p
debedone antiseptic|povidone iodine|povidone iodine|ديبيدون|f
debedone liquid soap|povidone iodine|povidone iodine|ديبيدون|p
debedone liquid|povidone iodine|povidone iodine|ديبيدون|f
debedone|povidone iodine|povidone iodine|ديبيدون|f
decapreno|cholecalciferol|cholecalciferol|ديكابرينو|p
declofenac|diclofenac|diclofenac|ديكلوفيناك|p
declopegal k|diclofenac|diclofenac|ديكلوبيجال|p
declophen fast|diclofenac|diclofenac|ديكلوفين فاست|p
declophen s r|diclofenac|diclofenac|ديكلوفين اس.آر|p
declophen s|diclofenac|diclofenac|ديكلوفين اس.آر|f
declophen|diclofenac|diclofenac|ديكلوفين|p
deconadal|rosuvastatin|rosuvastatin|ديكونادال|p
delarex|desloratadine|desloratadine|ديلاريكس|p
delmonkast|montelukast|montelukast|ديلمونكاست|p
delmoxa|moxifloxacin|moxifloxacin|دلموكسا|p
delora stop|desloratadine|desloratadine|ديلورا ستوب|p
delora|desloratadine|desloratadine|ديلورا ستوب|f
delotax|cholecalciferol|cholecalciferol|ديلوتاكس|p
delpanto|pantoprazole|pantoprazole|دلبانتو|p
delpedox|amoxicillin|amoxicillin|ديلبيدوكس|p
deltaclav|amoxicillin+clavulanic acid|amoxicillin|دلتاكلاف|p
delzosin|azithromycin|azithromycin|دلزوسين|p
depacofung|fluconazole|fluconazole|ديباكوفونج|p
depapalin|pregabalin|pregabalin|ديبابالين|p
deprezopent|escitalopram|escitalopram|ديبريزوبنت|p
depzabid|moxifloxacin|moxifloxacin|ديبزابيد|p
desantte oral drops adults|cholecalciferol|cholecalciferol|ديسانت نقط فم للكبار|p
desantte oral drops|cholecalciferol|cholecalciferol|ديسانت نقط فم للكبار|f
desantte oral|cholecalciferol|cholecalciferol|ديسانت نقط فم للكبار|f
desantte|cholecalciferol|cholecalciferol|ديسانت نقط فم للكبار|f
desa|desloratadine|desloratadine|ديسا|p
deslargyl|desloratadine|desloratadine|ديسلارجيل|p
deslorastamine|desloratadine|desloratadine|ديسلوراستامين|p
deslorat|desloratadine|desloratadine|ديسلورات|p
deslorex|desloratadine|desloratadine|ديسلوريكس|p
devarol s|cholecalciferol|cholecalciferol|ديفارول-س|p
devarol|cholecalciferol|cholecalciferol|ديفارول-س|f
dexatobrin eye oint|dexamethasone+tobramycin|dexamethasone|ديكساتوبرين مرهم عين|p
dexatobrin eye susp drops|dexamethasone+tobramycin|dexamethasone|ديكساتوبرين قطرة للعين|p
dexatobrin eye susp|dexamethasone+tobramycin|dexamethasone|ديكساتوبرين قطرة للعين|f
dexatobrin eye|dexamethasone+tobramycin|dexamethasone|ديكساتوبرين مرهم عين|f
dexatobrin|dexamethasone+tobramycin|dexamethasone|ديكساتوبرين مرهم عين|f
dexiclave|amoxicillin+clavulanic acid|amoxicillin|ديكسيكلافي|p
dextrose|glucose|glucose|دكستروز|p
diabenor|glimepiride|glimepiride|ديابينور|p
diabetless|glimepiride|glimepiride|ديابتلس|p
diabeto|glimepiride|glimepiride|ديابيتو|p
diabride|glimepiride|glimepiride|ديابريدي|p
diacalderm topical oint|betamethasone+calcipotriol|betamethasone|دياكالديرم مرهم|p
diacalderm topical|betamethasone+calcipotriol|betamethasone|دياكالديرم مرهم|f
diacalderm|betamethasone+calcipotriol|betamethasone|دياكالديرم مرهم|f
diamonrecta|tadalafil|tadalafil|ديامونريكتا|p
diaphage|metformin|metformin|دايافاج|p
diaquit|metformin|metformin|دياكويت|p
diclac n|diclofenac|diclofenac|ديكلاك-ن|p
diclac|diclofenac|diclofenac|ديكلاك|p
diclasium|diclofenac|diclofenac|دكلاسيوم|p
dicloferaz|diclofenac|diclofenac|ديكلوفيراز|p
dicloflam|diclofenac|diclofenac|ديكلوفلام|p
diclonatrium sr|diclofenac|diclofenac|ديكلونتريوم اس ار|p
diclonatrium|diclofenac|diclofenac|ديكلونتريوم اس ار|f
diclorapid|diclofenac|diclofenac|ديكلورابيد|p
diclotazen|diclofenac|diclofenac|ديكلوتازين|p
diclowad|diclofenac|diclofenac|ديكلواد|p
diflucan|fluconazole|fluconazole|ديفلوكان|p
diflunazole|fluconazole|fluconazole|ديفلونازول|p
dincedatric|povidone iodine|povidone iodine|دينسي داتريك  محلول معقم|p
dispatigra|vardenafil|vardenafil|ديسباتيجرا|p
disprelone d|prednisolone|prednisolone|ديسبريلون-د|p
disprelone od|prednisolone|prednisolone|ديسبريلوني-أود|p
disprelone|prednisolone|prednisolone|ديسبريلون-د|f
distabcin|azithromycin|azithromycin|ديستاباسين|p
divido|diclofenac|diclofenac|ديفيدو|p
diviton d forte|cholecalciferol|cholecalciferol|ديفيتون دي فورت|p
diviton d|cholecalciferol|cholecalciferol|ديفيتون د|p
dixvit|cholecalciferol|cholecalciferol|ديكسفيت|p
dolabactin|moxifloxacin|moxifloxacin|دولاباكتين|p
dolcyl|glimepiride|glimepiride|دولسيل|p
doliprane|acetaminophen|acetaminophen|دوليبران|p
doloket|ketoprofen|ketoprofen|دولوكيت|p
dolphin k|diclofenac|diclofenac|دولفن كيه|p
dolphin|diclofenac|diclofenac|دولفين|p
dom vit|cod liver oil|cod liver oil|دوم فيت|p
dorectafil|sildenafil|sildenafil|دوريكتافيل|p
dorzolamol eye drops|dorzolamide+timolol|dorzolamide|دورزولامول قطرة|p
dorzolamol eye|dorzolamide+timolol|dorzolamide|دورزولامول قطرة|f
dorzolamol|dorzolamide+timolol|dorzolamide|دورزولامول قطرة|f
dorzolatimo eye drops|dorzolamide+timolol|dorzolamide|دورزولاتيمو قطرة عين|p
dorzolatimo eye|dorzolamide+timolol|dorzolamide|دورزولاتيمو قطرة عين|f
dorzolatimo|dorzolamide+timolol|dorzolamide|دورزولاتيمو قطرة عين|f
dovoborg b top oint|betamethasone+calcipotriol|betamethasone|دوفوبورج-بي مرهم|p
dovoborg b top|betamethasone+calcipotriol|betamethasone|دوفوبورج-بي مرهم|f
dovoborg b|betamethasone+calcipotriol|betamethasone|دوفوبورج-بي مرهم|f
dovoborg|betamethasone+calcipotriol|betamethasone|دوفوبورج-بي مرهم|f
downsterolin|ezetimibe+simvastatin|ezetimibe|داونستيرولين|p
dragonor|pregabalin|pregabalin|دراجونور|p
drevaxim|ceftriaxone|ceftriaxone|دريفاكسيم|p
dumbodal|cholecalciferol|cholecalciferol|دامبودال نقط فم|p
dumozol|metronidazole|metronidazole|دوموزول|p
e moxclav|amoxicillin+clavulanic acid|amoxicillin|ايموكسكلاف|p
e mox|amoxicillin|amoxicillin|ايموكس|p
eaformeat|metformin|metformin|اي فورميت|p
ecaciproflox|ciprofloxacin|ciprofloxacin|ايكاسيبروفلوكس|p
ecanopram|escitalopram|escitalopram|ايكانوبرام|p
eccotriol topical oint|betamethasone+calcipotriol|betamethasone|ايكوتريول مرهم|p
eccotriol topical|betamethasone+calcipotriol|betamethasone|ايكوتريول مرهم|f
eccotriol|betamethasone+calcipotriol|betamethasone|ايكوتريول مرهم|f
econopred plus|prednisolone|prednisolone|ايكونوبريد بلس|p
econopred|prednisolone|prednisolone|ايكونوبريد بلس|f
ectagor|sildenafil|sildenafil|إكتاجور|p
egy totavit syrup|multivitamins+minerals|multivitamins|ايجي توتافيت شراب|p
egy totavit|multivitamins+minerals|multivitamins|ايجي توتافيت شراب|f
ekiroz|pantoprazole|pantoprazole|اكيروز|p
elarpic|escitalopram|escitalopram|ايلاربيك|p
elballerge|fexofenadine|fexofenadine|الباليرج|p
elevit breastfeeding|multivitamins+minerals|multivitamins|اليفيت بريستفييدنج|p
elevit pronatal|multivitamins+minerals|multivitamins|ايليفيت اقراص|p
eliazithrox|azithromycin|azithromycin|اليازيثروكس|p
eliocuban|moxifloxacin|moxifloxacin|اليوكوبان|p
eliproxaban|rivaroxaban|rivaroxaban|اليبروكسابان|p
elmodoxacin|ciprofloxacin|ciprofloxacin|المودوكساسين|p
embanodex|desloratadine|desloratadine|ايمبانوديكس|p
emerest|ondansetron|ondansetron|ايميرست|p
emiferron s|iron|iron|ايمي فيرون اس|p
emiferron|iron|iron|ايمي فيرون اس|f
emiprofen|ketoprofen|ketoprofen|ايميبروفين|p
endstamine|desloratadine|desloratadine|اندستامين|p
enhantin|gabapentin|gabapentin|انهانتين|p
enoxirt|ceftriaxone|ceftriaxone|إنوكسيرت|p
entophar|metronidazole|metronidazole|انتوفار|p
epcimox|amoxicillin|amoxicillin|إبسيموكس|p
epicephin|ceftriaxone|ceftriaxone|ابيسيفين|p
epicocillin|ampicillin|ampicillin|ابيكوسيللين|p
epicomb topical cream|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|ابيكومب كريم|p
epicomb topical oint|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|ابيكومب مرهم|p
epicomb topical|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|ابيكومب مرهم|f
epicomb|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|ابيكومب مرهم|f
epicopentin|gabapentin|gabapentin|ابيكوبنتين|p
epicopred|prednisolone|prednisolone|ابيكوبريد|p
epifenac|diclofenac|diclofenac|ابيفيناك|p
epigent|gentamicin|gentamicin|ابيجينت|p
epirazole|omeprazole|omeprazole|ابيرازول|p
epirovastin|rosuvastatin|rosuvastatin|ابيروفاستين|p
episopt eye drops|dorzolamide+timolol|dorzolamide|ابيسوبت قطرة عين|p
episopt eye|dorzolamide+timolol|dorzolamide|ابيسوبت قطرة عين|f
episopt|dorzolamide+timolol|dorzolamide|ابيسوبت قطرة عين|f
epitimozal eye drops|dorzolamide+timolol|dorzolamide|ابيتيموزال قطرة عين|p
epitimozal eye|dorzolamide+timolol|dorzolamide|ابيتيموزال قطرة عين|f
epitimozal|dorzolamide+timolol|dorzolamide|ابيتيموزال قطرة عين|f
epizithro|azithromycin|azithromycin|ابيزيثرو|p
erecanova|vardenafil|vardenafil|اريكانوفا|p
erectalis|tadalafil|tadalafil|اريكتاليس|p
erectamax|tadalafil|tadalafil|إريكتاماكس|p
erectoback|tadalafil|tadalafil|اريكتوباك|p
erecton|sildenafil|sildenafil|اريكتون|p
erec|sildenafil|sildenafil|اريك|p
escitaloborg|escitalopram|escitalopram|اسيتالوبورج|p
escitapram|escitalopram|escitalopram|اسيتابرام|p
escita|escitalopram|escitalopram|اسيتا|p
esctikana|escitalopram|escitalopram|استيكانا|p
esmatac|esomeprazole|esomeprazole|ازماتاك|p
esmoproton|esomeprazole|esomeprazole|ايزموبروتون|p
esmopump|esomeprazole|esomeprazole|إسموبومب|p
esmorap|esomeprazole|esomeprazole|ازموراب|p
eso protocol|esomeprazole|esomeprazole|ايزو-بروتوكول|p
esogerdazole|esomeprazole|esomeprazole|ايزوجيردازول|p
esomelodan|esomeprazole|esomeprazole|ايزوميلودان|p
esomepex|esomeprazole|esomeprazole|إسوميبيكس|p
esomesalix|esomeprazole|esomeprazole|ايزوميساليكس|p
esopiroxan|esomeprazole|esomeprazole|إسوبيروكسان|p
esovaxole|esomeprazole|esomeprazole|ايزوفاكسول|p
estero map|rosuvastatin|rosuvastatin|إستيرو-ماب|p
estero|rosuvastatin|rosuvastatin|إستيرو-ماب|f
estikan|escitalopram|escitalopram|استيكان|p
estohalt|omeprazole|omeprazole|استوهالت|p
eupifalgan|acetaminophen|acetaminophen|ايوبيفالجان|p
euronemia|iron|iron|يورونيميا|p
exacinop|levofloxacin|levofloxacin|اكساسينوب|p
excelsa|escitalopram|escitalopram|اكسيلسا|p
exeedogast|esomeprazole|esomeprazole|اكسيدوجاست|p
extra vitol plus syrup|multivitamins+minerals|multivitamins|اكسترا فيتول بلس|p
extra vitol plus|multivitamins+minerals|multivitamins|اكسترا فيتول بلس|f
extra vitol|multivitamins+minerals|multivitamins|اكسترا فيتول بلس|f
ezapentin|gabapentin|gabapentin|ايزابنتين|p
ezequel|sildenafil|sildenafil|ازيكويل|p
ezogast|esomeprazole|esomeprazole|ايزوجاست|p
fabuglycina oral drops|iron|iron|فابوجليسينا نقط فم|p
fabuglycina oral|iron|iron|فابوجليسينا نقط فم|f
fabuglycina syrup|iron|iron|فابوجليسينا شراب|p
fabuglycina|iron|iron|فابوجلايسينا|p
farcobrasone eye susp drops|dexamethasone+tobramycin|dexamethasone|فاركوبرازون قطرة عين|p
farcobrasone eye susp|dexamethasone+tobramycin|dexamethasone|فاركوبرازون قطرة عين|f
farcobrasone eye|dexamethasone+tobramycin|dexamethasone|فاركوبرازون قطرة عين|f
farcobrasone|dexamethasone+tobramycin|dexamethasone|فاركوبرازون قطرة عين|f
farcocin|gentamicin|gentamicin|فاركوسين|p
farcolin respirator|albuterol|albuterol|فاركولين محلول تنفسي نقط استنشاق|p
farcolin|albuterol|albuterol|فاركولين|p
farconcil|amoxicillin|amoxicillin|فاركونسيل|p
farorecta|vardenafil|vardenafil|فاروريكتا|p
faroviga|sildenafil|sildenafil|فاروفيجا|p
fastcure|omeprazole|omeprazole|فاست كيور|p
fastel|fexofenadine|fexofenadine|فاستل|p
fastofen|fexofenadine|fexofenadine|فاستوفين|p
fastum|ketoprofen|ketoprofen|فاستم|p
fatestatin|atorvastatin|atorvastatin|فاتستاتين|p
fawar c|vitamin c|vitamin c|فوار سي|p
febrimol oral drops|acetaminophen|acetaminophen|فيبريمول نقط|p
febrimol oral|acetaminophen|acetaminophen|فيبريمول نقط|f
febrimol|acetaminophen|acetaminophen|فيبريمول|p
fenaclomex|diclofenac|diclofenac|فيناكلومكس|p
fercayl|iron|iron|فيركايل|p
fernilar|desloratadine|desloratadine|فيرنيلار|p
ferose|iron|iron|فيروز|p
ferotex|multivitamins+minerals|multivitamins|فيروتكس|p
ferritop|iron|iron|فيري توب|p
ferrmarron syrup|iron|iron|فيرمارون شراب|p
ferrmarron|iron|iron|فيرمارون شراب|f
ferro max syrup|multivitamins+minerals|multivitamins|فيرو-ماكس شراب|p
ferro max|multivitamins+minerals|multivitamins|فيرو-ماكس شراب|f
ferroject|iron|iron|فيروجيكت|p
fevano|acetaminophen|acetaminophen|فيفانو|p
fevonoxol|acetaminophen|acetaminophen|فيفونوكسول|p
fexodine|fexofenadine|fexofenadine|فيكسودين|p
fexolerg|fexofenadine|fexofenadine|فيكسوليرج|p
fexon|fexofenadine|fexofenadine|فيكسون|p
fexostadine|fexofenadine|fexofenadine|فيكسوستادين|p
fipcodazole|metronidazole|metronidazole|فيبكودازول جل|p
flabu|ibuprofen|ibuprofen|فلابو|p
flagellat forte|metronidazole|metronidazole|فلاجيلات فورت|p
flagellat|metronidazole|metronidazole|فلاجيلات فورت|f
flagicure forte|metronidazole|metronidazole|فلاجيكيور فورت|p
flagicure|metronidazole|metronidazole|فلاجيكيور|p
flagoshown|tadalafil|tadalafil|فلاجوشون|p
flagyl|metronidazole|metronidazole|فلاجيل|p
flamibru|ketoprofen|ketoprofen|فلاميبرو|p
flamidose|ketoprofen|ketoprofen|فلاميدوز|p
flamifast|diclofenac|diclofenac|فلاميفاست|p
flamoguard xr|ketoprofen|ketoprofen|فلاموجارد اكس ار|p
flamoguard|ketoprofen|ketoprofen|فلاموجارد اكس ار|f
flamotal|ibuprofen|ibuprofen|فلاموتال|p
flash act|diclofenac|diclofenac|فلاش اكت|p
flash|diclofenac|diclofenac|فلاش اكت|f
flazol|metronidazole|metronidazole|فلازول|p
flocazole|fluconazole|fluconazole|فلوكازول|p
flotac|diclofenac|diclofenac|فلوتاك|p
floxabact|levofloxacin|levofloxacin|فلوكسابكت|p
floxatav|levofloxacin|levofloxacin|فلوكساتاف|p
floxepci|moxifloxacin|moxifloxacin|فلوكسيبسي|p
flucand|fluconazole|fluconazole|فلوكاند|p
flucazonil|fluconazole|fluconazole|فلوكازونيل|p
flucoral|fluconazole|fluconazole|فلوكورال|p
fluctobar|fluconazole|fluconazole|فلوكتوبار|p
fludconrizole|fluconazole|fluconazole|فلودكونريزول|p
fluroflox|moxifloxacin|moxifloxacin|فلوروفلوكس|p
fluroquinomox|moxifloxacin|moxifloxacin|فلوروكينوموكس|p
fondaclav|amoxicillin+clavulanic acid|amoxicillin|فونداكلاف|p
forpregab|pregabalin|pregabalin|فوربيجاب|p
fortada|tadalafil|tadalafil|فورتادا|p
forte seas|cod liver oil|cod liver oil|فورتي سيز|p
forte|cod liver oil|cod liver oil|فورتي سيز|f
fortibiotic|ampicillin+sulbactam|ampicillin|فورتبيوتك|p
fortymox|moxifloxacin|moxifloxacin|فورتيموكس|p
foxime|cefotaxime|cefotaxime|فوكسيم|p
frositor|rosuvastatin|rosuvastatin|فروسيتور|p
fruital syrup|vitamins|vitamins|فروتال شراب|p
fruital|vitamins|vitamins|فروتال شراب|f
fulprazal|esomeprazole|esomeprazole|فولبرازال|p
fungican|fluconazole|fluconazole|فنجيكان|p
fungiclear|fluconazole|fluconazole|فونجيكليار|p
futapan|pantoprazole|pantoprazole|فيوتابان|p
futapramin|escitalopram|escitalopram|فوتابرامين|p
futatreat|levetiracetam|levetiracetam|فيوتاتريت|p
futi d|cholecalciferol|cholecalciferol|فيوتي -د|p
futi|cholecalciferol|cholecalciferol|فيوتي -د|f
g xir|cholecalciferol|cholecalciferol|جي.اكسير (د|p
gabalepsy|gabapentin|gabapentin|جاباليبسي|p
gabaneu|gabapentin|gabapentin|جابانيو|p
gabaverona|gabapentin|gabapentin|جابافيرونا|p
gaba|gabapentin|gabapentin|جابا|p
gabimash|gabapentin|gabapentin|جابيماش|p
gablovac|pregabalin|pregabalin|جابلوفاك|p
gampyrcetal|acetaminophen|acetaminophen|جامبيرسيتال|p
gapsolox|pregabalin|pregabalin|جابسولوكس|p
gaptin|gabapentin|gabapentin|جابتين|p
garamycin|gentamicin|gentamicin|جاراميسين|p
gardinova|amoxicillin+clavulanic acid|amoxicillin|جاردينوفا|p
gasec|omeprazole|omeprazole|جازيك|p
gastamoxacine|moxifloxacin|moxifloxacin|جاستاموكساسين|p
gastrazole|omeprazole|omeprazole|جاسترازول|p
gastroloc|omeprazole|omeprazole|جاسترولوك|p
gastropexy|vonoprazan|vonoprazan|جاستروبيكسي|p
gedazole|metronidazole|metronidazole|جيدازول|p
gedimadel|glimepiride|glimepiride|جيديماديل|p
genebaby d|cholecalciferol|cholecalciferol|جينبيبي فيتامين دال|p
genexol|paclitaxel|paclitaxel|جينيكسول|p
genmycin|gentamicin|gentamicin|جينمايسين|p
gental|gentamicin|gentamicin|جينتال|p
gentamytrex ophthiole|gentamicin|gentamicin|جنتاميتركس|p
gentamytrex|gentamicin|gentamicin|جنتاميتركس|p
geriatric pharmaton|vitamins|vitamins|جيرياتريك فارماتون|p
geriatric|vitamins|vitamins|جيرياتريك فارماتون|f
gertadino|desloratadine|desloratadine|جيرتادينو|p
gesicrest|acetaminophen|acetaminophen|جيسكريست|p
gesiket|ketoprofen|ketoprofen|جيسيكيت|p
gesomezol|esomeprazole|esomeprazole|جيزوميزول|p
gigazocin|azithromycin|azithromycin|جيجازوسين|p
givarorock|ezetimibe+simvastatin|ezetimibe|جيفاروروك|p
glaryl|glimepiride|glimepiride|جلاريل|p
glasbomol|acetaminophen|acetaminophen|جلاسبومول|p
glaucosopt eye drops|dorzolamide+timolol|dorzolamide|جلوكوسوبت قطرة|p
glaucosopt eye|dorzolamide+timolol|dorzolamide|جلوكوسوبت قطرة|f
glaucosopt|dorzolamide+timolol|dorzolamide|جلوكوسوبت قطرة|f
glemax|glimepiride|glimepiride|جليماكس|p
glimadel|glimepiride|glimepiride|جليماديل|p
glimaryl|glimepiride|glimepiride|جليماريل|p
glimepir|glimepiride|glimepiride|جليميبر|p
glimitoid|glimepiride|glimepiride|جليميتويد|p
globazure|pregabalin|pregabalin|جلوبازور|p
glonervya|pregabalin|pregabalin|جلونيرفيا|p
gloriagent|gentamicin|gentamicin|جلورياجنت|p
glucoless|glimepiride|glimepiride|جلوكوليس|p
glucolight xr|metformin|metformin|جلوكولايت اكس ار|p
glucolight|metformin|metformin|جلوكولايت اكس ار|f
glucophage xr|metformin|metformin|جلوكوفاج اكس ار|p
glucophage|metformin|metformin|جلوكوفاج|p
glucoryl|glimepiride|glimepiride|جلوكوريل|p
golden fer|iron|iron|جولدن فير|p
goldfenac mr|diclofenac|diclofenac|جولدفيناك ام ار|p
goldfenac|diclofenac|diclofenac|جولدفيناك ام ار|f
gralipentin xr|gabapentin|gabapentin|جراليبنتين|p
gralipentin|gabapentin|gabapentin|جراليبنتين|f
gramidin|gentamicin|gentamicin|جراميدين|p
grand vit with honey syrup|vitamins|vitamins|جراند فيت بالعسل شراب|p
grand vit with honey|vitamins|vitamins|جراند فيت بالعسل شراب|f
grandcemol|acetaminophen|acetaminophen|جراندسيمول|p
granibiotic cream|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|جرانيبيوتيك كريم|p
granibiotic|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|جرانيبيوتيك كريم|f
green lean vitamin|vitamin c|vitamin c|جرين اند لين فيتامين سي|f
grippo|acetaminophen|acetaminophen|جريبو|p
gypravastin|rosuvastatin|rosuvastatin|جيبرافاستين|p
haemojet|iron|iron|هيموجيت|p
haemopower|iron|iron|هيموباور|p
healsec|omeprazole|omeprazole|هيلسك|p
hebitaxime|cefotaxime|cefotaxime|هيبيتاكسيم|p
hectronin|ciprofloxacin|ciprofloxacin|هيكترونين|p
hepasis syrup|cod liver oil|cod liver oil|هيباسيس شراب|p
hepasis|cod liver oil|cod liver oil|هيباسيس شراب|f
hermpro|escitalopram|escitalopram|هيرمبرو|p
heroxacin|ciprofloxacin|ciprofloxacin|هيروكساسين|p
hexgabalin|pregabalin|pregabalin|هيكسجابالين|p
hi potency formula|multivitamins+minerals|multivitamins|هاي بوتنسي فورميولا|p
hi potency|multivitamins+minerals|multivitamins|هاي بوتنسي فورميولا|f
hibiotic n|amoxicillin+clavulanic acid|amoxicillin|هاي بيوتك ان|p
hibiotic|amoxicillin+clavulanic acid|amoxicillin|هاي بيوتك|p
hicillin|amoxicillin|amoxicillin|هيسيلين|p
hiconcil|amoxicillin|amoxicillin|هايكونسيل|p
high seas cod liver|cod liver oil|cod liver oil|هاي سيز كود ليفر اويل زيت كبد الحوت شراب|f
high seas cod|cod liver oil|cod liver oil|هاي سيز كود ليفر اويل زيت كبد الحوت شراب|f
high seas|cod liver oil|cod liver oil|هاي سيز كود ليفر اويل زيت كبد الحوت شراب|f
hipolixavast|atorvastatin|atorvastatin|هيبوليكسافاست|p
histafree|fexofenadine|fexofenadine|هيستافري|p
histamedizen|fexofenadine|fexofenadine|هيستاميديزين|p
hoffidal|cholecalciferol|cholecalciferol|هوفيدال|p
honimag|multivitamins+minerals|multivitamins|هونيماج|p
hostacortin h|prednisolone|prednisolone|هوستاكورتين اتش|p
hursen dispo|hyaluronate|hyaluronate|هورسين ديسبو|p
hursen|hyaluronate|hyaluronate|هورسين ديسبو|f
hyabak|hyaluronate|hyaluronate|هاياباك|p
hyaloptic|hyaluronate|hyaluronate|هيالوبتيك قطرة عين|p
hyalugrand|hyaluronate|hyaluronate|هيالوجراند|p
hycyanaro|azithromycin|azithromycin|هايسيانارو|p
hydratears eye drops|hyaluronate|hyaluronate|هيدراتيرز قطرة عين|p
hydratears eye|hyaluronate|hyaluronate|هيدراتيرز قطرة عين|f
hydratears|hyaluronate|hyaluronate|هيدراتيرز قطرة عين|f
hydroferrin|iron|iron|هيدروفيرين|p
hyfresh|hyaluronate|hyaluronate|هاي فريش قطرة عين|p
hygi tadine|desloratadine|desloratadine|هايجى تادين|p
hygi|desloratadine|desloratadine|هايجى تادين|f
hypol syrup|cod liver oil|cod liver oil|هايبول شراب|p
hypol|cod liver oil|cod liver oil|هايبول|p
hyposec|omeprazole|omeprazole|هيبوسيك|p
ibiamox|amoxicillin|amoxicillin|ابياموكس|p
ibucalmin|ibuprofen|ibuprofen|ايبوكالمين|p
ibufen|ibuprofen|ibuprofen|ايبوفين|p
ibuflam n|ibuprofen|ibuprofen|ايبوفلام ان معلق|p
ibuflam|ibuprofen|ibuprofen|ايبوفلام ان معلق|f
ibuhexal|ibuprofen|ibuprofen|ابيوهيكسال|p
ibutop|ibuprofen|ibuprofen|ايبوتوب|p
idelox|moxifloxacin|moxifloxacin|ايدلوكس|p
idivomtron|ondansetron|ondansetron|ايديفومترون|p
idomaltol|iron|iron|ايدو مالتول|p
idulair|montelukast|montelukast|اديولير|p
immucyrl c|vitamin c|vitamin c|ايمي كريل سي|p
immuno mash d|cholecalciferol|cholecalciferol|إممونو-ماش د|p
inadilvox|levetiracetam|levetiracetam|ايناديلفوكس|p
incan d|cholecalciferol|cholecalciferol|انكان د|p
inegy|ezetimibe+simvastatin|ezetimibe|انيجي|p
inestafenac|diclofenac|diclofenac|انستافيناك|p
infectomycin|azithromycin|azithromycin|انفكتوميسين|p
inflagesic|diclofenac|diclofenac|انفلاجيسيك|p
inflamofen|diclofenac|diclofenac|انفلاموفين|p
injectafer|iron|iron|انجكتافير|p
injectmol|acetaminophen|acetaminophen|انجكتمول|p
inletair|montelukast|montelukast|انليتير|p
intaxel|paclitaxel|paclitaxel|انتاكسيل|p
interofer|iron|iron|انتيروفير|p
intragel one|hyaluronate|hyaluronate|انتراجل ون|p
intragel|hyaluronate|hyaluronate|انتراجيل|p
iodosept|povidone iodine|povidone iodine|إودوسيبت|p
irenypathic|pregabalin|pregabalin|ارينيباثيك|p
itorisperidone|risperidone|risperidone|ايتوريسبيريدون|p
itotaxime|cefotaxime|cefotaxime|ايتوتاكسيم|p
jaspromin|metformin|metformin|جاسبرومين|p
jenfunga|fluconazole|fluconazole|جينفانجا|p
jerdazolin|pantoprazole|pantoprazole|جيردازولين|p
jestamivam|ezetimibe+simvastatin|ezetimibe|جيستاميفام|p
joviapram|escitalopram|escitalopram|جوفيا برام|p
julmentin|amoxicillin+clavulanic acid|amoxicillin|جلمنتين|p
juspoled|ibuprofen|ibuprofen|جسبوليد|p
justechol|rosuvastatin|rosuvastatin|جستيكول|p
kansotaxil|paclitaxel|paclitaxel|كانسوتاكسيل|p
karmaflox|ciprofloxacin|ciprofloxacin|كارمافلوكس|p
kast|montelukast|montelukast|كاست|p
kd intra articular gel|hyaluronate|hyaluronate|كد إنترا-أرتيكولار|p
kd intra articular|hyaluronate|hyaluronate|كد إنترا-أرتيكولار|f
kd intra|hyaluronate|hyaluronate|كد إنترا-أرتيكولار|f
keepquet|quetiapine|quetiapine|كيبكيوت|p
kefentech|ketoprofen|ketoprofen|كيفنتيك|p
kelvamet mr|metformin|metformin|كيلفامت ام ار|p
kelvamet|metformin|metformin|كيلفامت ام ار|f
kemagra|sildenafil|sildenafil|كيماجرا|p
kemirica|pregabalin|pregabalin|كيميريكا|p
kemporic|tadalafil|tadalafil|كيمبوريك|p
kempoxone|ceftriaxone|ceftriaxone|كيمبوكسون|p
kenacomb topical cream|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|كيناكومب كريم|p
kenacomb topical ointment|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|كيناكومب مرهم موضعي|p
kenacomb topical oint|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|كيناكومب مرهم|p
kenacomb topical|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|كيناكومب مرهم موضعي|f
kenacomb|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|كيناكومب مرهم موضعي|f
kepilepsy|levetiracetam|levetiracetam|كيبيلبسي|p
keppra|levetiracetam|levetiracetam|كيبرا|p
kepradil xr|levetiracetam|levetiracetam|كبراديل اكس ار|p
kepradil|levetiracetam|levetiracetam|كبراديل|p
kerovit|vitamins|vitamins|كيروفيت|p
ketalgipan|ketoprofen|ketoprofen|كيتالجيبان|p
ketofan|ketoprofen|ketoprofen|كيتوفان|p
ketogesic sr|ketoprofen|ketoprofen|كيتوجيسيك اس ار|p
ketogesic|ketoprofen|ketoprofen|كيتوجيسيك|p
ketolgin sr|ketoprofen|ketoprofen|كيتولجين|p
ketolgin|ketoprofen|ketoprofen|كيتولجين|p
ketoprek|ketoprofen|ketoprofen|كيتوبريك|p
ketoprof|ketoprofen|ketoprofen|كيتوبروف|p
ketorest|ketoprofen|ketoprofen|كيتوريست|p
kevice|ketoprofen|ketoprofen|كيفايس|p
kevork|levofloxacin|levofloxacin|كيفورك|p
kiddo|cholecalciferol|cholecalciferol|كيدو|p
kinomoxi|moxifloxacin|moxifloxacin|كينوموكسي|p
kiprokinza|ciprofloxacin|ciprofloxacin|كيبروكينزا|p
kiti s r|ketoprofen|ketoprofen|كيتي اس ار|p
kiti s|ketoprofen|ketoprofen|كيتي اس ار|f
kiti|ketoprofen|ketoprofen|كيتي|p
klavox|amoxicillin+clavulanic acid|amoxicillin|كلافوكس|p
klemazice|esomeprazole|esomeprazole|كليمازيس|p
klendabioticam|clindamycin|clindamycin|كليندابيوتيكام|p
kokast|montelukast|montelukast|كوكاست|p
kupan|ketoprofen|ketoprofen|كيوبان|p
larivex|levofloxacin|levofloxacin|لاريفكس|p
larynclave|amoxicillin+clavulanic acid|amoxicillin|لارينكلاف|p
lebactovo|levofloxacin|levofloxacin|ليباكتوفو|p
lee flox|levofloxacin|levofloxacin|لي-فلوكس|p
lelipel|montelukast|montelukast|ليليبل|p
lepticure|gabapentin|gabapentin|ليبتيكيور|p
levanic|levofloxacin|levofloxacin|ليفانيك|p
levectam|levetiracetam|levetiracetam|ليفيكتام|p
levepex|levetiracetam|levetiracetam|ليفيبكس|p
levepsy|levetiracetam|levetiracetam|ليفيبسي|p
levitra|vardenafil|vardenafil|ليفيترا|p
levnoseiz|levetiracetam|levetiracetam|ليفنوسيز|p
levodel|levofloxacin|levofloxacin|ليفوديل|p
levoflotanet|levofloxacin|levofloxacin|ليفوفلوتانيت|p
levoflox|levofloxacin|levofloxacin|ليفوفلوكس|p
levofoxat|levofloxacin|levofloxacin|ليفوفوكسات|p
levomagictam|levofloxacin|levofloxacin|ليفوماجيكتام|p
levotavin|levofloxacin|levofloxacin|ليفوتافين|p
levoxin|levofloxacin|levofloxacin|ليفوكسين|p
libradiclan|diclofenac|diclofenac|ليبراديكلان|p
life d|cholecalciferol|cholecalciferol|لايف دي|p
limitless baby d drops|cholecalciferol|cholecalciferol|ليميتلس بيبي دي دروبس|p
limitless baby d|cholecalciferol|cholecalciferol|ليميتلس بيبي دي دروبس|f
limitless baby|cholecalciferol|cholecalciferol|ليميتلس بيبي دي دروبس|f
limitless vitamin|vitamin c|vitamin c|ليميتلس فيتامين سي|f
linofenadine|fexofenadine|fexofenadine|لينوفينادين|p
lipicole|atorvastatin|atorvastatin|ليبيكول|p
lipidnorm co|ezetimibe+simvastatin|ezetimibe|ليبيدنورم كو|p
lipiless|atorvastatin|atorvastatin|ليبيلس|p
lipinorm|atorvastatin|atorvastatin|ليبينورم|p
lipitor|atorvastatin|atorvastatin|ليبيتور|p
lipitrin|ezetimibe+simvastatin|ezetimibe|ليبترين|p
lipomax|atorvastatin|atorvastatin|ليبوماكس|p
lipona|atorvastatin|atorvastatin|ليبونا|p
liporegistate|rosuvastatin|rosuvastatin|ليبوريجيستات|p
liposedra|atorvastatin|atorvastatin|ليبوسيدرا|p
liposom c|vitamin c|vitamin c|ليبوزوم سي|p
lipovast|atorvastatin|atorvastatin|ليبوفاست|p
liptitam xr|levetiracetam|levetiracetam|ليبتيتام اكس ار|p
liptitam|levetiracetam|levetiracetam|ليبتيتام اكس ار|f
lirimar|atorvastatin|atorvastatin|ليريمار|p
locikaswab|pregabalin|pregabalin|لوكيكاسواب|p
longacef|ceftriaxone|ceftriaxone|لونجاسيف|p
lora c|vitamin c|vitamin c|لورا سي|p
lorafast|desloratadine|desloratadine|لورافاست|p
losec mups|omeprazole|omeprazole|لوزيك المهن|p
losec|omeprazole|omeprazole|لوزيك|p
lowtimib comp|ezetimibe+simvastatin|ezetimibe|لوتيميب كومب|p
lubrivisc|hyaluronate|hyaluronate|لوبريفيسك|p
lycrobalin|pregabalin|pregabalin|ليكروبالين|p
lyribalin|pregabalin|pregabalin|ليريبالين|p
lyrica|pregabalin|pregabalin|ليريكا|p
lyrineur|pregabalin|pregabalin|ليرينيور|p
lyrolin|pregabalin|pregabalin|ليرولين|p
maalox control|pantoprazole|pantoprazole|مالوكس كنترول|p
maclavex|amoxicillin+clavulanic acid|amoxicillin|ماكلافيكس|p
maddovit complete a z|multivitamins+minerals|multivitamins|ماددوفيت كومبليتي أ-ز|p
maddovit complete a|multivitamins+minerals|multivitamins|ماددوفيت كومبليتي أ-ز|f
maddovit complete|multivitamins+minerals|multivitamins|ماددوفيت كومبليتي أ-ز|f
maddovit eve|multivitamins+minerals|multivitamins|مادوفيت ايف|p
maddovit junior liquid|multivitamins+minerals|multivitamins|مادوفيت جونيور ليكويد|p
maddovit junior|multivitamins+minerals|multivitamins|مادوفيت جونيور ليكويد|f
maddovit|multivitamins+minerals|multivitamins|مادوفيت|p
maddox multivitamin|multivitamins+minerals|multivitamins|مادوكس ملتي فيتامين|p
mafo|ibuprofen|ibuprofen|مافو|p
magic c|vitamin c|vitamin c|ماجيك سي|p
magicmycin|clindamycin|clindamycin|ماجيكمايسين|p
magnabiotic|amoxicillin+clavulanic acid|amoxicillin|ماجنابيوتيك|p
mamyvit|multivitamins+minerals|multivitamins|مامي فيت|p
manipulepsy|gabapentin|gabapentin|مانيبولبسي|p
mapodose|cholecalciferol|cholecalciferol|مابودوز|p
marcofen|ibuprofen|ibuprofen|ماركوفين|p
marvit syrup|vitamins|vitamins|مارفيت شراب|p
marvit|vitamins|vitamins|مارفيت شراب|f
marvy c oral drops|vitamin c|vitamin c|مارفي سي نقط فم|p
marvy c oral|vitamin c|vitamin c|مارفي سي نقط فم|f
marvy c|vitamin c|vitamin c|مارفي سي نقط فم|f
master cod liver|cod liver oil|cod liver oil|ماستير كود ليفر اويل|f
master cod|cod liver oil|cod liver oil|ماستير كود ليفر اويل|f
materna|vitamins|vitamins|ماتيرنا|p
max vit|vitamins|vitamins|ماكس فيت|p
maxiprofen retard|ibuprofen|ibuprofen|ماكسيبروفين ريتارد|p
maxiprofen|ibuprofen|ibuprofen|ماكسي بروفين|p
maxophage xr|metformin|metformin|ماكسوفاج اكس ار|p
maxophage|metformin|metformin|ماكسوفاج اكس ار|f
medalgesic|acetaminophen|acetaminophen|ميدالجيسك|p
megabio|levofloxacin|levofloxacin|ميجابيو|p
megaclavox|amoxicillin+clavulanic acid|amoxicillin|ميجاكلافوكس|p
megafen n|ibuprofen|ibuprofen|ميجافين-ان معلق|p
megamox es|amoxicillin+clavulanic acid|amoxicillin|ميجاموكس اي اس|p
megamox|amoxicillin+clavulanic acid|amoxicillin|ميجاموكس|p
megaprazole|esomeprazole|esomeprazole|ميجابرازول|p
megavit zinc|vitamins|vitamins|ميجافيت زنك|p
megavit|vitamins|vitamins|ميجافيت زنك|f
meglucon|metformin|metformin|ميجلوكون|p
melanodin|povidone iodine|povidone iodine|ميلانودين|p
mepabrufen|ibuprofen|ibuprofen|ميبابروفين|p
mepaclind|clindamycin|clindamycin|ميباكليند|p
mepacofen l a|ketoprofen|ketoprofen|ميباكوفين|p
mepacofen l|ketoprofen|ketoprofen|ميباكوفين|f
mepacofen|ketoprofen|ketoprofen|ميباكوفين|p
mepacovent|albuterol|albuterol|ميباكوفينت|p
mepafloxin|levofloxacin|levofloxacin|ميبافلوكسين|p
mepaphage xr|metformin|metformin|ميبافاج اكس ار|p
mepaphage|metformin|metformin|ميبافاج|p
mepradeb|esomeprazole|esomeprazole|ميبراديب|p
meraflevet sr|ciprofloxacin|ciprofloxacin|ميرافليفيت اس ار|p
meraflevet|ciprofloxacin|ciprofloxacin|ميرافليفيت اس ار|f
meramerix|moxifloxacin|moxifloxacin|ميراميركس|p
merazodel|esomeprazole|esomeprazole|ميرازوديل|p
merosatin|rosuvastatin|rosuvastatin|ميروساتين|p
mesporin|ceftriaxone|ceftriaxone|ميسبورين|p
metianormin|metformin|metformin|ميتيانورمين|p
metroflag|metronidazole|metronidazole|ميتروفلاج|p
metrogypton|metronidazole|metronidazole|ميتروجيبتون|p
metron|metronidazole|metronidazole|مترون|p
metrozole|metronidazole|metronidazole|ميتروزول|p
mifoxin|ciprofloxacin|ciprofloxacin|ميفوكسين|p
minalip plus|ezetimibe+simvastatin|ezetimibe|ميناليب بلس|p
mipaflam|diclofenac|diclofenac|ميبافلام|p
moflox|moxifloxacin|moxifloxacin|موفلوكس|p
mograflox|moxifloxacin|moxifloxacin|موجرافلوكس|p
monoshield|levofloxacin|levofloxacin|مونوشيلد|p
monosho|levofloxacin|levofloxacin|مونوشو|p
monovisc|hyaluronate|hyaluronate|مونوفيسك|p
montearab|montelukast|montelukast|مونتيراب|p
montekal|montelukast|montelukast|مونتكال|p
montelair|montelukast|montelukast|مونتيلاير|p
montelosab|montelukast|montelukast|مونتيلوساب|p
montelurama|montelukast|montelukast|مونتيلوراما|p
moodamash|escitalopram|escitalopram|مودماش|p
mortapp|moxifloxacin|moxifloxacin|مورتاب|p
moxacin|moxifloxacin|moxifloxacin|موكساسين|p
moxaqua|moxifloxacin|moxifloxacin|موكساكوا|p
moxave|moxifloxacin|moxifloxacin|موكسافي|p
moxavidex|moxifloxacin|moxifloxacin|موكسافيدكس|p
moxidegrin|moxifloxacin|moxifloxacin|موكسي ديجرين|p
moxiflox|moxifloxacin|moxifloxacin|موكسيفلوكس|p
moxifl|moxifloxacin|moxifloxacin|موكسيفل|p
moxilabact|moxifloxacin|moxifloxacin|موكسيلاباكت|p
moxipen|amoxicillin|amoxicillin|موكسيبن|p
moxitrix|moxifloxacin|moxifloxacin|موكسيتريكس|p
moxynil|amoxicillin|amoxicillin|موكسينيل|p
moxyseyaro|moxifloxacin|moxifloxacin|موكسيسيارو|p
multi cap|vitamins|vitamins|مالتي كاب|p
munito c|vitamin c|vitamin c|مونيتو سي|p
munito|vitamin c|vitamin c|مونيتو سي|f
myafibrol|pregabalin|pregabalin|ميافبرول|p
naglovic|levofloxacin|levofloxacin|ناجلوفيك|p
napifit|sildenafil|sildenafil|نابي فيت|p
napizole|omeprazole|omeprazole|نابيزول|p
naplema|rosuvastatin|rosuvastatin|نابليما|p
naviluca|fluconazole|fluconazole|نافيلوكا|p
nazowell|fluconazole|fluconazole|نازويل|p
neo graminyst topical cream|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|نيو جرامينست كريم|p
neo graminyst topical oint|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|نيو-جرامينيست|p
neo graminyst topical|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|نيو جرامينست كريم|f
neo graminyst|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|نيو جرامينست كريم|f
neodine|povidone iodine|povidone iodine|نيودين|p
neozolid|azithromycin|azithromycin|نيوزوليد|p
nercefaxon|ceftriaxone|ceftriaxone|نيرسيفاكسون|p
nerhamicin|gentamicin|gentamicin|نيرهامايسين|p
nerhasilda|sildenafil|sildenafil|نيرهاسيلدا|p
neroschiz|risperidone|risperidone|نيروشيز|p
nervagab|pregabalin|pregabalin|نيرفاجاب|p
nervatin|pregabalin|pregabalin|نيرفاتين|p
nervatyca|pregabalin|pregabalin|نيرفاتيكا|p
neuragabalin|pregabalin|pregabalin|نيوراجابالين|p
neuroglopentin|gabapentin|gabapentin|نيوروجلوبنتين|p
neurontin|gabapentin|gabapentin|نيورونتين|p
new clav|amoxicillin+clavulanic acid|amoxicillin|نيو-كلاف|p
nexicure|esomeprazole|esomeprazole|نيكسيكيور|p
neximash|esomeprazole|esomeprazole|نيكسيماش|p
neximerican|esomeprazole|esomeprazole|نيكسيميريكان|p
nexirozova|rosuvastatin|rosuvastatin|نيكسيروزوفا|p
nexium|esomeprazole|esomeprazole|نيكسيوم|p
nitrofectazole|metronidazole|metronidazole|نيتروفكتازول|p
nixprazole|esomeprazole|esomeprazole|نيكسبرازول|p
nodep|escitalopram|escitalopram|نوديب|p
nopyretron|acetaminophen|acetaminophen|نوبيريترون|p
normolepsy|pregabalin|pregabalin|نورموليبسي|p
nouvonase|desloratadine|desloratadine|نوفونيز|p
nova profen|ibuprofen|ibuprofen|نوفا-بروفين|p
novactam|ampicillin+sulbactam|ampicillin|نوفاكتام|p
novapantolix|pantoprazole|pantoprazole|نوفابانتوليكس|p
novecetamol|acetaminophen|acetaminophen|نوفي سيتاموب|p
novistoric|rosuvastatin|rosuvastatin|نوفيستوريك|p
nutritru d|cholecalciferol|cholecalciferol|نوتريترو-دي|p
octoconval|gabapentin|gabapentin|اوكتوكونفال|p
octovent|albuterol|albuterol|اوكتوفنت سي ار|p
ocugent|gentamicin|gentamicin|اوكيوجنت|p
oflam|diclofenac|diclofenac|اوفلام|p
oframax|ceftriaxone|ceftriaxone|اوفراماكس|p
olfen|diclofenac|diclofenac|اولفين|p
olykraz|pregabalin|pregabalin|اوليكراز|p
omega mount syrup|cod liver oil|cod liver oil|اوميجا ماونت شراب|p
omega mount|cod liver oil|cod liver oil|اوميجا ماونت شراب|f
omega on syrup|cod liver oil|cod liver oil|اوميجا اون شراب|p
omega on|cod liver oil|cod liver oil|اوميجا اون شراب|f
omega seas syrup|cod liver oil|cod liver oil|أوميجا سيز|p
omega seas|cod liver oil|cod liver oil|أوميجا سيز|f
omegamix syrup|cod liver oil|cod liver oil|اوميجاميكس شراب|p
omegamix|cod liver oil|cod liver oil|اوميجاميكس شراب|f
omegastazole|omeprazole|omeprazole|اوميجاستازول|p
omepak|omeprazole|omeprazole|اوميباك|p
omepral|omeprazole|omeprazole|اوميبرال|p
omez|omeprazole|omeprazole|اوميز|p
omisec|omeprazole|omeprazole|اوميسيك|p
omnitaxime|cefotaxime|cefotaxime|اومنيتاكسيم|p
ondalenz|ondansetron|ondansetron|اوندالينز|p
ondametic|ondansetron|ondansetron|اونداميتيك|p
ondamitaflex|ondansetron|ondansetron|اونداميتافلكس|p
ondeltatron|ondansetron|ondansetron|اوندلتاترون|p
ondogrand|ondansetron|ondansetron|اوندوجراند|p
oneferol bone|cholecalciferol|cholecalciferol|اوني فيرول بون|p
oneferol|cholecalciferol|cholecalciferol|اوني فيرول بون|f
opichestal syrup|albuterol|albuterol|اوبيشستال شراب|p
opichestal|albuterol|albuterol|اوبيشستال شراب|f
opikast|montelukast|montelukast|اوبيكاست|p
opti men multivitamin|multivitamins+minerals|multivitamins|اوبتي-من مالتي فيتامين|p
opti men|multivitamins+minerals|multivitamins|اوبتي-من مالتي فيتامين|f
opti women multivitamin|multivitamins+minerals|multivitamins|اوبتي وومن مالتي فيتامين|p
opti women|multivitamins+minerals|multivitamins|اوبتي وومن مالتي فيتامين|f
optidex t eye drops|dexamethasone+tobramycin|dexamethasone|اوبتيديكس -تي قطرة عين|p
optidex t eye|dexamethasone+tobramycin|dexamethasone|اوبتيديكس -تي قطرة عين|f
optidex t|dexamethasone+tobramycin|dexamethasone|اوبتيديكس -تي قطرة عين|f
optidex|dexamethasone+tobramycin|dexamethasone|اوبتيديكس -تي قطرة عين|f
optigent|gentamicin|gentamicin|اوبتيجينت|p
optipred|prednisolone|prednisolone|اوبتيبريد|p
optivisc|hyaluronate|hyaluronate|اوبتيفيسك|p
optoflame|diclofenac|diclofenac|اوبتوفلام|p
oragawell|sildenafil|sildenafil|اوراجاويل|p
orchapred|prednisolone|prednisolone|أورتشابريد|p
ordesca|desloratadine|desloratadine|اورديسكا|p
organomox|amoxicillin|amoxicillin|اورجانوموكس|p
orgixium|esomeprazole|esomeprazole|اورجيكسيوم|p
orgodenafil|sildenafil|sildenafil|اورجودينافل|p
orgofexadine|fexofenadine|fexofenadine|اورجوفيكسادين|p
orgoroxaban|rivaroxaban|rivaroxaban|أورجوروكسابان|p
orgovastin|atorvastatin|atorvastatin|اورجوفاستين|p
orthovisc|hyaluronate|hyaluronate|اورثوفيسك|p
osavidin|cholecalciferol|cholecalciferol|اوسافيدين|p
ospamox|amoxicillin|amoxicillin|اوسباموكس|p
ossilor d|cholecalciferol|cholecalciferol|اوسيلور-دي|p
ossilor|cholecalciferol|cholecalciferol|اوسيلور-دي|f
otaci care top cream|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|اوتاسي كير توب كريم|p
otaci care top|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|اوتاسي كير توب كريم|f
otaci care|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|اوتاسي كير توب كريم|f
otaci|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|اوتاسي كير توب كريم|f
pacifial|esomeprazole|esomeprazole|باسيفيال|p
paclitax|paclitaxel|paclitaxel|باكليتاكس|p
painica|pregabalin|pregabalin|بانيكا|p
paklitaxfil|paclitaxel|paclitaxel|باكليتاكسفيل|p
panadol advance|acetaminophen|acetaminophen|بانادول ادفانس|p
panadol joint|acetaminophen|acetaminophen|بانادول جوينت|p
panavidone|povidone iodine|povidone iodine|بانافيدون|p
pandermal oint|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|بانديرمال مرهم|p
pandermal topical cream|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|بانديرمال كريم|p
pandermal topical|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|بانديرمال كريم|f
pandermal|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|بانديرمال كريم|f
pangestazol|pantoprazole|pantoprazole|بانجيستازول|p
pantazol|pantoprazole|pantoprazole|بانتازول|p
pantoloc|pantoprazole|pantoprazole|بانتولوك|p
pantomedra|pantoprazole|pantoprazole|بانتوميدرا|p
pantomerican|pantoprazole|pantoprazole|بانتوميريكان|p
pantonap|pantoprazole|pantoprazole|بانتوناب|p
pantopi|pantoprazole|pantoprazole|بانتوبي|p
pantroglob|pantoprazole|pantoprazole|بانتروجلوب|p
paracetagen|acetaminophen|acetaminophen|باراسيتاجين|p
paracetamol adco|acetaminophen|acetaminophen|باراسيتامول-أدكو|p
paracetamol adwic|acetaminophen|acetaminophen|باراسيتامول|p
paracetamol cid|acetaminophen|acetaminophen|باراسيتامول-سيد|p
paracetamol kabi|acetaminophen|acetaminophen|باراسيتامول كابي|p
paracetamol mup|acetaminophen|acetaminophen|باراسيتامول -المهن|p
paracetamol pharco b|acetaminophen|acetaminophen|باراسيتامول-فاركو بي|p
paracetamol pharco|acetaminophen|acetaminophen|باراسيتامول-فاركو بي|f
paracetamol rameda|acetaminophen|acetaminophen|باراسيتامول  - راميدا|p
paracetamol|acetaminophen|acetaminophen|باراسيتامول|p
paracpimol|acetaminophen|acetaminophen|باراكبيمول|p
paragesic baby|acetaminophen|acetaminophen|باراجيسك بيبي|p
paragesic|acetaminophen|acetaminophen|باراجيسك|p
paralex|acetaminophen|acetaminophen|باراليكس|p
paramol|acetaminophen|acetaminophen|بارامول|p
pe ha luron f|hyaluronate|hyaluronate|بي-ها-لورون ف|p
pe ha luron|hyaluronate|hyaluronate|بي-ها-لورون ف|f
pe ha|hyaluronate|hyaluronate|بي-ها-لورون ف|f
pedicort forte|prednisolone|prednisolone|بيديكورت فورت|p
pedicort|prednisolone|prednisolone|بيديكورت|p
pentalipsy|gabapentin|gabapentin|بينتاليبسي|p
pentamol|acetaminophen|acetaminophen|بنتامول|p
pentastatin|rosuvastatin|rosuvastatin|بنتاستاتين|p
pentatrox|cefotaxime|cefotaxime|بنتاتروكس|p
peopobruf|ibuprofen|ibuprofen|بيبوبروف|p
peptoloc|pantoprazole|pantoprazole|بيبتولوك|p
pepzol|omeprazole|omeprazole|بيبزول|p
perfalgan|acetaminophen|acetaminophen|بيرفالجان|p
perloc|pantoprazole|pantoprazole|بيرلوك|p
pharma pred|prednisolone|prednisolone|فارمابريد|p
pharmaton kiddi syrup|vitamins|vitamins|فارماتون كيدي شراب|p
pharmaton kiddi|vitamins|vitamins|فارماتون كيدي شراب|f
pharmaton|vitamins|vitamins|فارماتون|p
pharofen|diclofenac|diclofenac|فاروفين|p
pharovit minerals|vitamins|vitamins|فاروفيت معادن|p
pharovit syrup|vitamins|vitamins|فاروفيت شراب|p
phragra|sildenafil|sildenafil|فراجرا|p
pirontagonist|montelukast|montelukast|بيرونتاجونيست|p
plaquverazon topical oint|betamethasone+calcipotriol|betamethasone|بلاكوفيرازون|p
plaquverazon topical|betamethasone+calcipotriol|betamethasone|بلاكوفيرازون|f
plaquverazon|betamethasone+calcipotriol|betamethasone|بلاكوفيرازون|f
polyfresh|hyaluronate|hyaluronate|بولي فريش|p
polynal|multivitamins+minerals|multivitamins|بولينال|p
polysacc|iron|iron|بوليساك|p
polyvision|ciprofloxacin|ciprofloxacin|بوليفيجن قطرة عين|p
ponstan|mefenamic acid|mefenamic acid|بونستان فورت|f
potafen|diclofenac|diclofenac|بوتافين|p
potaflam|diclofenac|diclofenac|بوتافلام|p
povidone skin cleanser|povidone iodine|povidone iodine|بوفيدون منظف للجلد|p
povidone skin|povidone iodine|povidone iodine|بوفيدون منظف للجلد|f
povidone|povidone iodine|povidone iodine|بوفيدون منظف للجلد|f
powerecta|vardenafil|vardenafil|باوريكتا|p
prazolosab|aripiprazole|aripiprazole|برازولوساب|p
pred forte|prednisolone|prednisolone|بريد فورت|p
predilone|prednisolone|prednisolone|بريديلون|p
prednis|prednisolone|prednisolone|بريدنيس|p
predsol forte|prednisolone|prednisolone|بريدسول فورت|p
predsol|prednisolone|prednisolone|بريدسول شراب زجاجة|p
pred|prednisolone|prednisolone|بريد فورت|f
pregaba|pregabalin|pregabalin|بريجابا|p
pregabedium|pregabalin|pregabalin|بريجابيديوم|p
pregadurff|pregabalin|pregabalin|بريجادورف|p
pregatrend|pregabalin|pregabalin|بريجاتريند|p
pregavalex|pregabalin|pregabalin|بريجافاليكس|p
pregdin apex|pregabalin|pregabalin|بريجدين ابيكس|p
pregdin|pregabalin|pregabalin|بريجدين ابيكس|f
pregesican|pregabalin|pregabalin|بريجيسيكان|p
pregvit zinc|vitamins|vitamins|بريجفيت زنك|p
pregvit|vitamins|vitamins|بريجفيت زنك|f
prenervanex|pregabalin|pregabalin|برينيرفانكس|p
pretoprazan|vonoprazan|vonoprazan|بريتوبرازان|p
prevenvast|atorvastatin|atorvastatin|بريفنفاست|p
primoxizar|moxifloxacin|moxifloxacin|بريموكسيزار|p
procidal|povidone iodine|povidone iodine|بروسيدال|p
profenid|ketoprofen|ketoprofen|بروفينيد|p
profinal paediatric|ibuprofen|ibuprofen|بروفينال|p
profinal|ibuprofen|ibuprofen|بروفينال|p
profusol|ibuprofen|ibuprofen|بروفوسول|p
proticaconazole|fluconazole|fluconazole|بروتيكاكونازول|p
protofenac|diclofenac|diclofenac|بروتوفيناك|p
protofix|pantoprazole|pantoprazole|بروتوفيكس|p
protoloc|pantoprazole|pantoprazole|بروتولوك|p
protopan|esomeprazole|esomeprazole|بروتوبان|p
provisc|hyaluronate|hyaluronate|بروفيسك|p
psoritop plus topical oint|betamethasone+calcipotriol|betamethasone|سوريستوب بلس مرهم|p
psoritop plus topical|betamethasone+calcipotriol|betamethasone|سوريستوب بلس مرهم|f
psoritop plus|betamethasone+calcipotriol|betamethasone|سوريستوب بلس مرهم|f
psoritreata oint|betamethasone+calcipotriol|betamethasone|سوريتريتا مرهم|p
psoritreata|betamethasone+calcipotriol|betamethasone|سوريتريتا مرهم|f
psychodal|risperidone|risperidone|سيكودال|p
psychopram|escitalopram|escitalopram|سيكوبرام|p
psyquel|quetiapine|quetiapine|سايكويل|p
pulomotax|cefotaxime|cefotaxime|بولوموتاكس . .|p
pumpizan|vonoprazan|vonoprazan|بمبيزان|p
pyral actifast|acetaminophen|acetaminophen|بيرال اكتيفاست|p
pyral|acetaminophen|acetaminophen|بيرال|p
pyritrust|acetaminophen|acetaminophen|بايريتراست|p
quadel|quetiapine|quetiapine|كواديل|p
quebolm|quetiapine|quetiapine|كيبولم|p
quedress|quetiapine|quetiapine|كويدريس|p
queenlept|pregabalin|pregabalin|كوينليبت|p
queenzolamide plus eye drop|dorzolamide+timolol|dorzolamide|كوينزولاميد بلس قطرة للعين|p
queenzolamide plus eye|dorzolamide+timolol|dorzolamide|كوينزولاميد بلس قطرة للعين|f
queenzolamide plus|dorzolamide+timolol|dorzolamide|كوينزولاميد بلس قطرة للعين|f
quetiasu|quetiapine|quetiapine|كويتياسو|p
quetiazic xr|quetiapine|quetiapine|كويتازيك اكس ار|p
quetiazic|quetiapine|quetiapine|كويتازيك اكس ار|f
quinofloxachem|moxifloxacin|moxifloxacin|كوينوفلوكساكيم|p
quinolorox|ciprofloxacin|ciprofloxacin|كيونولوركس|p
quinomoxin|moxifloxacin|moxifloxacin|كوينوموكسين|p
quinospan|ciprofloxacin|ciprofloxacin|كوينوسبان|p
quinostarmax|levofloxacin|levofloxacin|كوينوستارماكس|p
quitapex|quetiapine|quetiapine|كويتابيكس|p
quitcool xr|quetiapine|quetiapine|كويتكول اكس ار|p
quitcool|quetiapine|quetiapine|كويتكول اكس ار|f
quitiadel|quetiapine|quetiapine|كويتياديل|p
ragitovak|ondansetron|ondansetron|راجيتوفاك|p
rainbow vit syrup|vitamins|vitamins|راينبو فيت شراب|p
rainbow vit|vitamins|vitamins|راينبو فيت شراب|f
rainbow|vitamins|vitamins|راينبو فيت شراب|f
rame zithro|azithromycin|azithromycin|رامي-زيثرو|p
rameceftrax|ceftriaxone|ceftriaxone|راميسيفتراكس|p
ramedamycin plus eye drops|dexamethasone+tobramycin|dexamethasone|راميدامايسين بلس قطرة للعين|p
ramedamycin plus eye|dexamethasone+tobramycin|dexamethasone|راميدامايسين بلس قطرة للعين|f
ramedamycin plus|dexamethasone+tobramycin|dexamethasone|راميدامايسين بلس قطرة للعين|f
ramedazolamide eye drop|dorzolamide+timolol|dorzolamide|راميدازولاميد قطرة للعين|p
ramedazolamide eye|dorzolamide+timolol|dorzolamide|راميدازولاميد قطرة للعين|f
ramedazolamide|dorzolamide+timolol|dorzolamide|راميدازولاميد قطرة للعين|f
ramefluzole|fluconazole|fluconazole|رامفلوزول|p
rametax|cefotaxime|cefotaxime|راميتاكس|p
ramsoom|gabapentin|gabapentin|رامسوم|p
rancif|ciprofloxacin|ciprofloxacin|رانسيف|p
rapidinix|diclofenac|diclofenac|رابيدينكس|p
rapidoverd|vardenafil|vardenafil|رابيدوفيرد|p
rapido|fexofenadine|fexofenadine|رابيدو|p
rapidus|diclofenac|diclofenac|رابيدوس|p
rapifen|ibuprofen|ibuprofen|رابيفين|p
rapiflam|diclofenac|diclofenac|رابيفلام|p
raspelocin|moxifloxacin|moxifloxacin|راسبيلوسين|p
razanypt|vonoprazan|vonoprazan|رازانيبت|p
raziphemol|acetaminophen|acetaminophen|رازايفيمول|p
razopump|esomeprazole|esomeprazole|رازوبامب|p
rectivard|vardenafil|vardenafil|ريكتيفارد|p
redox vitamin|vitamin c|vitamin c|ريدوكس فيتامين سي|f
redoxon|vitamin c|vitamin c|ريدوكسون|p
redox|vitamin c|vitamin c|ريدوكس فيتامين سي|f
reen c|vitamin c|vitamin c|رين سي|p
reen|vitamin c|vitamin c|رين سي|f
reflutinal|esomeprazole|esomeprazole|ريفلوتينال|p
refluxeloc|vonoprazan|vonoprazan|ريفلاكسيلوك|p
refobacin|gentamicin|gentamicin|ريفوباسين|p
reglidib|glimepiride|glimepiride|ريجليديب|p
relikast|montelukast|montelukast|ريليكاست|p
repatoxaban|rivaroxaban|rivaroxaban|ريباتوكسابان|p
respatio|sildenafil|sildenafil|ريسباتيو|p
respiflox|levofloxacin|levofloxacin|ريسبيفلوكس|p
rheumafen acti gel|diclofenac|diclofenac|رومافين أكتي جل|p
rheumafen acti|diclofenac|diclofenac|رومافين أكتي جل|f
rheumafen|diclofenac|diclofenac|رومافين|p
rheumarene|diclofenac|diclofenac|رومارين|p
rhumaquick|diclofenac|diclofenac|رهوماكويك|p
rightiflox|moxifloxacin|moxifloxacin|رايتيفلوكس|p
rimstilacetam|levetiracetam|levetiracetam|ريمستيلاسيتام|p
ringer i v inf|calcium chloride+potassium chloride+sodium chloride|calcium chloride|رينجير|p
ringer i v|calcium chloride+potassium chloride+sodium chloride|calcium chloride|رينجير|f
ringer i|calcium chloride+potassium chloride+sodium chloride|calcium chloride|رينجير|f
riscure|risperidone|risperidone|ريسكيور|p
risdal|risperidone|risperidone|ريسدال|p
risek|omeprazole|omeprazole|ريسيك|p
risidrone|risperidone|risperidone|ريسيدرون|p
rispadex|risperidone|risperidone|رسبادكس|p
risperdal consta|risperidone|risperidone|ريسبيردال كونستا|p
risperdal|risperidone|risperidone|ريسبيردال|p
rivabedax|rivaroxaban|rivaroxaban|ريفابيداكس|p
rivaflowva|rivaroxaban|rivaroxaban|ريفافلوفا|p
rivarospire|rivaroxaban|rivaroxaban|ريفاروسبير|p
rivaxarelt|rivaroxaban|rivaroxaban|ريفاكساريلت|p
rocephin|ceftriaxone|ceftriaxone|روسيفين|p
rocinomex|ciprofloxacin|ciprofloxacin|روسينوميكس|p
romafen|diclofenac|diclofenac|رومافين|p
romalex|diclofenac|diclofenac|رومالكس|p
romantigra|vardenafil|vardenafil|رومانتيجرا|p
rosagel|metronidazole|metronidazole|روزاجل|p
rositor|rosuvastatin|rosuvastatin|روزيتور|p
rostatine|atorvastatin|atorvastatin|روزتاتين|p
rosucholest|rosuvastatin|rosuvastatin|روزوكوليست|p
rosulipid|rosuvastatin|rosuvastatin|روزيوليبيد|p
rosumop|rosuvastatin|rosuvastatin|روسوموب|p
rosuvast|rosuvastatin|rosuvastatin|روزوفاست|p
rota power vitamin|vitamin c|vitamin c|روتا باور فيتامين سي|f
rotadansetron|ondansetron|ondansetron|روتادانسيترون|p
rotamax|iron|iron|روتاماكس|p
rotapyretic|acetaminophen|acetaminophen|روتابيريتيك|p
roviaprega|pregabalin|pregabalin|روفيابريجا|p
rowadinafil|vardenafil|vardenafil|روادينافيل|p
rowamoxiflox|moxifloxacin|moxifloxacin|رواموكسيفلوكس|p
royafloxacin|levofloxacin|levofloxacin|رويافلوكساسين|p
sabect|ampicillin+sulbactam|ampicillin|سابكت|p
sacrofer|iron|iron|ساكروفير|p
safetrium kids|multivitamins+minerals|multivitamins|سيفتريوم كيدز|p
safetrium women|multivitamins+minerals|multivitamins|سيفتريوم وومن للسيدات|p
safetrium|multivitamins+minerals|multivitamins|سيفتريوم|p
sajalipsy|gabapentin|gabapentin|ساجاليبسي|p
salbovent forte|albuterol|albuterol|سالبوفنت فورت|p
salbovent respirator|albuterol|albuterol|سالبوفنت استنشاق|p
salbovent|albuterol|albuterol|سالبوفنت|p
salbutamol|albuterol|albuterol|سالبيوتامول|p
salcodin|prednisolone|prednisolone|سالكودين|p
sanolevox|levofloxacin|levofloxacin|سانوليفوكس|p
sanotact natural vitamin|vitamin c|vitamin c|سانوتاكت فيتامين سي الطبيعي|f
sanotact natural|vitamin c|vitamin c|سانوتاكت فيتامين سي الطبيعي|f
sanso b trio|vitamins|vitamins|سانسو بي تريو|p
sanso b|vitamins|vitamins|سانسو بي تريو|f
sanso c|vitamin c|vitamin c|سانسو سي|p
sansocod syrup|cod liver oil|cod liver oil|سانسوكود|p
sansocod|cod liver oil|cod liver oil|سانسوكود|f
sansovit with iron syrup|vitamins|vitamins|سانسوفيت بالحديد شراب|p
sansovit with iron|vitamins|vitamins|سانسوفيت بالحديد شراب|f
sansovit with|vitamins|vitamins|سانسوفيت بالحديد شراب|f
sanzalera|fexofenadine|fexofenadine|سانزاليرا|p
satenafil|sildenafil|sildenafil|ساتينافيل|p
satogler|atorvastatin|atorvastatin|ساتوجلر|p
schizodal|risperidone|risperidone|شيزودال|p
schizofy|aripiprazole|aripiprazole|شيزوفاي|p
schizoperdal|risperidone|risperidone|شيزوبيردال|p
schizostop|aripiprazole|aripiprazole|شيزوستوب|p
schizoswab|aripiprazole|aripiprazole|شيزوسواب|p
sedokast|montelukast|montelukast|سيدوكاست|p
seezar vita c oral drops|vitamin c|vitamin c|سيزار فيتا سي نقط فم|p
seezar vita c oral|vitamin c|vitamin c|سيزار فيتا سي نقط فم|f
seezar vita c|vitamin c|vitamin c|سيزار فيتا سي نقط فم|f
seezar vita|vitamin c|vitamin c|سيزار فيتا سي نقط فم|f
seezar|vitamin c|vitamin c|سيزار فيتا سي نقط فم|f
seizurless xr|levetiracetam|levetiracetam|سايزورليسس كسر|p
seizurless|levetiracetam|levetiracetam|سيزرليس|p
selectomycin d eye drops|dexamethasone+tobramycin|dexamethasone|سيليكتومايسين دي قطرة للعين|p
selectomycin d eye|dexamethasone+tobramycin|dexamethasone|سيليكتومايسين دي قطرة للعين|f
selectomycin d|dexamethasone+tobramycin|dexamethasone|سيليكتومايسين دي قطرة للعين|f
selectomycin|dexamethasone+tobramycin|dexamethasone|سيليكتومايسين دي قطرة للعين|f
septola lozenges|vitamin c|vitamin c|سيبتولا لوزينجيس هوني أند ليمون|p
septola|vitamin c|vitamin c|سبتولا|p
serigabtin|pregabalin|pregabalin|سيريجابتين|p
serioprazole|esomeprazole|esomeprazole|سريوبرازول|p
seroquel xr|quetiapine|quetiapine|سيروكويل اكس ار|p
seroquel|quetiapine|quetiapine|سيروكويل|p
serviflox|ciprofloxacin|ciprofloxacin|سرفيفلوكس|p
servivit plus|vitamins|vitamins|سيرفيفيت بلس|p
servivit|vitamins|vitamins|سيرفيفيت بلس|f
setronomet|ondansetron|ondansetron|سيترونوميت|p
shalgaten|gabapentin|gabapentin|شالجاتين|p
shamsomox|moxifloxacin|moxifloxacin|شامسوموكس|p
sigmacyn|ampicillin+sulbactam|ampicillin|سيجماسين|p
sigmadone|risperidone|risperidone|سيجمادون|p
sigmafenac|diclofenac|diclofenac|سيجمافيناك|p
sigmalip|atorvastatin|atorvastatin|سيجماليب|p
sigmataxim|cefotaxime|cefotaxime|سيجماتاكسيم|p
silagra|sildenafil|sildenafil|سيلاجرا|p
silanil|sildenafil|sildenafil|سيلانيل|p
sildatrona|sildenafil|sildenafil|سيلداترونا|p
sildava|sildenafil|sildenafil|سيلدافا|p
sildenarock|sildenafil|sildenafil|سيلديناروك|p
silden|sildenafil|sildenafil|سيلدين|p
sildinax|sildenafil|sildenafil|سيلديناكس|p
sildinova|sildenafil|sildenafil|سيلدينوفا|p
silistarkish|desloratadine|desloratadine|سيليستاركش|p
silvagra|sildenafil|sildenafil|سيلفاجرا|p
silver seas|cod liver oil|cod liver oil|سيلفر سيز|p
silvigo|sildenafil|sildenafil|سيلفيجو|p
silzi oral drops|cholecalciferol|cholecalciferol|سيلزي نقط|p
silzi oral|cholecalciferol|cholecalciferol|سيلزي نقط|f
silzi|cholecalciferol|cholecalciferol|سيلزي نقط|f
simezet|ezetimibe+simvastatin|ezetimibe|سايمزيت|p
simva eze|ezetimibe+simvastatin|ezetimibe|سيمفا ايز|p
simva map|ezetimibe+simvastatin|ezetimibe|سيمفا ماب|p
simvastacare|ezetimibe+simvastatin|ezetimibe|سيمفاستاكير|p
simvastimibe|ezetimibe+simvastatin|ezetimibe|سيمفاستيميب|p
simvaxibe|ezetimibe+simvastatin|ezetimibe|سيمفاكسيب|p
simva|ezetimibe+simvastatin|ezetimibe|سيمفا ماب|f
sina seas|cod liver oil|cod liver oil|سينا سيز|p
singukast|montelukast|montelukast|سينجوكاست|p
singulair|montelukast|montelukast|سينجولير|p
sinufen|ibuprofen|ibuprofen|سينوفين|p
skivalorine|desloratadine|desloratadine|سكيفالورين|p
snafi|tadalafil|tadalafil|سنافي|p
snapgab|pregabalin|pregabalin|سنابجاب|p
solodine antiseptic soln|povidone iodine|povidone iodine|سولودين محلول مطهر|p
solodine antiseptic|povidone iodine|povidone iodine|سولودين محلول مطهر|f
solodine|povidone iodine|povidone iodine|سولودين محلول مطهر|f
solofresh|hyaluronate|hyaluronate|سولوفريش قطرة عين|p
solupred oro|prednisolone|prednisolone|سولوبريد أورو|p
solupred|prednisolone|prednisolone|سولوبريد أورو|f
solvetra|vardenafil|vardenafil|سولفيترا|p
sovisc|hyaluronate|hyaluronate|سوفيسك|p
spididol|ibuprofen|ibuprofen|سبيديدول|p
spika|sildenafil|sildenafil|سبايكا|p
spiraquet|quetiapine|quetiapine|سبيراكويت|p
sport drink|multivitamins+minerals|multivitamins|سبورت درينك|p
sport|multivitamins+minerals|multivitamins|سبورت درينك|f
sprialypsy|levetiracetam|levetiracetam|سبيراليبسي|p
stablentin|gabapentin|gabapentin|ستابلينتين|p
starkoprex|tadalafil|tadalafil|ستاركوبريكس|p
statirose|rosuvastatin|rosuvastatin|ستاتيروز|p
statukast|montelukast|montelukast|ستاتوكاست|p
stimloric|desloratadine|desloratadine|ستيملوريك|p
stimu max|sildenafil|sildenafil|ستيمو-ماكس|p
stimu|sildenafil|sildenafil|ستيمو-ماكس|f
stomicope|esomeprazole|esomeprazole|ستوميكوب|p
stomopral|esomeprazole|esomeprazole|ستوموبرال|p
stopadol forte|acetaminophen|acetaminophen|ستوبادول فورت|p
stopadol joint|acetaminophen|acetaminophen|ستوبادول جوينت|p
stopadol|acetaminophen|acetaminophen|ستوبادول|p
stress formula|vitamins|vitamins|سترس فورميلا|p
stress|vitamins|vitamins|سترس فورميلا|f
stringazole|pantoprazole|pantoprazole|سترينجازول|p
sugarfall|glimepiride|glimepiride|سوجارفالل|p
sulbin|ampicillin+sulbactam|ampicillin|سالبين|p
sunnyfungal|fluconazole|fluconazole|صاني فانجال|p
sunseiz|levetiracetam|levetiracetam|صن سيز|p
super seas|cod liver oil|cod liver oil|سوبر سيز|p
super sept antiseptic solution|povidone iodine|povidone iodine|سوبر سيبت محلول مطهر|p
super sept antiseptic|povidone iodine|povidone iodine|سوبر سيبت محلول مطهر|f
super sept|povidone iodine|povidone iodine|سوبر سيبت محلول مطهر|f
supervine|vitamins|vitamins|سوبرفاين|p
suvikan|rosuvastatin|rosuvastatin|سوفيكان|p
swixdiclo|diclofenac|diclofenac|سويكسديكلو|p
sycocetam|levetiracetam|levetiracetam|سيكوسيتام|p
synerpen|ampicillin+sulbactam|ampicillin|سينيربين|p
syno vitamin|vitamin c|vitamin c|ساينو فيتامين سي|f
synocrom forte one|hyaluronate|hyaluronate|سينوكروم فورت ون|p
synocrom forte|hyaluronate|hyaluronate|سينوكروم فورت|p
synocrom|hyaluronate|hyaluronate|سينوكروم|p
syno|vitamin c|vitamin c|ساينو فيتامين سي|f
systymycin|azithromycin|azithromycin|سيستيميسين|p
sytron|iron|iron|سيترون|p
t grand plus eye drops|dexamethasone+tobramycin|dexamethasone|تي جراند بلس نقط للعين|p
t grand plus eye|dexamethasone+tobramycin|dexamethasone|تي جراند بلس نقط للعين|f
t grand plus|dexamethasone+tobramycin|dexamethasone|تي جراند بلس نقط للعين|f
tadafilgone|tadalafil|tadalafil|تادافيلجون|p
tadagold|tadalafil|tadalafil|تاداجولد|p
tadalandro|tadalafil|tadalafil|تادالاندرو|p
tadalasby|tadalafil|tadalafil|تادالاسبي|p
tadaliptis|tadalafil|tadalafil|تاداليبتس|p
tadalong|tadalafil|tadalafil|تادالونج|p
tadamance|tadalafil|tadalafil|تادامانس|p
tadanerfi|tadalafil|tadalafil|تادانيرفي|p
tadaraxia|tadalafil|tadalafil|تاداراكسيا|p
tadatrona|tadalafil|tadalafil|تاداترونا|p
tada|tadalafil|tadalafil|تادا|p
taloscito|escitalopram|escitalopram|تالوسيتو|p
tanvabet top oint|betamethasone+calcipotriol|betamethasone|تانفابيت مرهم|p
tanvabet top|betamethasone+calcipotriol|betamethasone|تانفابيت مرهم|f
tanvabet|betamethasone+calcipotriol|betamethasone|تانفابيت مرهم|f
targecetal|acetaminophen|acetaminophen|تارجيسيتال|p
targofloxin|levofloxacin|levofloxacin|تارجوفلوكسين|p
tavacin|levofloxacin|levofloxacin|تافاسين|p
tavanic|levofloxacin|levofloxacin|تافانيك|p
tavixinor|levofloxacin|levofloxacin|تافيكسينور|p
tavoniflox|levofloxacin|levofloxacin|تافونيفلوكس|p
tavoniza|vonoprazan|vonoprazan|تافونيزا|p
taximodel|cefotaxime|cefotaxime|تاكسيموديل|p
taxol|paclitaxel|paclitaxel|تاكسول|p
telfast|fexofenadine|fexofenadine|تلفاست|p
temporal|acetaminophen|acetaminophen|تمبورال|p
tempra|acetaminophen|acetaminophen|تيمبرا|p
tendratine|desloratadine|desloratadine|تندراتين|p
thalmotobrin d eye drops|dexamethasone+tobramycin|dexamethasone|ثالموتوبرين دي قطرة للعين|p
thalmotobrin d eye|dexamethasone+tobramycin|dexamethasone|ثالموتوبرين دي قطرة للعين|f
thalmotobrin d|dexamethasone+tobramycin|dexamethasone|ثالموتوبرين دي قطرة للعين|f
thera lo|acetaminophen|acetaminophen|ثيرا – لو|p
theragran m|vitamins|vitamins|ثيراجران- ام|p
theragran stress|vitamins|vitamins|ثيراجران سترس|p
thera|acetaminophen|acetaminophen|ثيرا – لو|f
thormoxiban|rivaroxaban|rivaroxaban|ثورموكسيبان|p
three drops|cholecalciferol|cholecalciferol|ثري دروبس|p
thromoxiban|rivaroxaban|rivaroxaban|ثروموكسيبان|p
timbestatin|ezetimibe+simvastatin|ezetimibe|تيمبيستاتين|p
timosopt eye drops|dorzolamide+timolol|dorzolamide|تروسوبت نقط للعين|p
timosopt eye|dorzolamide+timolol|dorzolamide|تروسوبت نقط للعين|f
timosopt|dorzolamide+timolol|dorzolamide|تروسوبت نقط للعين|f
tiralepsy xr|levetiracetam|levetiracetam|تيراليبسي اكس ار|p
tiralepsy|levetiracetam|levetiracetam|تيراليبسي|p
tiratam xr|levetiracetam|levetiracetam|تيراتام كسر|p
tiratam|levetiracetam|levetiracetam|تيراتام|p
tobracoid eye drops|dexamethasone+tobramycin|dexamethasone|توبراكويد قطرة للعين|p
tobracoid eye|dexamethasone+tobramycin|dexamethasone|توبراكويد قطرة للعين|f
tobracoid|dexamethasone+tobramycin|dexamethasone|توبراكويد قطرة للعين|f
tobradex eye oint|dexamethasone+tobramycin|dexamethasone|توبرادكس مرهم عين|p
tobradex eye susp drops|dexamethasone+tobramycin|dexamethasone|توبرادكس قطرة عين معلق|p
tobradex eye susp|dexamethasone+tobramycin|dexamethasone|توبرادكس قطرة عين معلق|f
tobradex eye|dexamethasone+tobramycin|dexamethasone|توبرادكس مرهم عين|f
tobradex|dexamethasone+tobramycin|dexamethasone|توبرادكس مرهم عين|f
tonic emulsion syrup|cod liver oil|cod liver oil|تونك ايمولشن شراب|p
tonic emulsion|cod liver oil|cod liver oil|تونك ايمولشن شراب|f
tonic|cod liver oil|cod liver oil|تونك ايمولشن شراب|f
top fam|ketoprofen|ketoprofen|توب فام|p
top flam cream|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|توب-فلام كريم|p
top flam oint|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|توب فلام مرهم|p
top flam|gramicidin+neomycin+nystatin+triamcinolone|gramicidin|توب-فلام كريم|f
topoprazan|vonoprazan|vonoprazan|توبوبرازان|p
torastatin|atorvastatin|atorvastatin|توراستاتين|p
torvast|atorvastatin|atorvastatin|تورفاست|p
total|cod liver oil|cod liver oil|توتال|p
toty grand syrup|multivitamins+minerals|multivitamins|توتي جراند شراب|p
toty grand|multivitamins+minerals|multivitamins|توتي جراند شراب|f
toty|multivitamins+minerals|multivitamins|توتي جراند شراب|f
treflucan|fluconazole|fluconazole|تريفلوكان|p
triamerican|ceftriaxone|ceftriaxone|ترياميريكان|p
triaxone|ceftriaxone|ceftriaxone|ترياكسون|p
trichocid|metronidazole|metronidazole|تريكوسيد|p
trichogel|metronidazole|metronidazole|تريكوجيل|p
trichogyl|metronidazole|metronidazole|تريكوجيل|p
triconal|fluconazole|fluconazole|تريكونال|p
trinovume|levetiracetam|levetiracetam|ترينوفيوم|p
trixamarc|ceftriaxone|ceftriaxone|تريكسامارك|p
trixomash|ceftriaxone|ceftriaxone|تريكسوماش|p
trument topical oint|betamethasone+calcipotriol|betamethasone|ترومينت مرهم موضعي|p
trument topical|betamethasone+calcipotriol|betamethasone|ترومينت مرهم موضعي|f
trument|betamethasone+calcipotriol|betamethasone|ترومينت مرهم موضعي|f
tulangodrop|cholecalciferol|cholecalciferol|تولانجودروب|p
turbo vitra|vardenafil|vardenafil|تربو فيترا|p
turbo|vardenafil|vardenafil|تربو فيترا|f
twinzol eye drops|dorzolamide+timolol|dorzolamide|توينزول إيي|p
twinzol eye|dorzolamide+timolol|dorzolamide|توينزول إيي|f
twinzol|dorzolamide+timolol|dorzolamide|توينزول إيي|f
ulstop|omeprazole|omeprazole|الستوب|p
ultra seas syrup|cod liver oil|cod liver oil|التراسيز شراب|p
ultra seas|cod liver oil|cod liver oil|التراسيز شراب|f
ultra vitamin|vitamin c|vitamin c|الترا فيتامين سي|f
ultracillin|ampicillin+sulbactam|ampicillin|التراسيللين|p
ultracipro e r|ciprofloxacin|ciprofloxacin|التراسيبرو  اي ار|p
ultracipro e|ciprofloxacin|ciprofloxacin|التراسيبرو  اي ار|f
ultracipro|ciprofloxacin|ciprofloxacin|التراسيبرو  اي ار|f
ultramox|amoxicillin+clavulanic acid|amoxicillin|التراموكس|p
ultranyl|cod liver oil|cod liver oil|الترانيل|p
unasyn|ampicillin+sulbactam|ampicillin|يوناسين|p
unibiotic|levofloxacin|levofloxacin|أونيبيوتيك|p
unicetamol|acetaminophen|acetaminophen|يونيسيتامول|p
unictam|ampicillin+sulbactam|ampicillin|يونيكتام|p
unifungi|fluconazole|fluconazole|يونيفنجي|p
uniloxam|levofloxacin|levofloxacin|يونيلوكسام|p
unimox|amoxicillin|amoxicillin|يونيموكس|p
unipricort|prednisolone|prednisolone|يونيبريكورت|p
unipridol forte|prednisolone|prednisolone|يونيبريدول فورت|p
unipridol|prednisolone|prednisolone|يونيبريدول|p
unirapecure|diclofenac|diclofenac|يونيرابيكيور|p
unitaxel|paclitaxel|paclitaxel|يونيتاكسيل|p
univit syrup|vitamins|vitamins|يونيفيت شراب|p
univit|vitamins|vitamins|يونيفيت شراب|f
unizithrin|azithromycin|azithromycin|يونيزيثرين|p
unizithrocure|azithromycin|azithromycin|يونيزيثروكيور|p
ur c oral drops|vitamin c|vitamin c|يو ار-سي قطرات للفم|p
ur c oral|vitamin c|vitamin c|يو ار-سي قطرات للفم|f
ur c|vitamin c|vitamin c|يو ار-سي قطرات للفم|f
ur d|cholecalciferol|cholecalciferol|يو ار-دي|p
utoclind|clindamycin|clindamycin|يوتوكليند|p
v gone|sildenafil|sildenafil|في-جون|p
vagiclind|clindamycin|clindamycin|فاجيكليند|p
vakter antiseptic soln|povidone iodine|povidone iodine|فاكتير أنتيسيبتيك .|p
vakter antiseptic|povidone iodine|povidone iodine|فاكتير أنتيسيبتيك .|f
vakter|povidone iodine|povidone iodine|فاكتير أنتيسيبتيك .|f
valudal|cholecalciferol|cholecalciferol|فالودال|p
vanish|ezetimibe+simvastatin|ezetimibe|فانيش|p
vantomor|diclofenac|diclofenac|فانتومور|p
vardapex|vardenafil|vardenafil|فاردابكس|p
vardarict|vardenafil|vardenafil|فارداريكت|p
vardatrin|vardenafil|vardenafil|فارداترين|p
vardection|vardenafil|vardenafil|فارديكشن|p
vardena|vardenafil|vardenafil|فاردينا|p
vardenorect|vardenafil|vardenafil|فاردينوريكت|p
varde|vardenafil|vardenafil|فاردي|p
vardinacare|vardenafil|vardenafil|فارديناكير|p
vardirose|vardenafil|vardenafil|فارديروز|p
varnova|vardenafil|vardenafil|فارنوفا|p
varoxaban|rivaroxaban|rivaroxaban|فاروكسبان|p
vastaflam|diclofenac|diclofenac|فاستافلام|p
vastasiero|rosuvastatin|rosuvastatin|فاستاسيرو|p
vastatinal|ezetimibe+simvastatin|ezetimibe|فاستاتينال|p
vaxato|rivaroxaban|rivaroxaban|فاكساتو|p
vedipex|cholecalciferol|cholecalciferol|فيديبكس|p
vedraphenal|acetaminophen|acetaminophen|فيدرافينال|p
vegapantin|gabapentin|gabapentin|فيجابانتين|p
venaxan|levofloxacin|levofloxacin|فيناكسان|p
vental inhaler|albuterol|albuterol|فنتال بخاخ|p
vental|albuterol|albuterol|فنتال|p
ventasthma|montelukast|montelukast|فنتازما|p
ventene|albuterol|albuterol|فنتين|p
ventolin diskus|albuterol|albuterol|فنتولين ديسكس|p
ventolin evohaler|albuterol|albuterol|فنتولين ايفوهيلر|p
ventolin rotacaps|albuterol|albuterol|فنتولين روتاكابس|p
ventolin|albuterol|albuterol|فنتولين|p
veora|sildenafil|sildenafil|فيورا|p
verdapiotal|escitalopram|escitalopram|فيردابيوتال|p
verdenodeb|vardenafil|vardenafil|فيردينوديب|p
vetosimvameb|ezetimibe+simvastatin|ezetimibe|فيتوسيمفاميب|p
vetoyagra|sildenafil|sildenafil|فيتوياجرا|p
viagra|sildenafil|sildenafil|فياجرا|p
viasalmol|albuterol|albuterol|فياسالمول|p
viavag|sildenafil|sildenafil|فيافاج|p
vidrop|cholecalciferol|cholecalciferol|فيدروب|p
vigadol|sildenafil|sildenafil|فيجادول|p
vigafil|vardenafil|vardenafil|فيجافيل|p
vigamox|moxifloxacin|moxifloxacin|فيجاموكس|p
vigorama|sildenafil|sildenafil|فيجوراما|p
vigoran|sildenafil|sildenafil|فيجوران|p
vigorex|sildenafil|sildenafil|فيجوريكس|p
vimodame|clindamycin|clindamycin|فيمودام|p
vinapotex|rosuvastatin|rosuvastatin|فينابوتكس|p
virecta|sildenafil|sildenafil|فايركتا|p
viscoplus matrix|hyaluronate|hyaluronate|فيسكوبلس ماتريكس|p
viscoplus|hyaluronate|hyaluronate|فيسكوبلس|p
vismed multi|hyaluronate|hyaluronate|فيزميد مالتي|p
vismed|hyaluronate|hyaluronate|فيزميد|p
vit c extra|vitamin c|vitamin c|فيتا سي اكسترا|p
vit c|vitamin c|vitamin c|فيتا سي|p
vitaced vitamin|vitamin c|vitamin c|فيتاسيد فيتامين سي|f
vitaced|vitamin c|vitamin c|فيتاسيد فيتامين سي|f
vitacid c|vitamin c|vitamin c|فيتاسيد سي|p
vitalox complete a z|multivitamins+minerals|multivitamins|فيتالوكس كومبليت ايه تو زد|p
vitalox complete a|multivitamins+minerals|multivitamins|فيتالوكس كومبليت ايه تو زد|f
vitalox complete|multivitamins+minerals|multivitamins|فيتالوكس كومبليت ايه تو زد|f
vitalox eve|multivitamins+minerals|multivitamins|فيتالوكس ايف|p
vitalox junior liquid|multivitamins+minerals|multivitamins|فيتالوكس جونيور ليكويد|p
vitalox junior|multivitamins+minerals|multivitamins|فيتالوكس جونيور ليكويد|f
vitalox|multivitamins+minerals|multivitamins|فيتالوكس|p
vitamount syrup|vitamins|vitamins|فيتاماونت شراب فيتامينات|p
vitaphos elixir|vitamins|vitamins|فيتافوس اليكسير|p
vitaphos|vitamins|vitamins|فيتافوس اليكسير|f
vitatron|multivitamins+minerals|multivitamins|فيتاترون|p
viterra plus|vitamins|vitamins|فيتيرا بلاس|p
viterra|vitamins|vitamins|فيتيرا بلاس|f
vivanza|vardenafil|vardenafil|فيفانزا|p
volitracin|levofloxacin|levofloxacin|فوليتراسين|p
voltaren ophta|diclofenac|diclofenac|فولتارين اوفثا|p
voltaren sr|diclofenac|diclofenac|فولتارين|p
voltaren|diclofenac|diclofenac|فولتارين|p
voltinac k|diclofenac|diclofenac|فولتيناك ك|p
vomifraton|ondansetron|ondansetron|فوميفراتون|p
vonacidan|vonoprazan|vonoprazan|فوناسيدان|p
vonafut|vonoprazan|vonoprazan|فونافوت|p
vonanavy|vonoprazan|vonoprazan|فونانافي|p
vonaspire|vonoprazan|vonoprazan|فوناسباير|p
vondalous|vonoprazan|vonoprazan|فوندالوس|p
vonogastric|vonoprazan|vonoprazan|فونوجاستريك|p
vonopep|vonoprazan|vonoprazan|فونوبيب|p
vonopramer|vonoprazan|vonoprazan|فونوبرامير|p
vonopravin|vonoprazan|vonoprazan|فونوبرافين|p
vonseca|vonoprazan|vonoprazan|فونسيكا|p
vonteroid|atorvastatin|atorvastatin|فونتيرويد|p
votriaxone|ceftriaxone|ceftriaxone|فوترياكسون|p
vronogabic|pregabalin|pregabalin|فرونوجابيك|p
vucefetax|cefotaxime|cefotaxime|فوسيفتاكس|p
westair|montelukast|montelukast|ويست اير|p
westrecta|vardenafil|vardenafil|ويستريكتا|p
wintriaxone|ceftriaxone|ceftriaxone|وينترياكسون|p
xamiol scalp gel|betamethasone+calcipotriol|betamethasone|زاميول جل لفروة الرأس|p
xamiol scalp|betamethasone+calcipotriol|betamethasone|زاميول جل لفروة الرأس|f
xamiol|betamethasone+calcipotriol|betamethasone|زاميول جل لفروة الرأس|f
xanoxiban|rivaroxaban|rivaroxaban|زانوكسيبان|p
xanprazan|vonoprazan|vonoprazan|زانبرازان|p
xarelto|rivaroxaban|rivaroxaban|زارلتو|p
xerexomair|azithromycin|azithromycin|زيريكسومير|p
xiclav|amoxicillin+clavulanic acid|amoxicillin|زيكلاف|p
xiloial eye drops|hyaluronate|hyaluronate|زيلويال قطرة عين|p
xiloial eye|hyaluronate|hyaluronate|زيلويال قطرة عين|f
xiloial mono eye drops|hyaluronate|hyaluronate|زيلويال مونو قطرة للعين|p
xiloial mono eye|hyaluronate|hyaluronate|زيلويال مونو قطرة للعين|f
xiloial mono|hyaluronate|hyaluronate|زيلويال مونو قطرة للعين|f
xiloial|hyaluronate|hyaluronate|زيلويال قطرة عين|f
xilone forte|prednisolone|prednisolone|زيلون فورت|p
xilone|prednisolone|prednisolone|زيلون|p
xithrobiotic ophthalmic sol|azithromycin|azithromycin|اكسيثرو بايوتك اوفثالميك|p
xithrobiotic ophthalmic|azithromycin|azithromycin|اكسيثرو بايوتك اوفثالميك|f
xithrobiotic|azithromycin|azithromycin|زيثروبيوتيك|p
xithrone|azithromycin|azithromycin|زيثرون|p
xolamol eye drops|dorzolamide+timolol|dorzolamide|زولامول قطرة عين|p
xolamol eye|dorzolamide+timolol|dorzolamide|زولامول قطرة عين|f
xolamol|dorzolamide+timolol|dorzolamide|زولامول قطرة عين|f
xomega syrup|cod liver oil|cod liver oil|زوميجا شراب|p
xomega|cod liver oil|cod liver oil|زوميجا شراب|f
xoraxon|ceftriaxone|ceftriaxone|زوراكسون|p
xorin|cefotaxime|cefotaxime|زورين|p
xyclindo|clindamycin|clindamycin|زيكليندو|p
xygarot|escitalopram|escitalopram|زيجاروت|p
zacaglone|diclofenac|diclofenac|زكالجون|p
zadmicin|gentamicin|gentamicin|زادميسين|p
zalipritz|azithromycin|azithromycin|زاليبريتز|p
zathrotrue|azithromycin|azithromycin|زاثروترو|p
zeramerate|azithromycin|azithromycin|زيراميرات|p
zesperone|risperidone|risperidone|زيسبيرون|p
zetlip plus|ezetimibe+simvastatin|ezetimibe|زيتليب بلس|p
zisrocin|azithromycin|azithromycin|زيسروسين|p
zithotrac|azithromycin|azithromycin|زيثوتراك|p
zithrodose|azithromycin|azithromycin|زيثرودوز|p
zithrokan|azithromycin|azithromycin|زيثروكان|p
zithromax|azithromycin|azithromycin|زيثروماكس|p
zithrophate|azithromycin|azithromycin|زيثروفيت|p
zithropro|azithromycin|azithromycin|زيثروبرو|p
zitoxanal|diclofenac|diclofenac|زيتوكسانال|p
zmaxe|azithromycin|azithromycin|زماكس|p
zocozet|ezetimibe+simvastatin|ezetimibe|زوكوزيت|p
zofatrone|ondansetron|ondansetron|زوفاترون|p
zofran|ondansetron|ondansetron|زوفران|p
zolguard|metronidazole|metronidazole|زولجارد|p
zomegipral|esomeprazole|esomeprazole|زوميجيبرال|p
zoxidel|ceftriaxone|ceftriaxone|زوكسيديل|p
zurcal|pantoprazole|pantoprazole|زوركال|p
''';

List<EgyptianBrand>? _all;
Map<String, EgyptianBrand>? _byBrand;
Map<String, EgyptianBrand>? _byArabic;

List<EgyptianBrand> get egyptianBrands => _all ??= _parse();

List<EgyptianBrand> _parse() {
  final out = <EgyptianBrand>[];
  for (final line in _rows.split('\n')) {
    if (line.trim().isEmpty) continue;
    final parts = line.split('|');
    if (parts.length != 5) continue;
    final ingredients = parts[1].split('+').where((i) => i.isNotEmpty).toList();
    if (ingredients.isEmpty) continue;
    out.add(EgyptianBrand(
      brand: parts[0],
      ingredients: ingredients,
      searched: parts[2],
      arabic: parts[3],
      family: parts[4] == 'f',
    ));
  }
  return out;
}

/// Lower case, trimmed, single spaces.
String _plain(String value) =>
    value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Arabic letters that people write more than one way, folded to one form, so
/// that a name typed without hamza still matches the stored spelling.
String _arabicKey(String value) {
  var text = value.trim();
  text = text.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
  text = text.replaceAll(RegExp(r'[\u0623\u0625\u0622\u0671]'), '\u0627');
  text = text.replaceAll('\u0649', '\u064A');
  text = text.replaceAll('\u0629', '\u0647');
  text = text.replaceAll('\u0624', '\u0648');
  text = text.replaceAll('\u0626', '\u064A');
  text = text.replaceAll(RegExp(r'\s+'), ' ');
  return text.trim();
}

/// The Egyptian brand a query names, or null when it names none.
///
/// The English brand matches exactly. The Arabic name matches on the folded
/// spelling, so hamza and taa marbuta variants do not matter.
EgyptianBrand? egyptianBrandFor(String rawQuery) {
  final wanted = _plain(rawQuery);
  if (wanted.isEmpty) return null;
  final brand = _byBrand ??= {
    for (final row in egyptianBrands) row.brand: row,
  };
  final exact = brand[wanted];
  if (exact != null) return exact;

  final arabic = _byArabic ??= {
    for (final row in egyptianBrands)
      if (row.arabic.isNotEmpty) _arabicKey(row.arabic): row,
  };
  final arabicHit = arabic[_arabicKey(rawQuery)];
  if (arabicHit != null) return arabicHit;

  // A name that only begins a brand still resolves when exactly one brand
  // starts that way, so "congest" reaches congestal and "بونستان" reaches
  // بونستان فورت. Two possible brands means no answer rather than a guess.
  if (wanted.length >= 3) {
    final starts = <EgyptianBrand>[];
    for (final row in egyptianBrands) {
      if (row.brand.startsWith(wanted)) {
        starts.add(row);
        if (starts.length > 1) break;
      }
    }
    if (starts.length == 1) return starts.first;
  }
  final arabicWanted = _arabicKey(rawQuery);
  if (arabicWanted.length >= 3) {
    final starts = <EgyptianBrand>[];
    for (final row in egyptianBrands) {
      if (row.arabic.isNotEmpty && _arabicKey(row.arabic).startsWith(arabicWanted)) {
        starts.add(row);
        if (starts.length > 1) break;
      }
    }
    if (starts.length == 1) return starts.first;
  }
  return null;
}
