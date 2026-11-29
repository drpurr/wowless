SELECT
  c.ID,
  c.CondType,
  c.SpentAmountRequired,
  c.TraitCurrencyID,
  c.RequiredLevel,
  c.QuestID,
  c.AchievementID,
  c.SpecSetID,
  c.GrantedRanks,
  c.Flags
FROM TraitCond AS c
WHERE c.ID = ?1;
