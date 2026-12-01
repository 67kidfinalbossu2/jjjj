return function()
local MusicPage = RegisterTab("Music", "Music", "headphones")

        -- 2. Roblox Audio Player & Visualizer Controls
        local mCard1 = CreateCard(MusicPage, "Roblox Audio Player")
        local customIdInput = "7025810761"
        local origBgmVols = {}
        local bgmConn = nil
        local function toggleMuteGameMusic(state)
            _G.DarlingX_MuteGameMusic = state
            if state then
                local function silence(s)
                    if s:IsA("Sound") and s.Name ~= "MonodyBGM" and not s:IsDescendantOf(ScreenGui) then
                        if origBgmVols[s] == nil then origBgmVols[s] = s.Volume end
                        s.Volume = 0
                    end
                end
                for _, s in ipairs(game:GetService("SoundService"):GetDescendants()) do silence(s) end
                for _, s in ipairs(Workspace:GetDescendants()) do if s:IsA("Sound") and s.Name ~= "MonodyBGM" then silence(s) end end
                if not bgmConn then
                    bgmConn = Scope:Connect(game:GetService("SoundService").DescendantAdded,function(s)
                        if _G.DarlingX_MuteGameMusic and s:IsA("Sound") and s.Name ~= "MonodyBGM" then
                            if origBgmVols[s] == nil then origBgmVols[s] = s.Volume end
                            s.Volume = 0
                        end
                    end)
                end
            else
                if bgmConn then bgmConn:Disconnect(); bgmConn = nil end
                for s, vol in pairs(origBgmVols) do
                    if s and s.Parent then pcall(function() s.Volume = vol end) end
                end
                table.clear(origBgmVols)
            end
        end

        AddToggle(mCard1, "Mute Game Background Music", "Mute Roblox Blox Fruits background music while playing custom audio", false, function(state)
            toggleMuteGameMusic(state)
            Notify("Music Player", "Game BGM: " .. (state and "Muted" or "Restored"))
        end)

        local soundInputObj = AddInput(mCard1, "Custom Sound ID", "Enter Roblox Asset ID (e.g. 7025810761)...", "7025810761", function(v)
            customIdInput = tostring(v or "")
        end)

        AddButton(mCard1, "Play", function()
            local raw = (soundInputObj and soundInputObj.GetText and soundInputObj.GetText()) or customIdInput or "90089940136467"
            local trimmed = tostring(raw):gsub("^%s+", ""):gsub("%s+$", "")
            if _G.MonodyMusic then
                if #trimmed > 0 then
                    _G.MonodyMusic.Play(trimmed, "")
                    Notify("Music Player", "Playing audio: " .. trimmed)
                else
                    _G.MonodyMusic.Play("90089940136467", "Montagem Phonk")
                    Notify("Music Player", "Playing Montagem Phonk")
                end
            end
        end)

        AddButton(mCard1, "Pause", function()
            if _G.MonodyMusic then
                _G.MonodyMusic.Pause()
                Notify("Music Player", "Playback paused")
            end
        end)

        AddButton(mCard1, "Resume", function()
            if _G.MonodyMusic then
                _G.MonodyMusic.Resume()
                Notify("Music Player", "Playback resumed")
            end
        end)

        AddButton(mCard1, "Stop", function()
            if _G.MonodyMusic then
                _G.MonodyMusic.Stop()
                Notify("Music Player", "Playback stopped")
            end
        end)

        -- Quick Guaranteed Audio Track
        AddButton(mCard1, "Play Montagem Phonk", function()
            if soundInputObj and soundInputObj.SetText then soundInputObj.SetText("90089940136467") end
            if _G.MonodyMusic then
                _G.MonodyMusic.Play("90089940136467", "Montagem Phonk")
                Notify("Music Player", "Now playing: Montagem Phonk")
            end
        end)

        AddSlider(mCard1, "Volume", 0, 100, 100, 5, function(v)
            if _G.MonodyMusic then _G.MonodyMusic.SetVolume(v / 100) end
        end)

        AddSlider(mCard1, "Pitch / Speed", 0.5, 2.0, 1.0, 0.1, function(v)
            if _G.MonodyMusic then _G.MonodyMusic.SetPitch(v) end
        end)

        AddToggle(mCard1, "Loop Track", "Repeats the current song automatically", true, function(v)
            if _G.MonodyMusic then _G.MonodyMusic.SetLooped(v) end
        end)

        -- Mute Game Audio Feature
        local isGameMuted = false
        local originalSoundVolumes = setmetatable({}, { __mode = "k" })
        local muteConns = {}

        AddToggle(mCard1, "Mute Game Audio", "Silences ambient game SFX so only your music plays", false, function(v)
            isGameMuted = v
            if v then
                local targets = { game:GetService("SoundService"), Workspace }
                local pGui = lp:FindFirstChildOfClass("PlayerGui")
                if pGui then table.insert(targets, pGui) end
                for _, container in ipairs(targets) do
                    for _, obj in ipairs(container:GetDescendants()) do
                        if obj:IsA("Sound") and obj ~= (_G.MonodyMusic and _G.MonodyMusic.Sound) and obj.Name ~= "MonodyBGM" then
                            if originalSoundVolumes[obj] == nil then
                                originalSoundVolumes[obj] = obj.Volume
                            end
                            obj.Volume = 0
                        end
                    end
                    local conn = Scope:Connect(container.DescendantAdded,function(obj)
                        if isGameMuted and obj:IsA("Sound") and obj ~= (_G.MonodyMusic and _G.MonodyMusic.Sound) and obj.Name ~= "MonodyBGM" then
                            task.defer(function()
                                if isGameMuted and obj and obj.Parent then
                                    if originalSoundVolumes[obj] == nil then
                                        originalSoundVolumes[obj] = obj.Volume
                                    end
                                    obj.Volume = 0
                                end
                            end)
                        end
                    end)
                    table.insert(muteConns, conn)
                end
                Notify("Music Player", "Game audio muted.")
            else
                for _, conn in ipairs(muteConns) do
                    pcall(function() conn:Disconnect() end)
                end
                table.clear(muteConns)
                for obj, vol in pairs(originalSoundVolumes) do
                    if obj and obj.Parent then
                        pcall(function() obj.Volume = vol end)
                    end
                end
                table.clear(originalSoundVolumes)
                Notify("Music Player", "Game audio restored.")
            end
        end)

        AddToggle(mCard1, "Show Top Music Bar", "Displays the audio player on the top header", true, function(v)
            if _G.MonodyMusic and _G.MonodyMusic.TopBarFrame then
                _G.MonodyMusic.TopBarFrame.Visible = v
            end
        end)
    
end
