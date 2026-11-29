SELECT
  t.ID,
  t.FirstTraitNodeID,
  t.TitleText_lang
FROM TraitTree AS t
WHERE t.ID = ?1;
