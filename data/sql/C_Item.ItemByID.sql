-- local addition (wow-ui-mockup): name (ItemSparse) and icon (Item) of an item
SELECT
  COALESCE(s.Display_lang, ''),
  i.IconFileDataID
FROM Item AS i
LEFT JOIN ItemSparse AS s ON s.ID = i.ID
WHERE i.ID = ?1;
