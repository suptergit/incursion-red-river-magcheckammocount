local frame = dofile("Scripts/count.lua")
for _, cap in ipairs({15,30,150}) do
    for n = 0, cap do
        local finish = n == 0 and 0 or 0.2 + math.sqrt(n/30)
        local prev = 0
        for i = 0, math.floor(finish*60) do
            local f = frame(i/60,true,n,cap)
            assert(f.baseFill == n/cap and f.whiteFill >= prev and f.whiteFill <= f.baseFill)
            prev = f.whiteFill
            assert(frame(i/60,false,n,cap) == nil)
        end
        local f = frame(finish,true,n,cap)
        assert(f.done and f.color == "white" and f.text == n.."/"..cap)
        assert(not frame(finish+1,true,n,cap))
    end
end
assert(frame(0.1,true,23,30).text == nil)
assert(frame(0.4,true,23,30).text == "1/30")
assert(frame(0.7,true,23,30).color == "gray")
print("OK")
