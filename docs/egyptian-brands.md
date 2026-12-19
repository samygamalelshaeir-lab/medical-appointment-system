# Egyptian brand names

The medicine lookup searches openFDA, which indexes US labelling. A brand that
only exists in Egypt is not in it, so "بروفين" or "Brufen" used to come back
empty even though the drug is a plain ibuprofen.

`lib/utils/egyptian_brands.dart` carries the missing step: brand name to active
ingredient. The lookup resolves the brand, searches the ingredient, and the
screen says which name it searched. Nothing else about the lookup changed.

## Where a row comes from

A row is in the table only when all of these hold. The table is generated from
the sources, never typed by hand.

1. **Two published Egyptian drug datasets agree.** Both must list the same
   brand with the same active ingredient:
   - [eg-drugs](https://github.com/mahmoudfalous/eg-drugs) — 27,617 products,
     data under CC BY 4.0, credit: "Egyptian Drug Database (`eg-drugs`) by
     Mahmoud Mohamed".
   - [egyptian-drug-database](https://github.com/karem505/egyptian-drug-database)
     — 25,070 products, CC0.

   Ingredient names are compared after folding salt forms (hydrochloride,
   fumarate, sodium ...) and international/US spellings (paracetamol /
   acetaminophen, salbutamol / albuterol). A brand whose ingredient differs
   between the two is left out.

2. **openFDA answers for the ingredient.** The exact name in the row's
   `searched` field returns at least one label from api.fda.gov. An ingredient
   with no label there is not mapped, because the screen would still end in
   "not found". This is also why etoricoxib, dapoxetine and drotaverine are
   absent: they are not FDA-approved.

3. **Combination products keep every ingredient**, in the register's order.
   `searched` is the first one.

4. **Brand families.** When every product sold under a brand shares one active
   ingredient (PONSTAN, whose only registered product is PONSTAN FORTE), the
   bare brand is a row too, flagged `family`. A family that mixes ingredients
   gets no bare-brand row.

## What the row does not claim

- It is not a recommendation, a dose, or an alternative. It only says which
  active ingredient the register lists under that brand.
- The two datasets are independent publications but they may share upstream
  provenance, so agreement is corroboration, not proof. Rows that also match a
  US label by brand name (Amoxil, Flagyl, Voltaren) or a pharmacy or regulator
  listing were checked separately; see the sample in the pull request.
- Arabic names come from the same two datasets. Where they disagree, the
  Arabic field is left empty rather than guessed.

## The official register

The Egyptian Drug Authority's register (EDDB,
<https://eservices.edaegypt.gov.eg/EDASearch/SearchRegDrugs.aspx>) is the
authority for this mapping, and it does list trade name next to generic name.
It sits behind an image captcha and offers no API or bulk export, so it cannot
be read at scale, and the two spot checks attempted from a browser were
rejected by the captcha. It is used as a reference point, not as a data source.

## Provenance file

`docs/egyptian-brands-sources.csv` has one row per brand with the ingredient,
the Arabic name, the openFDA generic name that answered, how many products each
dataset lists, and the exact product names each dataset used. That file is what
the table is generated from; if a row is ever questioned, the answer is there.
