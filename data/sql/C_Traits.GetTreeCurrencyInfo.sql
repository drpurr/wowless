SELECT x.TraitCurrencyID
FROM TraitTreeXTraitCurrency AS x
WHERE x.TraitTreeID = ?1
ORDER BY x.`Index`;
