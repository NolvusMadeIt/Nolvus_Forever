-- Plugin interface for guide content. This addon ships with no guides.
local addonName, addon = ...

function addon:LoadGuideTable(guide)
    if type(guide) ~= "table" then return end
    self.currentGuide = guide
    if self.SetStep then
        self.SetStep(guide.current or 1)
    end
end
