return function(helpers, log)
    local eventName = "sfx_wea_foley_general_fill_mag"
    local asset = "/Game/WwiseAudio/Events/Default_Work_Unit/SFX/Weapons/Firearms/Shared/Shared/Shared_Generic_Foley/"
        .. eventName .. "." .. eventName
    local akClass = "/Script/AkAudio.AkGameplayStatics"
    local eventClass = "/Script/AkAudio.AkAudioEvent"
    local function valid(obj)
        return obj and obj:IsValid()
    end

    local function signature(path)
        local fn = StaticFindObject(path)
        if not valid(fn) then return end
        local names = {}
        fn:ForEachProperty(function(prop)
            local name = prop:GetFName():ToString():lower():gsub("^in_", ""):gsub("_", "")
            if name ~= "returnvalue" then names[#names + 1] = name end
        end)
        return names
    end

    local function invoke(obj, method, params, names)
        local args = {}
        for i, name in ipairs(names) do
            local value = params[name]
            assert(value ~= nil, "unrecognized Wwise parameter " .. name)
            args[i] = value
        end
        return obj[method](obj, table.unpack(args, 1, #names))
    end

    local function hasPlayingId(names)
        for _, name in ipairs(names or {}) do
            if name == "playingid" then return true end
        end
        return false
    end

    local audio = {}
    function audio.start(widget)
        log("Preparing Immersive Mag audio")
        -- In co-op the first controller can belong to another player.
        local controller = valid(widget) and widget:GetOwningPlayer()
        if not valid(controller) then controller = helpers.GetPlayerController() end
        local pawn = valid(controller) and controller.Pawn
        assert(valid(pawn), "local pawn unavailable")
        local sound = StaticFindObject(asset)
        if not valid(sound) then
            log("Loading Immersive Mag sound")
            sound = LoadAsset(asset)
        end
        if not valid(sound) then sound = StaticFindObject(asset) end
        assert(valid(sound), "magazine-loading event unavailable")
        local statics = StaticFindObject("/Script/AkAudio.Default__AkGameplayStatics")
        assert(valid(statics), "Wwise library unavailable")
        local post = assert(signature(akClass .. ":PostEventAtLocation"), "Wwise playback unavailable")
        local stop = signature(eventClass .. ":ExecuteAction")
        local stopObject, stopMethod = sound, "ExecuteAction"
        if not hasPlayingId(stop) then
            stop = signature(akClass .. ":ExecuteActionOnEvent")
            stopObject, stopMethod = statics, "ExecuteActionOnEvent"
        end
        assert(hasPlayingId(stop), "per-instance Wwise stop unavailable")
        local args = {
            akevent = sound, eventname = "", worldcontextobject = pawn, actor = pawn,
            orientation = {Pitch=0, Yaw=0, Roll=0},
            actiontype = 0, transitionduration = 0, fadecurve = 4,
        }
        local function stopPlaying(id)
            if not id then return end
            assert(valid(sound) and valid(stopObject), "expired Wwise stop target")
            if stopMethod == "ExecuteActionOnEvent" then
                assert(valid(pawn), "expired Wwise actor")
            end
            args.playingid = id
            invoke(stopObject, stopMethod, args, stop)
        end
        return function(previousId)
            assert(valid(pawn), "expired playback pawn")
            assert(valid(sound) and valid(statics), "expired Wwise playback target")
            stopPlaying(previousId)
            args.location = pawn:K2_GetActorLocation()
            if not previousId then log("Playing Immersive Mag sound") end
            local id = invoke(statics, "PostEventAtLocation", args, post)
            assert(type(id) == "number" and id > 0, "Wwise returned no playing ID")
            if not previousId then log("Immersive Mag loading sound active") end
            return id
        end, stopPlaying
    end

    function audio.stop(state)
        if not state.playingId then return end
        local id = state.playingId
        state.playingId = nil
        local ok, err = pcall(state.stopSound, id)
        if not ok then log("Immersive Mag audio stop: " .. tostring(err)) end
    end

    function audio.tick(state, progress, elapsed)
        if not state.immersive or state.soundFailed then return end
        if progress.done then audio.stop(state); return end
        if not progress.text or progress.text == state.lastSoundCount then return end
        if elapsed < (state.nextSoundAt or 0) then return end
        state.lastSoundCount = progress.text
        state.nextSoundAt = elapsed + 0.13
        local ok, err = pcall(function()
            if not state.playSound then state.playSound, state.stopSound = audio.start(state.widget) end
            state.playingId = state.playSound(state.playingId)
        end)
        if not ok then
            state.soundFailed = true
            audio.stop(state)
            log("Immersive Mag audio unavailable: " .. tostring(err))
        end
    end
    return audio
end
