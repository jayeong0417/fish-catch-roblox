--!nocheck
-- 레고 같은 재질: 플라스틱 + 윗면 스터드(뽈록뽈록) + 아랫면 홈.
-- 모델이나 폴더를 넣으면 안의 모든 파트에 적용한다.
-- 속성 NoLego = true 인 파트(물, 유리 등)는 건드리지 않는다.
-- 속성 Mat = "Sand" 처럼 재질 이름이 있으면 그 재질(모래, 나무, 바위...)을 쓴다 (자연스러운 맵 꾸미기).
local Lego = {}

function Lego.ApplyPart(p: BasePart)
	if p:GetAttribute("NoLego") then
		return
	end
	local mat = p:GetAttribute("Mat")
	local ok, material = pcall(function()
		return Enum.Material[mat]
	end)
	if mat and ok and material then
		p.Material = material
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		return
	end
	if p:IsA("SpawnLocation") or p:IsA("Part") or p:IsA("WedgePart") then
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Inlet
	elseif p:IsA("BasePart") then
		p.Material = Enum.Material.Plastic
	end
end

function Lego.Apply(root: Instance)
	if root:IsA("BasePart") then
		Lego.ApplyPart(root)
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			Lego.ApplyPart(d)
		end
	end
	return root
end

return Lego
