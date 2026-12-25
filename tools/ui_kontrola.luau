-- Mericka citelnosti UI. Spousti se v Play na klientovi (execute_luau, Client) nad tim, co je prave na obrazovce.
-- Hlasi: maly kontrast textu proti podkladu, pismo pod 11 px, text, ktery se nevejde, a nevykreslenou ikonu.
-- Vystup: "textu N, problemu M" a radek ke kazdemu problemu.
local gui = game.Players.LocalPlayer.PlayerGui
local function slozka(v) return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4 end
local function lum(c) return 0.2126 * slozka(c.R) + 0.7152 * slozka(c.G) + 0.0722 * slozka(c.B) end
local function kontrast(a, b)
	local x, y = lum(a), lum(b)
	return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05)
end
local function videt(p)
	while p and p ~= gui do
		if p:IsA("GuiObject") and not p.Visible then return false end
		if p:IsA("LayerCollector") and not p.Enabled then return false end
		p = p.Parent
	end
	return true
end
local function podklad(t)
	local p = t
	while p and p:IsA("GuiObject") do
		-- Novy vzhled (client/Desky): barvu desky rika atribut, text s obrysem je citelny vsude
		local deska = p:GetAttribute("Podklad")
		if deska then
			return if t:FindFirstChildOfClass("UIStroke") then nil else deska
		end
		if p.BackgroundTransparency < 0.6 then
			local g = p:FindFirstChildOfClass("UIGradient")
			if g and g.Name ~= "Lip" then -- Lip je jen tmavsi spodni hrana tlacitka
				local k = g.Color.Keypoints
				local u = math.clamp((t.AbsolutePosition.Y + t.AbsoluteSize.Y / 2 - p.AbsolutePosition.Y) / math.max(p.AbsoluteSize.Y, 1), 0, 1)
				local b, z = k[1].Value:Lerp(k[#k].Value, u), p.BackgroundColor3
				return Color3.new(b.R * z.R, b.G * z.G, b.B * z.B)
			end
			return p.BackgroundColor3
		end
		p = p.Parent
	end
	return nil
end
local textu, problemy = 0, {}
local BILE = { Krizek = true, Otocit = true, Vlevo = true, Vpravo = true, Presun = true, Potvrdit = true }
local plocha = workspace.CurrentCamera.ViewportSize
for _, t in gui:GetDescendants() do
	if (t:IsA("TextLabel") or t:IsA("TextButton")) and t.Text ~= "" and t.TextTransparency < 0.5 and t.AbsoluteSize.X > 1 and videt(t) then
		local a, v = t.AbsolutePosition, t.AbsoluteSize
		if a.X < plocha.X and a.Y < plocha.Y and a.X + v.X > 0 and a.Y + v.Y > 0 then
			textu += 1
			local jmeno = string.gsub(t:GetFullName(), "^.-PlayerGui%.", "") .. ` "{string.sub(t.Text, 1, 28)}"`
			local pod = podklad(t)
			local px = t.TextBounds.Y / math.max(1, select(2, string.gsub(t.Text, "\n", "")) + 1)
			if pod then
				local k = kontrast(t.TextColor3, pod)
				if k < (if t.TextSize >= 18 or t.TextScaled then 3 else 4.5) - 0.05 then
					table.insert(problemy, string.format("kontrast %.1f  %s", k, jmeno))
				end
			elseif not t:FindFirstChildOfClass("UIStroke") and t.TextStrokeTransparency > 0.6 then
				table.insert(problemy, "nad svetem bez obrysu  " .. jmeno)
			end
			if px < 13 and not t:FindFirstAncestorOfClass("BillboardGui") then
				table.insert(problemy, string.format("male pismo, radek %.0f px  %s", px, jmeno))
			end
			local deska = t.Parent
			while deska and deska:IsA("GuiObject") and deska.BackgroundTransparency >= 0.6 do
				deska = deska.Parent
			end
			if deska and deska:IsA("GuiObject") and (t.AutomaticSize ~= Enum.AutomaticSize.None) and (a.X < deska.AbsolutePosition.X - 1 or a.X + v.X > deska.AbsolutePosition.X + deska.AbsoluteSize.X + 1) then
				table.insert(problemy, "precniva z tlacitka  " .. jmeno)
			end
			if not t.TextFits and not t.TextScaled then
				table.insert(problemy, "nevejde se  " .. jmeno)
			end
		end
	elseif t:IsA("ImageLabel") and t.Name == "Obrazek" then
		if t.Image == "rbxassetid://0" then
			problemy.atlas = true
		end
		-- Bile znaky (IkonyAtlas.BILE) musi byt videt i na svetlem tlacitku
		local klic = t.Parent and t.Parent:GetAttribute("Icon")
		if BILE[klic] and videt(t) then
			local pod = podklad(t)
			local k = if pod then kontrast(t.ImageColor3, pod) else 21
			if k < 2.95 then
				table.insert(problemy, string.format("znak neni videt %.1f  %s  %s", k, klic, (string.gsub(t.Parent:GetFullName(), "^.-PlayerGui%.", ""))))
			end
		end
	end
end
if problemy.atlas then table.insert(problemy, "ikony: v IkonyAtlas chybi cislo nahraneho obrazku") end
return `textu {textu}, problemu {#problemy}\n` .. table.concat(problemy, "\n")
