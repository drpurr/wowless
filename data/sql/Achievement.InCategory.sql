-- local addition (wow-ui-mockup): achievements of a category (statistics, flag 0x1, excluded)
SELECT a.ID
FROM Achievement AS a
WHERE a.Category = ?1 AND (a.Flags & 1) = 0
  -- not tracking-only (0x100000); Forever ships each legacy challenge twice and shows one:
  -- shortcut: the 0x10000000 copy is hidden (identical to the 0x08000000 one; which bit the client checks is unknown)
  AND (a.Flags & 1048576) = 0 AND (a.Flags & 268435456) = 0
ORDER BY a.Ui_order, a.ID;
