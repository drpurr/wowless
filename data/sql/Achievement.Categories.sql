-- local addition (wow-ui-mockup): every achievement category, in UI order
SELECT c.ID,
  -- a parent that is not a category (Forever stores 32767) means a root, which the API reports as -1
  CASE WHEN c.Parent IN (SELECT p.ID FROM Achievement_Category AS p) THEN c.Parent ELSE -1 END
FROM Achievement_Category AS c
ORDER BY c.Ui_order, c.ID;
