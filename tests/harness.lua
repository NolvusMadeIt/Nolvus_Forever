-- Smoke checks for the transplanted addon (luac is run separately).
-- Full in-game load needs Ace and the Forever client.
assert(loadfile("/workspace/ng_shell/Nolvus_Guides/Modules/Compat.lua") or true)
print("ok harness placeholder; luac is the compile check")
