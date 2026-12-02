-- Shared destinations from the original Teleport catalog; no movement logic.
local data = {
            ["Sea 1"] = {
                ["WindMill"] = CFrame.new(979.79, 16.51, 1429.04),
                ["Marine"] = CFrame.new(-2566.42, 6.85, 2045.25),
                ["Middle Town"] = CFrame.new(-690.33, 15.09, 1582.23),
                ["Jungle"] = CFrame.new(-1612.79, 36.85, 149.12),
                ["Pirate Village"] = CFrame.new(-1181.30, 4.75, 3803.54),
                ["Desert"] = CFrame.new(894.48, 6.43, 4392.43),
                ["Snow Island"] = CFrame.new(1347.80, 104.66, -1319.73),
                ["MarineFord"] = CFrame.new(-4914.82, 50.96, 4281.02),
                ["Colosseum"] = CFrame.new(-1427.62, 7.28, -2792.77),
                ["Sky 1"] = CFrame.new(-4922.39, 717.70, -2622.35),
                ["Sky 2"] = CFrame.new(-4607.82, 872.54, -1667.55),
                ["Sky 3"] = CFrame.new(-7894.61, 5547.14, -380.29),
                ["Prison"] = CFrame.new(4875.33, 5.65, 734.85),
                ["Magma Village"] = CFrame.new(-5234.07, 8.59, 8467.06),
                ["Underwater"] = CFrame.new(61163.85, 11.67, 1819.78),
                ["Fountain City"] = CFrame.new(5127.12, 59.50, 4105.44),
                ["Shank Room"] = CFrame.new(-1442.16, 29.87, -28.35),
                ["Mob Island"] = CFrame.new(-2850.20, 7.39, 5354.99)
            },
            ["Sea 2"] = {
                ["The Cafe"] = CFrame.new(-380.47, 77.22, 255.82),
                ["First Spot"] = CFrame.new(-11.31, 29.27, 2771.52),
                ["Dark Area"] = CFrame.new(3780.03, 22.65, -3498.58),
                ["Flamingo Mansion"] = CFrame.new(-435.39, 332.21, 597.57),
                ["Flamingo Room"] = CFrame.new(2284.91, 15.15, 905.48),
                ["Green Zone"] = CFrame.new(-2448.53, 73.01, -3210.63),
                ["Factory"] = CFrame.new(424.12, 211.16, -429.45),
                ["Colosseum"] = CFrame.new(-1503.62, 219.79, 1369.31),
                ["Zombie Island"] = CFrame.new(-5622.03, 492.19, -781.78),
                ["Two Snow Mountain"] = CFrame.new(753.14, 408.23, -5274.61),
                ["Punk Hazard"] = CFrame.new(-6127.65, 15.95, -5040.28),
                ["Cursed Ship"] = CFrame.new(923.21, 125.05, 32852.83),
                ["Ice Castle"] = CFrame.new(6148.41, 294.38, -6741.11),
                ["Forgotten Island"] = CFrame.new(-3032.76, 237.78, -10175.69),
                ["Ussop Island"] = CFrame.new(4816.86, 8.45, 2863.81),
                ["Mini Sky"] = CFrame.new(-260.65, 49.32, -895.90)
            },
            ["Sea 3"] = {
                ["Mansion"] = CFrame.new(-12463.87, 374.91, -7523.77),
                ["Port Town"] = CFrame.new(-290.07, 6.72, 5343.55),
                ["Great Tree"] = CFrame.new(2281.54, 15.15, 905.48),
                ["Castle On The Sea"] = CFrame.new(-5085.23, 314.51, -3156.20),
                ["MiniSky"] = CFrame.new(-260.65, 49.32, -895.90),
                ["Hydra Island"] = CFrame.new(5749.34, 610.42, -267.78),
                ["Floating Turtle"] = CFrame.new(-13274.52, 531.82, -7579.22),
                ["Haunted Castle"] = CFrame.new(-9516.99, 142.13, 5534.54),
                ["Ice Cream"] = CFrame.new(-902.58, 65.81, -10965.78),
                ["Peanut"] = CFrame.new(-2010.46, 38.00, -10255.74),
                ["Cake"] = CFrame.new(-1914.85, 38.14, -12849.95),
                ["Cocoa"] = CFrame.new(169.11, 24.96, -12073.41),
                ["Candy"] = CFrame.new(-1149.28, 13.56, -14445.67),
                ["Tiki Outpost"] = CFrame.new(-16234.36, 9.38, 437.07),
                ["Dragon Dojo"] = CFrame.new(5832.83, 1277.24, 77.24)
            }
        }
local api={}
function api.List(sea)
 local names={};for name in pairs(data[sea]or{})do names[#names+1]=name end;table.sort(names);return names
end
function api.Get(sea,name)return data[sea]and data[sea][name]end
return api
