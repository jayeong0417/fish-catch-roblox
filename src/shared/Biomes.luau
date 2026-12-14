--!nocheck
-- 바이옴(깊이 구간)과 바이옴별 물고기 목록.
-- 미끼가 내려간 깊이(스터드 = m)로 바이옴이 정해지고, 그 바이옴의 물고기 중에서 등급 확률로 뽑는다.
-- 물고기 목록의 순서 = 등급 순서 (Rarities.luau 의 12등급)
local Mutations = require(script.Parent.Mutations)
local Rarities = require(script.Parent.Rarities)

local Biomes = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Wall: 구멍 벽 색, Decor: 벽 장식 색들, Glow: 장식이 빛나는지, Tint: 그 깊이에서 화면 색
-- 바이옴 16개 (0 ~ 800m). 깊을수록 물고기가 비싸고, 모습도 그 바이옴답게 (FishModel 의 THEMES)
Biomes.List = {
	{
		Id = "Reef", Name = "산호초", Start = 0, End = 25,
		UiColor = rgb(240, 100, 130), Icon = "🪸",
		Wall = rgb(240, 215, 160), Decor = { rgb(255, 120, 140), rgb(255, 170, 60), rgb(180, 90, 220) }, Glow = false,
		Tint = rgb(200, 240, 255), IncomeBase = 1,
		Fish = {
			{ "흰동가리", rgb(255, 130, 30) }, { "파랑쥐치", rgb(60, 120, 255) }, { "노랑 나비고기", rgb(255, 225, 60) },
			{ "복어", rgb(220, 200, 140) }, { "해마", rgb(255, 170, 80) }, { "쏠배감펭", rgb(200, 80, 70) },
			{ "무지개 놀래기", rgb(120, 220, 200) }, { "산호 거북", rgb(90, 160, 90) }, { "진주 해마", rgb(245, 240, 255) },
			{ "황금 복어", rgb(255, 205, 40) }, { "산호 수호자", rgb(255, 100, 150) }, { "무지개 산호룡", rgb(255, 120, 255) },
		},
	},
	{
		Id = "Kelp", Name = "해초 숲", Start = 25, End = 55,
		UiColor = rgb(50, 160, 70), Icon = "🌿",
		Wall = rgb(70, 120, 70), Decor = { rgb(40, 160, 60), rgb(90, 190, 70), rgb(30, 110, 50) }, Glow = false,
		Tint = rgb(180, 240, 210), IncomeBase = 3,
		Fish = {
			{ "멸치", rgb(190, 200, 210) }, { "정어리", rgb(150, 170, 200) }, { "고등어", rgb(60, 110, 140) },
			{ "볼락", rgb(150, 90, 70) }, { "쥐노래미", rgb(130, 110, 60) }, { "문어", rgb(200, 90, 70) },
			{ "잎해룡", rgb(200, 190, 80) }, { "바다거북", rgb(70, 130, 70) }, { "에메랄드 장어", rgb(40, 220, 120) },
			{ "해초 대왕문어", rgb(60, 170, 80) }, { "해초 정령", rgb(150, 255, 150) }, { "녹색 바다용", rgb(30, 200, 90) },
		},
	},
	{
		Id = "Anemone", Name = "말미잘 정원", Start = 55, End = 85,
		UiColor = rgb(255, 130, 200), Icon = "🌺",
		Wall = rgb(250, 200, 220), Decor = { rgb(255, 110, 180), rgb(255, 200, 90), rgb(160, 110, 255) }, Glow = false,
		Tint = rgb(255, 220, 240), IncomeBase = 8,
		Fish = {
			{ "점박이 베도라치", rgb(250, 200, 120) }, { "분홍 자리돔", rgb(255, 130, 170) }, { "말미잘 흰동가리", rgb(255, 100, 60) },
			{ "보라 쥐치", rgb(150, 90, 230) }, { "줄무늬 복어", rgb(255, 235, 200) }, { "만다린피시", rgb(40, 160, 220) },
			{ "꽃 문어", rgb(255, 120, 150) }, { "레이스 가오리", rgb(255, 210, 230) }, { "분홍 해마", rgb(255, 150, 200) },
			{ "말미잘 거북", rgb(255, 170, 120) }, { "꽃잎 수호자", rgb(255, 90, 160) }, { "꽃의 해룡", rgb(255, 140, 220) },
		},
	},
	{
		Id = "Wreck", Name = "난파선", Start = 85, End = 120,
		UiColor = rgb(150, 100, 55), Icon = "⚓",
		Wall = rgb(110, 80, 55), Decor = { rgb(140, 95, 55), rgb(90, 60, 40), rgb(255, 200, 50) }, Glow = false,
		Tint = rgb(170, 210, 230), IncomeBase = 25,
		Fish = {
			{ "망둥이", rgb(150, 130, 100) }, { "놀래미", rgb(170, 120, 80) }, { "곰치", rgb(110, 100, 50) },
			{ "붕장어", rgb(120, 110, 90) }, { "참돔", rgb(240, 110, 110) }, { "해적 앵무고기", rgb(60, 200, 160) },
			{ "녹슨 갑옷고기", rgb(170, 90, 50) }, { "보물 상자 게", rgb(200, 150, 60) }, { "유령 해파리", rgb(220, 230, 255) },
			{ "황금 동전고기", rgb(255, 210, 50) }, { "해적선장 상어", rgb(70, 70, 90) }, { "저주받은 크라켄", rgb(90, 40, 110) },
		},
	},
	{
		Id = "Pearl", Name = "진주 조개밭", Start = 120, End = 160,
		UiColor = rgb(235, 215, 240), Icon = "🦪",
		Wall = rgb(235, 225, 235), Decor = { rgb(255, 245, 250), rgb(220, 200, 240), rgb(255, 220, 230) }, Glow = false,
		Tint = rgb(240, 230, 255), IncomeBase = 70,
		Fish = {
			{ "은빛 전어", rgb(210, 215, 230) }, { "진주 놀래기", rgb(240, 220, 235) }, { "조개 게", rgb(220, 180, 170) },
			{ "진주 복어", rgb(250, 240, 245) }, { "자개 가오리", rgb(190, 220, 230) }, { "흑진주 문어", rgb(60, 55, 75) },
			{ "진주빛 해마", rgb(255, 230, 245) }, { "백진주 거북", rgb(245, 240, 235) }, { "인어 장어", rgb(140, 220, 230) },
			{ "진주 상어", rgb(230, 225, 240) }, { "진주 여왕 고래", rgb(250, 235, 250) }, { "진주 해룡", rgb(255, 220, 255) },
		},
	},
	{
		Id = "Ice", Name = "얼음 바다", Start = 160, End = 205,
		UiColor = rgb(110, 195, 240), Icon = "❄️",
		Wall = rgb(210, 235, 250), Decor = { rgb(170, 220, 255), rgb(255, 255, 255), rgb(120, 190, 240) }, Glow = false,
		Tint = rgb(190, 225, 255), IncomeBase = 200,
		Fish = {
			{ "빙어", rgb(210, 225, 235) }, { "명태", rgb(140, 140, 120) }, { "대구", rgb(150, 140, 110) },
			{ "연어", rgb(240, 130, 100) }, { "대게", rgb(220, 90, 60) }, { "얼음 문어", rgb(170, 220, 255) },
			{ "일각고래", rgb(200, 205, 215) }, { "서리 상어", rgb(160, 200, 230) }, { "수정 해파리", rgb(190, 240, 255) },
			{ "오로라 범고래", rgb(40, 40, 60) }, { "눈꽃 고래", rgb(240, 250, 255) }, { "빙하 리바이어던", rgb(100, 180, 255) },
		},
	},
	{
		Id = "Glow", Name = "해파리 동굴", Start = 205, End = 250,
		UiColor = rgb(150, 80, 220), Icon = "🪼",
		Wall = rgb(50, 40, 90), Decor = { rgb(90, 255, 230), rgb(255, 90, 230), rgb(140, 120, 255) }, Glow = true,
		Tint = rgb(190, 170, 255), IncomeBase = 600,
		Fish = {
			{ "반딧불 망둑", rgb(200, 255, 120) }, { "야광 멸치", rgb(150, 255, 230) }, { "보름달 해파리", rgb(255, 240, 180) },
			{ "전기뱀장어", rgb(230, 230, 80) }, { "형광 문어", rgb(255, 100, 220) }, { "네온 오징어", rgb(90, 200, 255) },
			{ "빛 가오리", rgb(170, 140, 255) }, { "별빛 해마", rgb(255, 255, 160) }, { "오로라 해파리", rgb(120, 255, 200) },
			{ "번개 장어왕", rgb(255, 240, 60) }, { "빛의 정령고기", rgb(255, 255, 255) }, { "은하 해파리", rgb(120, 80, 255) },
		},
	},
	{
		Id = "Crystal", Name = "수정 동굴", Start = 250, End = 300,
		UiColor = rgb(120, 230, 255), Icon = "💎",
		Wall = rgb(70, 80, 120), Decor = { rgb(150, 240, 255), rgb(220, 150, 255), rgb(255, 255, 255) }, Glow = true,
		Tint = rgb(200, 240, 255), IncomeBase = 1800,
		Fish = {
			{ "유리 망둑", rgb(200, 240, 255) }, { "석영 빙어", rgb(230, 230, 255) }, { "프리즘 복어", rgb(180, 220, 255) },
			{ "수정 게", rgb(170, 230, 250) }, { "자수정 장어", rgb(170, 110, 255) }, { "프리즘 해파리", rgb(200, 255, 255) },
			{ "수정 가오리", rgb(140, 220, 255) }, { "보석 문어", rgb(255, 120, 200) }, { "다이아 상어", rgb(210, 250, 255) },
			{ "수정 정령", rgb(190, 255, 255) }, { "프리즘 고래", rgb(160, 200, 255) }, { "수정 해룡", rgb(120, 240, 255) },
		},
	},
	{
		Id = "Abyss", Name = "심해", Start = 300, End = 350,
		UiColor = rgb(35, 55, 115), Icon = "🌑",
		Wall = rgb(25, 30, 50), Decor = { rgb(40, 50, 80), rgb(80, 255, 255), rgb(255, 255, 120) }, Glow = true,
		Tint = rgb(130, 150, 210), IncomeBase = 5000,
		Fish = {
			{ "초롱아귀", rgb(70, 60, 60) }, { "심해 샛멸", rgb(200, 50, 50) }, { "물방울고기", rgb(240, 170, 180) },
			{ "산갈치", rgb(220, 225, 235) }, { "대왕오징어", rgb(190, 70, 60) }, { "실러캔스", rgb(60, 80, 120) },
			{ "귀신고기", rgb(50, 50, 60) }, { "그림자 상어", rgb(30, 30, 45) }, { "유령 가오리", rgb(200, 210, 240) },
			{ "심연의 눈", rgb(255, 60, 60) }, { "심해 왕아귀", rgb(90, 40, 120) }, { "어둠의 리바이어던", rgb(20, 20, 40) },
		},
	},
	{
		Id = "Vent", Name = "열수구", Start = 350, End = 400,
		UiColor = rgb(200, 170, 40), Icon = "♨️",
		Wall = rgb(55, 50, 45), Decor = { rgb(230, 200, 60), rgb(90, 85, 80), rgb(255, 140, 40) }, Glow = true,
		Tint = rgb(230, 220, 170), IncomeBase = 15000,
		Fish = {
			{ "열수구 망둥이", rgb(120, 110, 100) }, { "유황 게", rgb(230, 200, 60) }, { "관벌레 장어", rgb(230, 60, 60) },
			{ "검댕 복어", rgb(60, 55, 55) }, { "끓는 문어", rgb(255, 120, 70) }, { "열수 가오리", rgb(160, 140, 110) },
			{ "유황 상어", rgb(200, 190, 80) }, { "증기 거북", rgb(150, 150, 150) }, { "연기 해파리", rgb(190, 190, 200) },
			{ "열수 아귀", rgb(110, 70, 40) }, { "검은 연기 고래", rgb(45, 40, 40) }, { "열수 리바이어던", rgb(240, 180, 40) },
		},
	},
	{
		Id = "Lava", Name = "용암 해구", Start = 400, End = 455,
		UiColor = rgb(225, 75, 25), Icon = "🌋",
		Wall = rgb(60, 35, 30), Decor = { rgb(255, 110, 20), rgb(255, 60, 20), rgb(40, 30, 30) }, Glow = true,
		Tint = rgb(255, 190, 160), IncomeBase = 45000,
		Fish = {
			{ "화산 망둑", rgb(255, 120, 60) }, { "숯불 게", rgb(80, 40, 30) }, { "용암 장어", rgb(255, 90, 20) },
			{ "마그마 복어", rgb(230, 70, 30) }, { "불꽃 가오리", rgb(255, 150, 40) }, { "화염 상어", rgb(220, 50, 20) },
			{ "흑요석 거북", rgb(40, 30, 45) }, { "용암 문어", rgb(255, 80, 40) }, { "불사조 물고기", rgb(255, 180, 40) },
			{ "마그마 고래", rgb(150, 40, 20) }, { "화염 바다뱀", rgb(255, 60, 0) }, { "용암 해룡", rgb(200, 20, 10) },
		},
	},
	{
		Id = "Bone", Name = "고래 무덤", Start = 455, End = 510,
		UiColor = rgb(200, 205, 190), Icon = "💀",
		Wall = rgb(80, 85, 90), Decor = { rgb(235, 230, 215), rgb(150, 255, 230), rgb(60, 65, 70) }, Glow = true,
		Tint = rgb(200, 230, 225), IncomeBase = 130000,
		Fish = {
			{ "뼈 망둑", rgb(230, 225, 210) }, { "갈비뼈 게", rgb(220, 215, 200) }, { "해골 복어", rgb(235, 230, 220) },
			{ "뼈 장어", rgb(210, 205, 190) }, { "유령 문어", rgb(170, 255, 230) }, { "해골 가오리", rgb(200, 200, 190) },
			{ "뼈 상어", rgb(225, 220, 205) }, { "망령 거북", rgb(150, 230, 220) }, { "영혼 해파리", rgb(160, 255, 240) },
			{ "해골 아귀", rgb(200, 195, 180) }, { "유령 고래", rgb(170, 240, 235) }, { "해골 해룡", rgb(240, 235, 220) },
		},
	},
	{
		Id = "Ruins", Name = "잃어버린 도시", Start = 510, End = 570,
		UiColor = rgb(215, 170, 50), Icon = "🏛️",
		Wall = rgb(225, 220, 205), Decor = { rgb(255, 210, 60), rgb(130, 230, 255), rgb(245, 245, 235) }, Glow = true,
		Tint = rgb(255, 245, 210), IncomeBase = 400000,
		Fish = {
			{ "수정 망둑", rgb(170, 240, 255) }, { "대리석 도미", rgb(235, 230, 220) }, { "기둥 장어", rgb(200, 190, 170) },
			{ "황금 가면고기", rgb(255, 205, 40) }, { "왕관 해마", rgb(255, 220, 90) }, { "신전 거북", rgb(220, 210, 180) },
			{ "수정 상어", rgb(150, 230, 255) }, { "삼지창 황새치", rgb(255, 200, 80) }, { "고대 수호 가오리", rgb(120, 200, 190) },
			{ "별의 고래", rgb(60, 60, 160) }, { "바다 왕의 용", rgb(90, 220, 255) }, { "무한 리바이어던", rgb(255, 255, 255) },
		},
	},
	{
		Id = "Storm", Name = "번개 해구", Start = 570, End = 640,
		UiColor = rgb(255, 225, 40), Icon = "⚡",
		Wall = rgb(30, 35, 70), Decor = { rgb(255, 240, 80), rgb(120, 200, 255), rgb(60, 70, 130) }, Glow = true,
		Tint = rgb(200, 210, 255), IncomeBase = 1200000,
		Fish = {
			{ "번개 멸치", rgb(255, 240, 120) }, { "천둥 게", rgb(70, 80, 140) }, { "전기 복어", rgb(255, 230, 60) },
			{ "폭풍 장어", rgb(90, 160, 255) }, { "번개 가오리", rgb(255, 245, 140) }, { "벼락 문어", rgb(120, 120, 255) },
			{ "폭풍 상어", rgb(50, 60, 110) }, { "천둥 거북", rgb(80, 90, 150) }, { "번개 해파리", rgb(200, 240, 255) },
			{ "폭풍 고래", rgb(40, 50, 100) }, { "뇌신 크라켄", rgb(255, 220, 40) }, { "폭풍 리바이어던", rgb(70, 130, 255) },
		},
	},
	{
		Id = "Void", Name = "공허의 틈", Start = 640, End = 715,
		UiColor = rgb(120, 40, 200), Icon = "🕳️",
		Wall = rgb(15, 10, 25), Decor = { rgb(170, 60, 255), rgb(40, 20, 60), rgb(255, 80, 220) }, Glow = true,
		Tint = rgb(170, 140, 210), IncomeBase = 3500000,
		Fish = {
			{ "공허 망둑", rgb(60, 30, 90) }, { "그림자 게", rgb(40, 30, 60) }, { "어둠 복어", rgb(50, 20, 70) },
			{ "공허 장어", rgb(90, 40, 160) }, { "틈새 가오리", rgb(70, 30, 120) }, { "공허 문어", rgb(110, 40, 180) },
			{ "차원 상어", rgb(30, 20, 50) }, { "공허 해파리", rgb(150, 70, 255) }, { "그림자 아귀", rgb(35, 25, 50) },
			{ "공허의 눈", rgb(200, 60, 255) }, { "차원 고래", rgb(60, 20, 110) }, { "공허 리바이어던", rgb(20, 10, 35) },
		},
	},
	{
		Id = "Cosmic", Name = "우주 심연", Start = 715, End = 800,
		UiColor = rgb(80, 60, 220), Icon = "🌌",
		Wall = rgb(10, 10, 30), Decor = { rgb(255, 255, 255), rgb(120, 100, 255), rgb(255, 120, 220) }, Glow = true,
		Tint = rgb(170, 160, 255), IncomeBase = 10000000,
		Fish = {
			{ "별똥 멸치", rgb(240, 240, 255) }, { "성운 게", rgb(150, 90, 220) }, { "행성 복어", rgb(255, 170, 90) },
			{ "혜성 장어", rgb(140, 210, 255) }, { "은하 가오리", rgb(90, 70, 200) }, { "블랙홀 문어", rgb(30, 20, 50) },
			{ "초신성 상어", rgb(255, 140, 80) }, { "별자리 거북", rgb(60, 70, 150) }, { "성운 해파리", rgb(255, 130, 230) },
			{ "우주 고래", rgb(40, 40, 120) }, { "별의 해룡", rgb(255, 230, 150) }, { "창세의 리바이어던", rgb(255, 255, 255) },
		},
	},
}

Biomes.MaxDepth = Biomes.List[#Biomes.List].End

-- 이름으로 모양 정하기 (FishModel 에서 사용)
local KIND_OVERRIDE = {
	["심연의 눈"] = "eye",
	["불사조 물고기"] = "phoenix",
	["해초 정령"] = "spirit",
	["빛의 정령고기"] = "spirit",
	["산호 수호자"] = "guardian",
	["녹슨 갑옷고기"] = "guardian",
	["물방울고기"] = "puffer",
	["곰치"] = "eel",
	["귀신고기"] = "angler",
	["오로라 범고래"] = "whale",
	["공허의 눈"] = "eye",
	["수정 정령"] = "spirit",
	["꽃잎 수호자"] = "guardian",
	["황금 가면고기"] = "guardian",
}
local function kindOf(name: string): string
	if KIND_OVERRIDE[name] then
		return KIND_OVERRIDE[name]
	end
	local function has(word)
		return string.find(name, word, 1, true) ~= nil
	end
	if has("리바이어던") then
		return "leviathan"
	elseif has("크라켄") or has("대왕문어") or has("대왕오징어") then
		return "kraken"
	elseif has("해파리") then
		return "jelly"
	elseif has("문어") or has("오징어") then
		return "octo"
	elseif has("거북") then
		return "turtle"
	elseif has("가오리") then
		return "ray"
	elseif has("상어") then
		return "shark"
	elseif has("고래") then
		return "whale"
	elseif has("아귀") then
		return "angler"
	elseif has("황새치") then
		return "swordfish"
	elseif has("복어") then
		return "puffer"
	elseif has("해마") then
		return "seahorse"
	elseif string.sub(name, -3) == "게" then
		return "crab"
	elseif has("해룡") or has("룡") or has("용") then
		return "dragon"
	elseif has("장어") or has("갈치") or has("바다뱀") then
		return "eel"
	end
	return "fish"
end

-- 큰 몸집 종류
local BIG = { whale = 1.7, leviathan = 1.6, kraken = 1.6, dragon = 1.4, shark = 1.3, angler = 1.1 }

-- 물고기 전체 목록 만들기
Biomes.FishById = {} -- [fishId] = fish
Biomes.FishList = {}

for biomeIndex, biome in Biomes.List do
	biome.Index = biomeIndex
	biome.FishIds = {}
	for rarityIndex, entry in biome.Fish do
		local rarity = Rarities.List[rarityIndex]
		local id = biome.Id .. "_" .. rarityIndex
		local name = entry[1]
		local kind = kindOf(name)
		local fish = {
			Id = id,
			Name = name,
			Color = entry[2],
			Kind = kind,
			Biome = biomeIndex,
			BiomeId = biome.Id,
			BiomeName = biome.Name,
			Rarity = rarityIndex,
			Income = math.max(1, math.floor(biome.IncomeBase * rarity.Income + 0.5)),
			-- 깊은 곳, 좋은 등급일수록 크다
			Scale = (1 + (rarityIndex - 1) * 0.09 + (biomeIndex - 1) * 0.065) * (BIG[kind] or 1),
		}
		Biomes.FishById[id] = fish
		table.insert(Biomes.FishList, fish)
		biome.FishIds[rarityIndex] = id
	end
end

-- 특성 붙은 물고기 ("Reef_3@Gold", "Reef_3@Huge", "Reef_3@Gold@Huge") 는
-- 원래 물고기를 복사해서 이름 앞에 특성, 색, 크기, 수입을 바꾼 것
local mutated = {}
function Biomes.GetFish(id: string)
	local fish = Biomes.FishById[id]
	if fish or typeof(id) ~= "string" then
		return fish
	end
	if mutated[id] then
		return mutated[id]
	end
	local parts = string.split(id, "@")
	local base = Biomes.FishById[parts[1]]
	if not base then
		return nil
	end
	local color, size
	for i = 2, #parts do
		local m = Mutations.ById[parts[i]]
		if m and m.Group == "Color" then
			color = m
		elseif m and m.Group == "Size" then
			size = m
		end
	end
	if not color and not size then
		return base
	end
	local copy = table.clone(base)
	copy.Id = id
	copy.BaseId = base.Id
	copy.BaseName = base.Name
	local mult = 1
	local prefix = ""
	if size then
		copy.Size = size.Id
		copy.Scale = base.Scale * size.Scale
		mult *= size.Mult
		prefix = size.Prefix .. " "
	end
	if color then
		copy.Mutation = color.Id
		copy.Color = color.Color
		mult *= color.Mult
		prefix ..= color.Prefix .. " "
	end
	copy.Name = prefix .. base.Name
	copy.Income = math.floor(base.Income * mult + 0.5)
	mutated[id] = copy
	return copy
end

-- 특성을 붙인 id 만들기 (색 특성, 크기 특성 둘 다 없어도 됨)
function Biomes.MutatedId(baseId: string, color, size): string
	local id = baseId
	if color then
		id ..= "@" .. color.Id
	end
	if size then
		id ..= "@" .. size.Id
	end
	return id
end

function Biomes.ForDepth(depth: number)
	for _, biome in Biomes.List do
		if depth < biome.End then
			return biome
		end
	end
	return Biomes.List[#Biomes.List]
end

-- 바이옴 안에서 행운에 따라 물고기 하나 뽑기
function Biomes.Roll(biome, luck: number, rng: Random)
	local rarityIndex = Rarities.Roll(luck, rng)
	return Biomes.FishById[biome.FishIds[rarityIndex]]
end

return Biomes
