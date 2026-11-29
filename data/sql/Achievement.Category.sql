SELECT c.Name_lang,
  CASE WHEN c.Parent IN (SELECT p.ID FROM Achievement_Category AS p) THEN c.Parent ELSE -1 END
FROM Achievement_Category AS c
WHERE c.ID = ?1;
