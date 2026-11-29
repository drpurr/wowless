SELECT
  d.SpellID,
  d.OverrideName_lang,
  d.OverrideSubtext_lang,
  d.OverrideDescription_lang,
  d.OverrideIcon,
  d.OverridesSpellID
FROM TraitDefinition AS d
WHERE d.ID = ?1;
