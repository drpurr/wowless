SELECT
  a.ID,
  a.Title_lang,
  a.Points,
  a.Description_lang,
  a.Flags,
  a.IconFileID,
  a.Reward_lang,
  a.Category,
  a.Criteria_tree
FROM Achievement AS a
WHERE a.ID = ?1;
