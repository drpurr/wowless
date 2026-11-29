-- local addition (wow-ui-mockup)
SELECT
  r.ID AS renownRewardID,
  r.Description_lang AS 'description',
  r.Icon AS 'icon',
  r.MountID AS 'mountID',
  r.Name_lang AS 'name',
  r.SpellID AS 'spellID',
  r.CharTitlesID AS 'titleMaskID',
  r.ToastDescription_lang AS 'toastDescription',
  r.TransmogID AS 'transmogID',
  r.TransmogIllusionID AS 'transmogIllusionSourceID',
  r.TransmogSetID AS 'transmogSetID',
  r.UiOrder AS 'uiOrder',
  CASE WHEN r.ItemID != 0 THEN r.ItemID END AS itemID
FROM RenownRewards AS r
INNER JOIN Covenant AS c ON r.CovenantID = c.ID
WHERE c.FactionID = ?1 AND r.Level = ?2
ORDER BY r.UiOrder;
