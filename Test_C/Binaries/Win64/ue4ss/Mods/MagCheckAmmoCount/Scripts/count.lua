-- Elapsed seconds since the inspection HUD appeared. Release takes priority.
return function(elapsed, held, rounds, capacity, window)
    if not held or elapsed < 0 then return nil end
    assert(capacity > 0 and rounds >= 0 and rounds <= capacity)
    if window and rounds > 0 then
        local duration = 0.2 + math.sqrt(rounds / 30)
        elapsed = math.min(duration, elapsed * math.max(1, duration / window))
    end
    local delay = 0.2
    local finish = rounds == 0 and 0 or delay + math.sqrt(rounds / 30)
    if elapsed >= finish + 1 then return nil end
    local done = elapsed >= finish
    local counted = done and rounds or math.min(rounds, 30 * math.max(0, elapsed - delay)^2)
    local count = done and rounds or math.min(rounds - 1, math.floor(counted + 1e-9))
    return {
        text = (count > 0 or done)
            and string.format("%d/%d", count, capacity) or nil,
        color = done and "white" or "gray",
        baseFill = rounds / capacity,
        whiteFill = counted / capacity,
        done = done,
    }
end
