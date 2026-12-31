-- Luau | Bazuca para Animais v3.6.2 | PlaceId 105595312059255 (arquivo único)
if not game:IsLoaded() then game.Loaded:Wait() end
local CFG = {
	tecla = "RightShift",
	espLigado = false, espRaridade = true, espArea = true, espDistancia = true,
	espSoAcessiveis = true, espTracer = false, espCompacto = true, espMeusPets = false,
	espUnicos = false, espAlcanceMax = 2500, espMaxItens = 40, espMaxHighlight = 15, espEspecies = {}, espOrdem = "Distância", cfgVersao = 4, secoesFechadas = {}, areaNomes = {}, capPularAnim = false, arcoPreferido = "", capFallbackQualquer = true, usarMarcador = true,
	webhookUrl = "", webhookAtivo = true, webhookMin = 20, webhookErros = true,
	capLigado = false, capDelayExtra = 0.3, capMargemPredicao = 0.4, capEvitarSaida = true,
	capAlcanceMax = 6000, capEspecies = {}, capRetryHunt = true, capIgnorarLimite = false,
	capPrioridade = "Raridade", capLimite = 0, capAreaMin = 1, capAreaMax = 99,
	cicloHibrido = false, capSoFaltantes = false, capMaxPorEspecie = 0, capOrdemEspecie = {},
	treinoPararNaArea = false,
	antiAfk = true, avisarEspecie = false, pausarAoMover = false, pausaMoverSeg = 4,
	recompensaAuto = false, hopSemAlvo = false, hopMinutos = 3,
	pararMutacao = false, pararTamanho = false, voar = false, voarVel = 70, atravessar = false, velWalk = 16,
	metaCoins = "off", metaRange = "off", revezar = false, minCaca = 10, minTreino = 10,
	esconderPlayers = false, semNeblina = false, voltarSozinho = true, comprarArco = false,
	cacaAuto = true, cacaModo = "Andar", cacaTimeout = 20,
	cacaPonto = { x = -3.7415547370910646, y = 3, z = 2.9000000953674318 }, -- ponto de caça (depois da linha)
	espAreaMin = 1, espAreaMax = 99, espDestacarProximo = true,
	qolAutoArco = false, qolNotificar = true, qolAutoSalvar = true,
	treinoDedo = true, dedoAtraso = 0.3, treinoAuto = false, treinoModo = "Teleporte", treinoVoltarApos = 5, treinoRaio = 5, treinoUpgrade = false, treinoUpgIntervalo = 4,
	treinoOffset = { x = 0, y = -0.08, z = -7.756 },
	tema = "Ametista", ultimaAba = "Início", uiEscala = 0, uiAlpha = 0.06, uiRgb = false, uiMini = false, panelW = 520, panelH = 330, posX = -1, posY = -1,
	perf = false, fpsLimit = 0, rangeManual = 0, limiteZManual = 0, timeout = 8,
	raridadesEsp = {}, raridadesCap = {},
}
local ARQUIVO_CFG = "BazucaConfig.json"
local function copiaProfunda(t)
	local c = {}
	for k, v in pairs(t) do c[k] = (type(v) == "table") and copiaProfunda(v) or v end
	return c
end
local CFG_PADRAO = copiaProfunda(CFG)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local lp = Players.LocalPlayer
local playerGui = lp:WaitForChild("PlayerGui")
local env = shared
if type(getgenv) == "function" then
	local ok, v = pcall(getgenv)
	if ok and type(v) == "table" then env = v end
end
if type(env.BazucaAnimais) == "table" and type(env.BazucaAnimais.Fechar) == "function" then
	pcall(env.BazucaAnimais.Fechar)
end
local vivo = true
local conexoes = {}
local function conectar(sinal, fn)
	local c = sinal:Connect(fn)
	conexoes[#conexoes + 1] = c
	return c
end
local UI = { log = function() end, toast = function() end, retema = function() end }
local logLinhas = {}
local ultimaMsg = {}
local enviarErroWebhook -- definido no módulo Discord (mais abaixo)
local function registrarNotificacao(msg, tipo)
	local chave, agora = tostring(msg), os.clock()
	if ultimaMsg[chave] and agora - ultimaMsg[chave] < 6 then return end -- anti-spam: mesma mensagem em <6 s é ignorada
	ultimaMsg[chave] = agora
	local linha = os.date("%H:%M:%S") .. " " .. tostring(msg)
	logLinhas[#logLinhas + 1] = linha
	if #logLinhas > 20 then table.remove(logLinhas, 1) end
	pcall(UI.log, linha, tipo)
	if tipo then pcall(UI.toast, tostring(msg), tipo) end
	if enviarErroWebhook and (tipo == "erro" or string.sub(tostring(msg), 1, 4) == "Erro") then pcall(enviarErroWebhook, tostring(msg)) end
end
local wh = { ev = {}, inicio = os.clock(), proximo = 0, fila = {}, errosVistos = {}, errosRecentes = {}, ultimaCaptura = nil }
local function evento(nome) wh.ev[nome] = (wh.ev[nome] or 0) + 1 end
local SUFIXOS_ABREV = { { 1e33, "Dc" }, { 1e30, "No" }, { 1e27, "Oc" }, { 1e24, "Sp" }, { 1e21, "Sx" }, { 1e18, "Qi" }, { 1e15, "Qa" },
	{ 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
local function abreviar(n)
	n = tonumber(n) or 0
	local a = math.abs(n)
	for _, s in ipairs(SUFIXOS_ABREV) do
		if a >= s[1] then return string.format("%.2f%s", n / s[1], s[2]) end
	end
	return tostring(math.floor(n + 0.5))
end
local function salvarConfig()
	if type(writefile) ~= "function" then return end
	pcall(function() writefile(ARQUIVO_CFG, HttpService:JSONEncode(CFG)) end)
end
local salvarAgendado = false
local function agendarSalvar()
	if not CFG.qolAutoSalvar or salvarAgendado then return end
	salvarAgendado = true
	task.delay(1.5, function()
		salvarAgendado = false
		salvarConfig()
	end)
end
local function carregarConfig()
	if type(isfile) ~= "function" or type(readfile) ~= "function" then return end
	pcall(function()
		if not isfile(ARQUIVO_CFG) then return end
		local salvo = HttpService:JSONDecode(readfile(ARQUIVO_CFG))
		if type(salvo) ~= "table" then return end
		local versaoSalva = tonumber(salvo.cfgVersao) or 0
		for k, v in pairs(salvo) do
			if CFG[k] ~= nil and type(CFG[k]) == type(v) then
				if type(v) == "table" then
					for kk, vv in pairs(v) do CFG[k][kk] = vv end
				else
					CFG[k] = v
				end
			end
		end
		if versaoSalva < 3 then -- barreira/range passam a ser automáticos; ajustes manuais antigos saem de cena
			CFG.espSoAcessiveis, CFG.capIgnorarLimite, CFG.capEvitarSaida = true, false, true
			CFG.rangeManual, CFG.limiteZManual, CFG.capMargemPredicao = 0, 0, 0.4
			CFG.cfgVersao = 3
		end
		if versaoSalva < 4 then -- áreas: só a mínima fica visível; o máximo deixa de limitar
			CFG.capAreaMax, CFG.espAreaMax = 99, 99
			CFG.cfgVersao = 4
		end
		if versaoSalva < 2 then -- limites antigos (12 marcações) escondiam a maioria dos alvos
			CFG.espMaxItens = math.max(CFG.espMaxItens, 40)
			CFG.espMaxHighlight = math.max(CFG.espMaxHighlight, 15)
			CFG.cfgVersao = 2
		end
	end)
end
local Archery, Request, NoticeRE, StateRE
local function resolverRemotes()
	Archery = ReplicatedStorage:WaitForChild("Archery", 15)
	if not Archery then return false end
	Request = Archery:WaitForChild("Request", 10)
	NoticeRE = Archery:WaitForChild("Notice", 10)
	StateRE = Archery:WaitForChild("State", 10)
	return Request ~= nil
end
local RARIDADES = {"Common","Uncommon","Rare","Epic","Legendary","Mythic","Secret","Exotic","Hidden","Unseen",
	"Elite","Royal","Imperial","Ascendant","Relic","Astral","Celestial","Primordial","Abyssal","Transcendent",
	"Eternal","Cosmic"}
local RAR_IDX = {}
for i, n in ipairs(RARIDADES) do RAR_IDX[n] = i end
local CORES = {
	Common = Color3.fromRGB(153,153,153), Uncommon = Color3.fromRGB(77,204,77), Rare = Color3.fromRGB(77,128,255),
	Epic = Color3.fromRGB(153,77,230), Legendary = Color3.fromRGB(255,153,26), Royal = Color3.fromRGB(255,217,51),
	Elite = Color3.fromRGB(230,51,51), Imperial = Color3.fromRGB(230,77,230), Unseen = Color3.fromRGB(210,180,60),
	Ascendant = Color3.fromRGB(235,235,245), Celestial = Color3.fromRGB(90,220,255), Eternal = Color3.fromRGB(140,230,110),
	Transcendent = Color3.fromRGB(190,170,255), Abyssal = Color3.fromRGB(170,20,30), Primordial = Color3.fromRGB(255,120,200),
	Exotic = Color3.fromRGB(255,110,170), Hidden = Color3.fromRGB(120,120,140), Astral = Color3.fromRGB(120,100,255),
	Relic = Color3.fromRGB(200,140,80), Cosmic = Color3.fromRGB(60,120,255),
	Mythic = Color3.fromRGB(255,70,110), Secret = Color3.fromRGB(110,255,230),
}
local function corRaridade(nome)
	if nome == "Primordial" then return Color3.fromHSV((os.clock() * 0.3) % 1, 0.9, 1) end
	return CORES[nome] or Color3.fromRGB(255,255,255)
end
for _, n in ipairs(RARIDADES) do
	if CFG.raridadesEsp[n] == nil then CFG.raridadesEsp[n] = true end
	if CFG.raridadesCap[n] == nil then CFG.raridadesCap[n] = true end
end
local LIMIARES = {0,50,2400,20000,160000,440000,1100000,2400000,4700000,8700000,20000000,42000000,
	79000000,140000000,223000000,331000000,477000000,665000000,900000000,1190000000}
local function areaDe(minRange)
	local area = 1
	for i, lim in ipairs(LIMIARES) do
		if minRange >= lim then area = i end
	end
	return area
end
local AREA_NOMES = { ["1:5"] = "African Savanna" }
local function nomeArea(mundo, area)
	local k = (mundo or 1) .. ":" .. area
	local n = (type(CFG.areaNomes) == "table" and CFG.areaNomes[k]) or AREA_NOMES[k]
	return n and ("Área " .. area .. " - " .. n) or ("Área " .. area)
end
local S = { coins = 0, range = nil, rangeLimitZ = nil, rangeLevel = nil, cd = 0, cdT = 0,
	inventory = {}, bowsOwned = {}, nAcessiveis = 0 }
local treino = { plot = nil, alvo = nil, custo = nil, nivel = nil, estado = "parado", foraDesde = nil, ocupado = false, ultimoUpg = 0,
	pendente = false, nivelAntes = nil, falhasUpg = 0, pausaUpg = 0, upgNotice = 0, upgFeitos = 0, avisoPlot = 0, avisoDist = 0 }
local trein = { hits = 0, windups = 0, ganhos = {}, period = nil, bowId = nil, shotId = nil, sessionId = nil }
local cap = { tiros = 0, acertos = 0, sessao = 0, historico = {}, ultimaAcao = "-", ocupado = false,
	bloq = {}, aiming = false, ultimoUid = nil, ultimoTiro = 0, falhas = 0, avisoAim = 0,
	estado = "parado", pausaAte = 0, avisoCaca = 0, proximo = nil, tProx = 0,
	placarMut = {}, placarSize = {}, placarRar = {} }
local movScriptAte = 0
local TAM_GRANDE = { large = true, big = true, huge = true, giant = true, titan = true, massive = true, colossal = true, mega = true, enormous = true, xl = true }
local function ehEspecial(mut)
	local s = string.lower(tostring(mut or ""))
	return s ~= "" and s ~= "?" and s ~= "normal" and s ~= "none" and s ~= "nil"
end
local function ehTamanhoGrande(sz)
	return TAM_GRANDE[string.lower(tostring(sz or ""))] == true
end
local qol = { baseCoins = nil, baseRange = nil, metaAvisou = false, fase = "caca", faseAte = 0, fogEnd = nil, arcoPausa = 0, arcoTrava = nil, arcoAviso = 0, velBase = {} }
local rangeAtual
local META_COINS = { off = 0, ["100K"] = 1e5, ["500K"] = 5e5, ["1M"] = 1e6, ["5M"] = 5e6, ["10M"] = 1e7, ["50M"] = 5e7 }
local META_RANGE = { off = 0, ["1K"] = 1e3, ["5K"] = 5e3, ["25K"] = 2.5e4, ["100K"] = 1e5, ["500K"] = 5e5 }
local function checarMeta()
	local coins = tonumber(S.coins)
	local rg = rangeAtual()
	if coins and coins > 0 and not qol.baseCoins then qol.baseCoins = coins end
	if rg > 0 and not qol.baseRange then qol.baseRange = rg end
	local mc = META_COINS[tostring(CFG.metaCoins)] or 0
	local mr = META_RANGE[tostring(CFG.metaRange)] or 0
	if mc <= 0 and mr <= 0 then qol.metaAvisou = false; return false end
	if qol.metaAvisou then return false end
	local motivo
	if mc > 0 and qol.baseCoins and coins and (coins - qol.baseCoins) >= mc then
		motivo = "coins +" .. abreviar(coins - qol.baseCoins)
	end
	if mr > 0 and qol.baseRange and (rg - qol.baseRange) >= mr then
		motivo = (motivo and (motivo .. " · ") or "") .. "range +" .. abreviar(rg - qol.baseRange)
	end
	if not motivo then return false end
	qol.metaAvisou = true
	CFG.capLigado, CFG.treinoAuto, CFG.revezar = false, false, false
	qol.faseAte = 0
	pcall(UI.retema)
	pcall(agendarSalvar)
	registrarNotificacao("Meta da sessão atingida (" .. motivo .. "). Caça e treino desligados.", "ok")
	return true
end
local gatilhoAnim -- definido mais adiante (pular animação de captura)
local barreira = { z = nil, obj = nil, invalido = false, ultimaBusca = 0, fonte = nil, avisou = false, rej = {} }
local function limiteCalculado(range)
	range = tonumber(range) or 0
	if range <= 0 then return nil end
	local k = 1
	for i, lim in ipairs(LIMIARES) do if range >= lim then k = i end end
	local prox = LIMIARES[k + 1]
	local largura = prox and (prox - LIMIARES[k]) or (LIMIARES[#LIMIARES] * 0.25)
	local p = math.clamp((range - LIMIARES[k]) / largura, 0, 1)
	return -47.25 - 170 * ((k - 1) + p)
end
local function mesclarEstado(t)
	if type(t) ~= "table" then return end
	local invAntes = type(S.inventory) == "table" and (function() local n = 0 for _ in pairs(S.inventory) do n = n + 1 end return n end)() or nil
	for k, v in pairs(t) do
		if k == "cooldownRemaining" then
			S.cd = tonumber(v) or 0
			S.cdT = os.clock()
		else
			S[k] = v
			if k == "range" then S.rangeFonte = "State" end
		end
	end
	if t.rangeLimitZ and S.range and not barreira.avisou then -- confere a fórmula (só vale para o mundo 1) com o valor do jogo
		local calc = limiteCalculado(S.range)
		if calc and math.abs(calc - t.rangeLimitZ) > 6 then
			barreira.avisou = true
			registrarNotificacao(string.format("Barreira: o jogo informou Z %.1f (a fórmula do mundo 1 daria %.1f). Usando o valor do jogo.", t.rangeLimitZ, calc))
		end
	end
	if type(t.nextArea) == "table" and t.nextArea.index and t.nextArea.name then -- aprende o nome da área
		if type(CFG.areaNomes) ~= "table" then CFG.areaNomes = {} end
		CFG.areaNomes[(S.mundoAtual or 1) .. ":" .. tostring(t.nextArea.index)] = tostring(t.nextArea.name)
	end
	if invAntes and type(t.inventory) == "table" then -- pet novo no inventário = captura (também as manuais)
		local n = 0
		for _ in pairs(t.inventory) do n = n + 1 end
		if n > invAntes and gatilhoAnim then pcall(gatilhoAnim) end
	end
end
local function uidsDe(inv)
	local s = {}
	if type(inv) == "table" then
		for _, p in pairs(inv) do
			if type(p) == "table" and p.uid then s[p.uid] = p end
		end
	end
	return s
end
function rangeAtual()
	if CFG.rangeManual > 0 then return CFG.rangeManual end
	return tonumber(S.range) or 0
end
local function limiteZ()
	if CFG.limiteZManual < 0 then return CFG.limiteZManual end
	local st = tonumber(S.rangeLimitZ)
	if st then return st end
	return limiteCalculado(rangeAtual())
end
local function cooldownRestante()
	return math.max(0, (S.cd or 0) - (os.clock() - (S.cdT or 0)))
end
local function aoNotice(t)
	if type(t) ~= "table" then return end
	local k = t.kind
	local meu = (t.userId == lp.UserId)
	if meu and tonumber(t.plotIndex) then trein.plotIndex = tonumber(t.plotIndex) end
	if meu and (k == "TrainingWindup" or k == "TrainingHit") then trein.ultimoHit = os.clock() end
	if k == "TrainingWindup" and meu then
		trein.windups = trein.windups + 1
		trein.period, trein.bowId, trein.shotId, trein.sessionId = t.period, t.bowId, t.shotId, t.sessionId
	elseif k == "TrainingHit" and meu then
		trein.hits = trein.hits + 1
		trein.ganhos[#trein.ganhos + 1] = {os.clock(), tonumber(t.rangeGain) or 0}
		if #trein.ganhos > 60 then table.remove(trein.ganhos, 1) end
		if trein.hits % 25 == 0 and CFG.qolNotificar then
			registrarNotificacao("Treino: " .. trein.hits .. " acertos (nível " .. tostring(t.level) .. ")")
		end
	elseif k == "TimedRewardClaimed" then
		if CFG.qolNotificar then
			registrarNotificacao("Recompensa (" .. tostring(t.rewardKind) .. "): " .. tostring(t.awardKind) ..
				" +" .. abreviar(t.amount or t.range or 0), "ok")
		end
	elseif k == "Upgrade" and meu then
		treino.upgNotice = os.clock()
		if CFG.qolNotificar then
			registrarNotificacao("Upgrade " .. tostring(t.type) .. " -> nível " .. tostring(t.level), "ok")
		end
	elseif k == "PetPlaced" and meu then
		if CFG.qolNotificar then registrarNotificacao("Pet colocado: " .. tostring(t.petId)) end
	elseif k == "EnterHunt" then
		cap.aiming = false
		registrarNotificacao("EnterHunt (mira será reenviada)")
	end
end
local Targets, Plots
local alvosInfo, meta, track, meusPets = {}, {}, {}, {}
local contAnalise = 0
local function lerMeta(m)
	local mr = tonumber(m:GetAttribute("MinRange")) or 0
	local petId = tostring(m:GetAttribute("PetId") or m.Name)
	local mundo, area = string.match(m.Name, "^W(%d+)_(%d+)_")
	if not mundo then mundo, area = string.match(petId, "^W(%d+)_(%d+)_") end
	if mundo then
		mundo, area = tonumber(mundo), tonumber(area)
	else
		mundo = 1
		area = tonumber(string.match(m.Name, "A(%d+)P%d")) or areaDe(mr)
	end
	return {
		rarity = tostring(m:GetAttribute("Rarity") or "?"), petId = petId,
		minRange = mr, laneZ = tonumber(m:GetAttribute("LaneZ")), area = area, mundo = mundo,
		left = tonumber(m:GetAttribute("TravelLeftX")) or -29, right = tonumber(m:GetAttribute("TravelRightX")) or 29,
	}
end
local function acessivel(info)
	if CFG.rangeManual <= 0 and S.range == nil then info.semRange = true; return true end -- range ainda desconhecido
	if info.minRange > rangeAtual() + 0.01 then return false end
	-- MinRange já cabe no range: a barreira em Z é só um palpite e não pode esconder esse animal
	info.acessBase = true
	return true
end
local function predizerPosicao(info, dt)
	local tr = track[info.m]
	local v = tr and tr.v or Vector3.new(0, 0, 0)
	local p = info.pos + Vector3.new(v.X * dt, 0, 0)
	if p.X > info.right then p = Vector3.new(info.right - (p.X - info.right), p.Y, p.Z)
	elseif p.X < info.left then p = Vector3.new(info.left + (info.left - p.X), p.Y, p.Z) end
	return p
end
local function vaiSair(info, dt)
	local tr = track[info.m]
	if not tr then return false end
	local vx = tr.v.X
	if vx ~= vx or math.abs(vx) < 1 or math.abs(vx) > 80 then return false end
	local margem = 16 -- a pista passa dos atributos Left/Right; só ignora quem está saindo de verdade
	local px = info.pos.X + vx * math.max(dt or 0, 0)
	if vx < 0 then return px < info.left - margem end
	return px > info.right + margem
end
local function novaRaridade(n)
	RARIDADES[#RARIDADES + 1] = n
	RAR_IDX[n] = #RARIDADES
	if CFG.raridadesEsp[n] == nil then CFG.raridadesEsp[n] = true end
	if CFG.raridadesCap[n] == nil then CFG.raridadesCap[n] = true end
	if not CORES[n] then
		local h = 0
		for i = 1, #n do h = (h * 31 + string.byte(n, i)) % 360 end
		CORES[n] = Color3.fromHSV(h / 360, 0.55, 1)
	end
	pcall(UI.novaRaridade, n)
	registrarNotificacao("Nova raridade encontrada: " .. n, "info")
end
local function analisarAlvos()
	if not Targets then return end
	local lista, nAcess, nBase = {}, 0, 0
	local cam = Workspace.CurrentCamera
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	local rp = (cam and cam.CFrame.Position) or (root and root.Position) -- câmera: no modo caça ela vai até a área
	local agora = os.clock()
	for _, m in ipairs(Targets:GetChildren()) do
		if m.ClassName == "Model" then
			local md = meta[m]
			if (not md) or (md.rarity == "?" and os.clock() - (md.t or 0) > 1) then -- atributos podem chegar depois do modelo
				md = lerMeta(m)
				md.t = os.clock()
				meta[m] = md
			end
			if md.rarity ~= "?" and not RAR_IDX[md.rarity] then novaRaridade(md.rarity) end
			local ok, pos = pcall(function() return m:GetPivot().Position end)
			if ok and pos and pos.Y > -100 then -- alvos estacionados ficam em Y ~ -298
				local tr = track[m]
				if tr then
					local dt = agora - tr.t
					if dt > 0.05 then tr.v = (pos - tr.p) / dt; tr.p = pos; tr.t = agora end
				else
					track[m] = { p = pos, t = agora, v = Vector3.new(0, 0, 0) }
				end
				local info = { m = m, rarity = md.rarity, petId = md.petId, minRange = md.minRange,
					z = md.laneZ or pos.Z, pos = pos, dist = rp and (pos - rp).Magnitude or 0,
					area = md.area, mundo = md.mundo, left = md.left, right = md.right }
				info.acess = acessivel(info)
				if info.acess then nAcess = nAcess + 1 end
				if info.acessBase then nBase = nBase + 1 end
				lista[#lista + 1] = info
			end
		end
	end
	alvosInfo = lista
	S.nAcessiveis = nAcess
	if barreira.z and nBase >= 3 and nAcess == 0 then -- o marcador esconderia TUDO: não é a barreira
		if barreira.obj then barreira.rej[barreira.obj] = true end
		barreira.z, barreira.obj = nil, nil
		for _, inf in ipairs(lista) do if inf.acessBase then inf.acess = true end end
		S.nAcessiveis = nBase
		registrarNotificacao("Marcador MAX RANGE ignorado: ele esconderia todos os alvos", "info")
	end
	local perto
	for _, inf in ipairs(lista) do if (not perto) or inf.dist < perto.dist then perto = inf end end
	if perto then S.mundoAtual = perto.mundo end
	contAnalise = contAnalise + 1
	if Plots and (contAnalise % 4 == 1) then
		local pets = {}
		for _, plot in ipairs(Plots:GetChildren()) do
			local ep = plot:FindFirstChild("EquippedPets")
			if ep then
				for _, p in ipairs(ep:GetChildren()) do
					if p:GetAttribute("OwnerUserId") == lp.UserId then pets[#pets + 1] = p end
				end
			end
		end
		meusPets = pets
	end
end
local espRaiz
local espObjs = {}
local tracerGui
local tracerFrames = {}
local espAtivos = {}
local partCache = {}
local function hex(c)
	return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function esc(s)
	return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end
local function garantirRaiz()
	if espRaiz and espRaiz.Parent then return espRaiz end
	espObjs = {}
	espRaiz = Instance.new("Folder")
	espRaiz.Name = "MXBazucaESP"
	espRaiz.Parent = Workspace.CurrentCamera or Workspace
	return espRaiz
end
local function melhorParte(model)
	local c = partCache[model]
	if c and c.Parent then return c end
	local melhor, area, n = nil, -1, 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local s = d.Size
			local a = s.X * s.Y * s.Z
			if a > area then melhor, area = d, a end
			n = n + 1
			if n >= 150 then break end
		end
	end
	if not melhor then melhor = model.PrimaryPart end
	partCache[model] = melhor
	return melhor
end
local function destruirMarcador(o)
	pcall(function() if o.hl then o.hl:Destroy() end end)
	pcall(function() o.bb:Destroy() end)
end
local function criarMarcador(model, ehPet)
	local parte = melhorParte(model)
	if not parte then return nil end
	local raiz = garantirRaiz()
	local ext = 4
	pcall(function() ext = model:GetExtentsSize().Y end)
	local bb = Instance.new("BillboardGui")
	bb.Adornee = parte
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Size = UDim2.fromOffset(190, 26)
	bb.StudsOffsetWorldSpace = Vector3.new(0, ext / 2 + 1.5, 0)
	bb.MaxDistance = ehPet and 500 or math.max(100, CFG.espAlcanceMax)
	bb.Parent = raiz
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(10, 11, 18)
	lbl.BackgroundTransparency = 0.2
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 12
	lbl.RichText = true
	lbl.TextWrapped = true
	lbl.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = lbl
	local st = Instance.new("UIStroke")
	st.Thickness = 1.2
	st.Parent = lbl
	return { bb = bb, lbl = lbl, st = st, parte = parte, hl = nil, texto = "", visto = os.clock(), pet = ehPet }
end
local function obterMarcador(chave, ehPet)
	local o = espObjs[chave]
	if o and not o.bb.Parent then o = nil; espObjs[chave] = nil end
	if not o then
		o = criarMarcador(chave, ehPet)
		if o then espObjs[chave] = o end
	end
	return o
end
local function definirContorno(o, model, ligado, cor)
	if ligado then
		if not o.hl then
			local hl = Instance.new("Highlight")
			hl.Adornee = model
			hl.FillTransparency = 0.82
			hl.OutlineTransparency = 0.05
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Parent = garantirRaiz()
			o.hl = hl
		end
		o.hl.FillColor = cor
		o.hl.OutlineColor = cor
	elseif o.hl then
		pcall(function() o.hl:Destroy() end)
		o.hl = nil
	end
end
local function limparESP()
	for m, o in pairs(espObjs) do
		destruirMarcador(o)
		espObjs[m] = nil
	end
	for m, f in pairs(tracerFrames) do
		pcall(function() f:Destroy() end)
		tracerFrames[m] = nil
	end
	espAtivos = {}
end
local function especieOk(conjunto, petId)
	return next(conjunto) == nil or conjunto[petId] == true
end
local function qtdEspecie(petId)
	local n = 0
	if type(S.inventory) == "table" then
		for _, pet in pairs(S.inventory) do
			if type(pet) == "table" and pet.petId == petId then n = n + 1 end
		end
	end
	return n
end
local function descoberto(petId)
	local d = S.discovered
	return type(d) == "table" and d[petId] == true
end
local function bonusOrdem(petId)
	local lista = CFG.capOrdemEspecie
	if type(lista) ~= "table" or #lista == 0 then return 0 end
	for i, nome in ipairs(lista) do
		if nome == petId then return (#lista - i + 1) * 1e8 end
	end
	return 0
end
local function pulaAlvo(info)
	if CFG.capSoFaltantes and descoberto(info.petId) then return "index" end
	local maxE = math.floor(tonumber(CFG.capMaxPorEspecie) or 0)
	if maxE > 0 and qtdEspecie(info.petId) >= maxE then return "dup" end
	return nil
end
local function textoOrdemEspecie()
	local lista = CFG.capOrdemEspecie
	if type(lista) ~= "table" or #lista == 0 then
		return "Ordem de espécie: nenhuma. Vale a prioridade geral."
	end
	local partes = {}
	for i, nome in ipairs(lista) do partes[#partes + 1] = i .. ". " .. tostring(nome) end
	return "Ordem de espécie (o de cima atira primeiro):\n" .. table.concat(partes, "\n")
end
local function textoProximaArea()
	local na = S.nextArea
	if type(na) ~= "table" then return "Próxima área: aguardando o jogo informar." end
	local th = tonumber(na.threshold) or 0
	local falta = math.max(0, th - rangeAtual())
	local arco = trein.bowId and ("\nArco no treino agora: " .. tostring(trein.bowId)) or ""
	return string.format("Próxima área: %s\nFaltam %s de range (meta %s)%s",
		tostring(na.name or na.index or "?"), abreviar(falta), abreviar(th), arco)
end
local function topoPlacar(map, rotulo)
	local arr = {}
	for k, n in pairs(map or {}) do arr[#arr + 1] = { tostring(k), n } end
	table.sort(arr, function(a, b) return a[2] > b[2] end)
	if #arr == 0 then return rotulo .. ": -" end
	local partes = {}
	for i = 1, math.min(3, #arr) do partes[#partes + 1] = arr[i][1] .. " " .. arr[i][2] end
	return rotulo .. ": " .. table.concat(partes, " · ")
end
local function textoPlacar()
	local total = 0
	for _, n in pairs(cap.placarMut or {}) do total = total + n end
	return string.format("Placar da sessão (%d)\n%s\n%s\n%s", total,
		topoPlacar(cap.placarRar, "Raridade"), topoPlacar(cap.placarMut, "Mutação"), topoPlacar(cap.placarSize, "Tamanho"))
end
local function buscaOk(texto, busca)
	if busca == nil or busca == "" then return true end
	return string.find(string.lower(texto), string.lower(busca), 1, true) ~= nil
end
local function textoAlvo(info)
	local cor = corRaridade(info.rarity)
	local cab = "<b>" .. esc(info.petId) .. "</b>"
	if CFG.espRaridade then cab = cab .. '  <font color="' .. hex(cor) .. '">' .. esc(info.rarity) .. "</font>" end
	if not info.acess then cab = cab .. " 🔒" end
	if CFG.espCompacto then return cab, 26, cor end
	local l2 = {}
	if CFG.espArea then l2[#l2 + 1] = "Área " .. info.area .. " · mín " .. abreviar(info.minRange) end
	if CFG.espDistancia then l2[#l2 + 1] = math.floor(info.dist) .. " studs" end
	if #l2 == 0 then return cab, 26, cor end
	return cab .. '\n<font color="#a0a6ba">' .. table.concat(l2, " · ") .. "</font>", 42, cor
end
local espStats = { alvos = 0, pets = 0, total = 0 }
local function atualizarESP(imediato)
	if not CFG.espLigado and not CFG.espMeusPets then
		if next(espObjs) or next(tracerFrames) then limparESP() end
		espStats.alvos, espStats.pets, espStats.total = 0, 0, 0
		return
	end
	garantirRaiz()
	local agora = os.clock()
	local lista = {}
	for _, info in ipairs(CFG.espLigado and alvosInfo or {}) do
		if CFG.raridadesEsp[info.rarity] ~= false and info.dist <= CFG.espAlcanceMax
			and info.area >= CFG.espAreaMin and info.area <= CFG.espAreaMax
			and info.acess and especieOk(CFG.espEspecies, info.petId) then
			local porRar = CFG.espOrdem == "Raridade"
			info.chave = (porRar and -(RAR_IDX[info.rarity] or 0) * 1e5 or 0) + info.dist * (espObjs[info.m] and 0.8 or 1) -- estabilidade: quem já aparece tem preferência
			lista[#lista + 1] = info
		end
	end
	espStats.total = #lista
	table.sort(lista, function(a, b) return a.chave < b.chave end)
	local escolhidos, especies = {}, {}
	for _, info in ipairs(lista) do
		if #escolhidos >= CFG.espMaxItens then break end
		if not (CFG.espUnicos and especies[info.petId]) then
			especies[info.petId] = true
			escolhidos[#escolhidos + 1] = info
		end
	end
	local prox = CFG.espDestacarProximo and cap.proximo or nil
	if prox and prox.m and prox.m.Parent then
		local ja = false
		for _, info in ipairs(escolhidos) do if info.m == prox.m then ja = true end end
		if not ja then escolhidos[#escolhidos + 1] = prox end
	else
		prox = nil
	end
	espAtivos = {}
	for i, info in ipairs(escolhidos) do
		local o = obterMarcador(info.m, false)
		if o then
			o.visto = agora
			local ehProx = prox ~= nil and prox.m == info.m
			local texto, altura, cor = textoAlvo(info)
			if ehProx then texto = "🎯 " .. texto end
			if o.texto ~= texto then o.lbl.Text = texto; o.texto = texto end
			if o.bb.Size.Y.Offset ~= altura then o.bb.Size = UDim2.fromOffset(190, altura) end
			o.bb.MaxDistance = math.max(100, CFG.espAlcanceMax)
			local t = math.clamp(info.dist / math.max(CFG.espAlcanceMax, 1), 0, 1)
			o.lbl.TextSize = ehProx and 14 or math.floor(14 - 3 * t + 0.5)
			o.lbl.BackgroundTransparency = ehProx and 0.05 or (0.15 + 0.5 * t * t)
			o.lbl.TextTransparency = ehProx and 0 or math.min(0.8, (info.acess and 0 or 0.25) + 0.4 * t * t)
			o.st.Color = ehProx and Color3.new(1, 1, 1) or (info.acess and cor or Color3.fromRGB(110, 110, 120))
			o.st.Thickness = ehProx and 2.5 or 1.2
			definirContorno(o, info.m, ehProx or i <= CFG.espMaxHighlight, cor)
			espAtivos[#espAtivos + 1] = info.m
		end
	end
	if CFG.espMeusPets then
		for i = 1, math.min(#meusPets, 10) do
			local p = meusPets[i]
			if p.Parent then
				local o = obterMarcador(p, true)
				if o then
					o.visto = agora
					local rar = tostring(p:GetAttribute("Rarity") or "?")
					local cor = corRaridade(rar)
					local texto = "<b>" .. esc(p:GetAttribute("PetId") or p.Name) .. '</b>  <font color="' .. hex(cor) .. '">' ..
						esc(rar) .. "</font>\n" .. esc(p:GetAttribute("Mutation") or "?") .. " • " .. esc(p:GetAttribute("Size") or "?") ..
						" • " .. abreviar(p:GetAttribute("Income") or 0)
					if o.texto ~= texto then o.lbl.Text = texto; o.texto = texto end
					o.bb.Size = UDim2.fromOffset(190, 42)
					o.st.Color = cor
				end
			end
		end
	end
	local na, np = 0, 0
	for chave, o in pairs(espObjs) do
		if (imediato and o.visto < agora) or agora - o.visto > 0.6 then
			destruirMarcador(o)
			espObjs[chave] = nil
		elseif o.pet then
			np = np + 1
		else
			na = na + 1
		end
	end
	espStats.alvos, espStats.pets = na, np
end
local function atualizarTracers()
	local cam = Workspace.CurrentCamera
	if not CFG.espLigado or not CFG.espTracer or not cam then
		for m, f in pairs(tracerFrames) do
			pcall(function() f:Destroy() end)
			tracerFrames[m] = nil
		end
		return
	end
	if not tracerGui or not tracerGui.Parent then
		tracerGui = Instance.new("ScreenGui")
		tracerGui.Name = "MX_Tracers"
		tracerGui.ResetOnSpawn = false
		tracerGui.IgnoreGuiInset = true
		tracerGui.DisplayOrder = 9999
		tracerGui.Parent = playerGui
		tracerFrames = {}
	end
	local v = cam.ViewportSize
	local de = Vector2.new(v.X / 2, v.Y)
	local usados = {}
	for _, m in ipairs(espAtivos) do
		local o = espObjs[m]
		if o and o.parte and o.parte.Parent then
			local p, dentro = cam:WorldToViewportPoint(o.parte.Position)
			local f = tracerFrames[m]
			if not f then
				f = Instance.new("Frame")
				f.AnchorPoint = Vector2.new(0.5, 0.5)
				f.BorderSizePixel = 0
				f.Parent = tracerGui
				tracerFrames[m] = f
			end
			if dentro and p.Z > 0 then
				local dx, dy = p.X - de.X, p.Y - de.Y
				f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 2)
				f.Position = UDim2.fromOffset((p.X + de.X) / 2, (p.Y + de.Y) / 2)
				f.Rotation = math.deg(math.atan2(dy, dx))
				f.BackgroundColor3 = corRaridade(meta[m] and meta[m].rarity or "")
				f.Visible = true
			else
				f.Visible = false
			end
			usados[m] = true
		end
	end
	for m, f in pairs(tracerFrames) do
		if not usados[m] then f:Destroy(); tracerFrames[m] = nil end
	end
end
local function iniciarESP()
	task.spawn(function()
		while vivo do
			task.wait(CFG.perf and 0.1 or 0.066)
			local ok, err = pcall(atualizarESP)
			if not ok then registrarNotificacao("Erro ESP: " .. tostring(err)); task.wait(2) end
		end
	end)
	conectar(RunService.RenderStepped, function()
		pcall(atualizarTracers)
	end)
end
local function espForcar()
	pcall(atualizarESP, true)
	pcall(atualizarTracers)
end
local function invocar(...)
	local args = table.pack(...)
	local fim, ok, res = false, false, nil
	task.spawn(function()
		local o, r = pcall(function() return Request:InvokeServer(table.unpack(args, 1, args.n)) end)
		ok, res, fim = o, r, true
	end)
	local t0 = os.clock()
	while not fim and os.clock() - t0 < CFG.timeout do task.wait(0.05) end
	if not fim then return false, "timeout" end
	return ok, res
end
local function msgDe(res)
	if type(res) ~= "table" then return tostring(res) end
	return tostring(res.message or res.error or res.reason or res.err or "recusado")
end
local function uidMaisRecente()
	local inv = S.inventory
	local p = type(inv) == "table" and inv[1]
	return type(p) == "table" and p.uid or nil
end
local function dispararBazooka(info)
	local m = info.m
	if not m.Parent then return false, "alvo sumiu" end
	local off = Vector3.new((math.random() - 0.5) * 0.6, 1.3 + math.random() * 0.3, (math.random() - 0.5) * 0.6)
	local antes = uidsDe(S.inventory)
	local tinhaInv = next(antes) ~= nil
	cap.tiros = cap.tiros + 1
	local ok, res = invocar("Capture", { hitOffset = off, targetId = m.Name, requestId = HttpService:GenerateGUID(false) })
	if not ok then return false, tostring(res) end
	if type(res) ~= "table" then return false, "resposta inesperada: " .. tostring(res) end
	mesclarEstado(res.state or (type(res.result) == "table" and res.result.state))
	if res.ok ~= true then return false, msgDe(res) end
	local novo
	if tinhaInv then
		for uid, p in pairs(uidsDe(S.inventory)) do
			if not antes[uid] then novo = p end
		end
	end
	cap.acertos = cap.acertos + 1
	cap.sessao = cap.sessao + 1
	cap.ultimoUid = (novo and novo.uid) or uidMaisRecente() or cap.ultimoUid
	S.cd, S.cdT = 10, os.clock() -- provisório (~10 s observados); o State seguinte corrige
	table.insert(cap.historico, 1, { t = os.date("%H:%M:%S"), petId = (novo and novo.petId) or info.petId,
		rarity = info.rarity, mut = novo and novo.mutation or "?", size = novo and novo.size or "?" })
	if #cap.historico > 10 then table.remove(cap.historico) end
	local function soma(map, chave)
		chave = tostring(chave or "?")
		map[chave] = (map[chave] or 0) + 1
	end
	cap.placarRar = cap.placarRar or {}
	cap.placarMut = cap.placarMut or {}
	cap.placarSize = cap.placarSize or {}
	soma(cap.placarRar, info.rarity)
	soma(cap.placarMut, novo and novo.mutation)
	soma(cap.placarSize, novo and novo.size)
	return true, novo
end
local function escolherAlvoBase(semEspecie)
	local melhor, mScore
	local agora = os.clock()
	local pri = CFG.capPrioridade
	for _, info in ipairs(alvosInfo) do
		if info.acess and info.area >= CFG.capAreaMin and info.area <= CFG.capAreaMax
			and CFG.raridadesCap[info.rarity] ~= false
			and (not info.semRange or next(CFG.capEspecies) ~= nil) and (semEspecie or especieOk(CFG.capEspecies, info.petId)) and not (cap.bloq[info.m] and cap.bloq[info.m] > agora)
			and not (CFG.capEvitarSaida and vaiSair(info, CFG.capMargemPredicao)) and not pulaAlvo(info) then
			local idx = RAR_IDX[info.rarity] or 0
			local score
			if pri == "Mais perto" then
				score = -info.dist + idx * 0.001
			elseif pri == "Menor área" then
				score = -info.area * 1000 + idx * 10 - info.dist * 0.001
			else
				score = idx * 1e6 - info.dist
			end
			score = score + bonusOrdem(info.petId)
			if (not melhor) or score > mScore then melhor, mScore = info, score end
		end
	end
	return melhor
end
local function motivoSemAlvo()
	local total, area, esp, rangeN, saida = 0, 0, 0, 0, 0
	local exemplo
	local ignoraLista = CFG.capFallbackQualquer == true
	for _, info in ipairs(alvosInfo) do
		total = total + 1
		local naArea = info.area >= CFG.capAreaMin and info.area <= CFG.capAreaMax
		local daLista = especieOk(CFG.capEspecies, info.petId)
		if not naArea then area = area + 1
		elseif not ignoraLista and not daLista then esp = esp + 1
		elseif not info.acess then rangeN = rangeN + 1; exemplo = exemplo or info
		elseif CFG.capEvitarSaida and vaiSair(info, CFG.capMargemPredicao) then saida = saida + 1; exemplo = exemplo or info
		end
	end
	if total == 0 then return "nenhum animal na arena" end
	if rangeN > 0 then
		return string.format("%s pede range %s (você tem %s)", exemplo.petId, abreviar(exemplo.minRange), abreviar(rangeAtual()))
	end
	if saida > 0 then return (exemplo and exemplo.petId or "o animal") .. " está na pista, esperando ele voltar" end
	if esp > 0 and area == 0 then return "nenhuma espécie marcada está na pista agora" end
	if area > 0 then return "os animais visíveis estão fora da área escolhida" end
	return "sem alvo na área escolhida"
end
local function escolherAlvo()
	local a = escolherAlvoBase(false)
	if a or not CFG.capFallbackQualquer or next(CFG.capEspecies) == nil then return a end
	a = escolherAlvoBase(true)
	if a and os.clock() - (cap.avisoFallback or 0) > 90 then
		cap.avisoFallback = os.clock()
		registrarNotificacao("Nenhuma espécie escolhida está na arena: capturando qualquer uma (opção 'Se não achar, qualquer espécie')", "info")
	end
	return a
end
local function precisaCacar(m)
	m = string.lower(tostring(m or ""))
	return string.find(m, "hunt line", 1, true) ~= nil or string.find(m, "aim first", 1, true) ~= nil
end
local function irAteCaca(forcar)
	local p = CFG.cacaPonto
	if type(p) ~= "table" or not p.x then
		if os.clock() - cap.avisoCaca > 20 then
			cap.avisoCaca = os.clock()
			registrarNotificacao("Ponto de caça ausente. Defina 'cacaPonto' (x, y, z) no BazucaConfig.json ou apague o arquivo para voltar ao padrão.", "info")
		end
		return false
	end
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root) then return false end
	local alvo = Vector3.new(p.x, p.y, p.z)
	cap.estado = "indo à zona de caça"
	movScriptAte = os.clock() + (tonumber(CFG.cacaTimeout) or 20) + 1
	if CFG.cacaModo == "Teleporte" then
		root.CFrame = CFrame.new(alvo)
		task.wait(0.4)
		return true
	end
	local t0 = os.clock()
	while vivo and (forcar or CFG.capLigado) and os.clock() - t0 < CFG.cacaTimeout do
		local dx, dz = root.Position.X - alvo.X, root.Position.Z - alvo.Z
		if math.sqrt(dx * dx + dz * dz) <= 4 then movScriptAte = os.clock() + 0.8; return true end
		movScriptAte = os.clock() + 1.2
		hum:MoveTo(alvo)
		task.wait(0.4)
	end
	return false
end
local function garantirMira()
	if cap.aiming then return true end
	for _ = 1, 2 do
		cap.estado = "mirando"
		local o2, r2 = invocar("SetAiming", true)
		if o2 and type(r2) == "table" and r2.ok == true then
			cap.aiming = true
			mesclarEstado(r2.state)
			return true
		end
		local m2 = o2 and msgDe(r2) or tostring(r2)
		if precisaCacar(m2) then
			cap.estado = "fora da zona de caça"
			if not CFG.cacaAuto then
				if os.clock() - cap.avisoCaca > 15 then
					cap.avisoCaca = os.clock()
					registrarNotificacao("Cruze a linha de caça e mire para o Auto-Capture começar.", "info")
				end
				return false
			end
			if not irAteCaca(false) then return false end
			task.wait(0.6)
		else
			registrarNotificacao("SetAiming falhou: " .. m2, "erro")
			return false
		end
	end
	return false
end
local function precisaFinalizar(m)
	m = string.lower(tostring(m or ""))
	return string.find(m, "finish your capture", 1, true) ~= nil or string.find(m, "before taking another shot", 1, true) ~= nil
end
local function clicarShootAgain()
	local btn
	for _, d in ipairs(playerGui:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and string.find(string.lower(d.Text or ""), "shoot again", 1, true) then
			local b = d
			while b and not b:IsA("GuiButton") do b = b.Parent end
			if b then btn = b; break end
		end
	end
	if not btn then return false end
	local feito = false
	if type(firesignal) == "function" then
		feito = pcall(function() firesignal(btn.MouseButton1Click) end) or feito
		pcall(function() firesignal(btn.Activated) end)
	elseif type(getconnections) == "function" then
		for _, c in ipairs(getconnections(btn.MouseButton1Click)) do
			pcall(function() c:Fire() end)
			feito = true
		end
	end
	return feito
end
local function finalizarCaptura()
	local uid = cap.ultimoUid or uidMaisRecente()
	if not uid then return false end
	cap.estado = "finalizando captura (RetryHunt)"
	local ok, res = invocar("RetryHunt", { uid = uid })
	if ok and type(res) == "table" then
		mesclarEstado(res.state)
		if res.ok == true then
			cap.ultimoUid = nil
			cap.falhasFin = 0
			return true
		end
		registrarNotificacao("RetryHunt recusado: " .. msgDe(res), "erro")
	end
	return false
end
local function executarFluxo(alvo)
	if cap.ultimoUid then finalizarCaptura() end
	if not garantirMira() then
		cap.pausaAte = os.clock() + 6
		cap.ultimaAcao = "aguardando zona de caça"
		return "espera"
	end
	cap.estado = "atirando em " .. alvo.petId
	cap.ultimaAcao = "capturando " .. alvo.petId
	local acertou, extra = dispararBazooka(alvo)
	cap.ultimoTiro = os.clock()
	cap.livreDesde = nil
	if acertou then
		cap.falhas = 0
		if barreira.z and alvo.pos.Z < barreira.z - 1 then -- capturou além do marcador: ele não é a barreira real
			barreira.z, barreira.obj, barreira.invalido = nil, nil, true
			registrarNotificacao("Marcador MAX RANGE descartado (o servidor aceitou um alvo além dele)", "info")
		end
		if gatilhoAnim then pcall(gatilhoAnim) end
		local h = cap.historico[1]
		registrarNotificacao("Capturou " .. h.petId .. " [" .. h.rarity .. "] " .. h.mut .. " " .. h.size, "ok")
		cap.ultimaAcao = "capturou " .. h.petId
		evento("capturas")
		wh.ultimaCaptura = h.petId .. " [" .. h.rarity .. "] " .. h.mut .. " " .. h.size
		local motivoParar
		if CFG.pararMutacao and ehEspecial(h.mut) then motivoParar = "mutação " .. tostring(h.mut) end
		if CFG.pararTamanho and ehTamanhoGrande(h.size) then
			motivoParar = (motivoParar and (motivoParar .. " · ") or "") .. "tamanho " .. tostring(h.size)
		end
		if motivoParar then
			CFG.capLigado = false
			pcall(UI.retema)
			registrarNotificacao("Auto-Capture parado: " .. motivoParar .. " (" .. h.petId .. ")", "ok")
		end
		return "ok"
	end
	if precisaCacar(extra) then
		cap.aiming = false
		cap.pausaAte = os.clock() + 2
		cap.ultimaAcao = "saiu da zona de caça"
		return "espera"
	end
	if precisaFinalizar(extra) then
		cap.falhasFin = (cap.falhasFin or 0) + 1
		local ok = finalizarCaptura()
		if not ok and cap.falhasFin >= 2 then ok = clicarShootAgain() end
		cap.ultimaAcao = "finalizando captura anterior"
		cap.pausaAte = os.clock() + (ok and 0.8 or 3)
		if cap.falhasFin >= 6 then
			cap.falhasFin = 0
			cap.pausaAte = os.clock() + 15
			registrarNotificacao("Não consegui finalizar a captura anterior. Toque em SHOOT AGAIN no jogo e o Auto-Capture continua.", "erro")
		end
		return "espera"
	end
	cap.falhas = cap.falhas + 1
	evento("recusadas")
	cap.bloq[alvo.m] = os.clock() + 20
	cap.ultimaAcao = "falhou: " .. tostring(extra)
	registrarNotificacao("Capture recusado (" .. alvo.petId .. "): " .. tostring(extra), "erro")
	if cap.falhas >= 8 then
		cap.falhas = 0
		cap.pausaAte = os.clock() + 25
		registrarNotificacao("8 falhas seguidas: pausa de 25 s e tenta de novo. O Auto-Capture continua ligado.", "erro")
	end
	return "falha"
end
local function iniciarAutoCapture()
	task.spawn(function()
		while vivo do
			task.wait(0.1)
			local ok, err = pcall(function()
				local agora = os.clock()
				if (CFG.capLigado or (CFG.espLigado and CFG.espDestacarProximo)) and agora - cap.tProx > 0.3 then
					cap.tProx = agora
					cap.proximo = escolherAlvo() -- o ESP destaca este alvo
				end
				if not CFG.capLigado then cap.estado = "desligado"; return end
				if checarMeta() then cap.estado = "meta da sessão"; return end
				if cap.ocupado or not Request then return end
				if CFG.capLimite > 0 and cap.sessao >= CFG.capLimite then
					CFG.capLigado = false
					pcall(UI.retema)
					registrarNotificacao("Limite da sessão atingido (" .. math.floor(CFG.capLimite) .. " capturas): Auto-Capture desligado", "info")
					return
				end
				local cd = cooldownRestante()
				if cd > 0 then
					cap.livreDesde = nil
					local margem = math.max(8, (tonumber(CFG.cacaTimeout) or 20) * 0.45)
					if CFG.cicloHibrido and CFG.treinoAuto and cd <= margem then
						cap.estado = string.format("voltando à caça · CD %.0fs", cd)
						cap.ocupado = true
						pcall(irAteCaca, false)
						cap.ocupado = false
					else
						cap.estado = string.format("cooldown %.0fs%s", cd, (CFG.cicloHibrido and CFG.treinoAuto) and " · treinando" or "")
					end
					return
				end
				if not cap.livreDesde then cap.livreDesde = agora end
				if agora - cap.livreDesde < CFG.capDelayExtra then cap.estado = "delay extra"; return end
				if agora < cap.pausaAte then return end
				if agora < (cap.pausaJogador or 0) then
					cap.estado = string.format("você mexeu · %.0fs", cap.pausaJogador - agora)
					return
				end
				if agora - cap.ultimoTiro < 0.5 then return end
				local alvo = escolherAlvo()
				if not alvo then
					cap.estado = motivoSemAlvo()
					cap.ultimaAcao = "sem alvo acessível"
					if CFG.hopSemAlvo then
						cap.semAlvoDesde = cap.semAlvoDesde or agora
						local falta = CFG.hopMinutos * 60 - (agora - cap.semAlvoDesde)
						if falta <= 0 and agora >= (cap.hopEm or 0) then
							cap.hopEm = agora + 45
							cap.semAlvoDesde = agora
							registrarNotificacao("Sem alvo na área há " .. math.floor(CFG.hopMinutos) .. " min. Trocando de servidor.", "info")
							pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, lp) end)
						elseif falta > 0 then
							cap.estado = string.format("%s · servidor em %.0fs", cap.estado, falta)
						end
					end
					return
				end
				cap.semAlvoDesde = nil
				cap.ocupado = true
				local ok2, res = pcall(executarFluxo, alvo)
				cap.ocupado = false
				if not ok2 then error(res) end
			end)
			if not ok then
				cap.ocupado = false
				registrarNotificacao("Erro no auto-capture: " .. tostring(err), "erro")
				task.wait(1)
			end
		end
	end)
end
local function pontuacaoArco(id)
	id = tostring(id)
	local n = string.match(id, "^exp_bow_(%d+)$")
	if n then return 1000 + tonumber(n) end -- arcos "exp_" (mundo 2) vêm depois dos bow_NN
	n = string.match(id, "^bow_(%d+)$")
	if n then return tonumber(n) end
	return -1
end
local function melhorArco()
	if CFG.arcoPreferido ~= "" and S.bowsOwned and S.bowsOwned[CFG.arcoPreferido] then return CFG.arcoPreferido end
	local best, bs = nil, -1
	for id, v in pairs(S.bowsOwned or {}) do
		local s = pontuacaoArco(id)
		if v and s > bs then best, bs = id, s end
	end
	return best -- sem arco numerado: nenhum; fixe o seu na aba Arcos
end
local function equiparArco(id)
	if not (S.bowsOwned and S.bowsOwned[id]) then
		registrarNotificacao("Arco não é seu: " .. tostring(id), "erro")
		return false
	end
	local ok, res = invocar("BuyBow", { id = id })
	if ok and type(res) == "table" and res.ok == true then
		mesclarEstado(res.state)
		evento("arcos")
		registrarNotificacao("Arco: " .. tostring(res.message or id), "ok")
		return true
	end
	registrarNotificacao("Falha ao equipar " .. id .. ": " .. (ok and msgDe(res) or tostring(res)), "erro")
	return false
end
local ultimoArcoAuto
local SUFIXOS_LER = { K = 1e3, M = 1e6, B = 1e9, T = 1e12, QA = 1e15, QI = 1e18, SX = 1e21, SP = 1e24, OC = 1e27, NO = 1e30, DC = 1e33 }
local function lerDinheiro(txt)
	local n, suf = string.match(string.upper(tostring(txt or "")), "^%s*%$?%s*([%d%.]+)%s*(%a*)%s*$")
	n = tonumber(n)
	if not n then return nil, false end
	if suf == "" then return n, false end
	local m = SUFIXOS_LER[suf]
	if not m then return nil, false end
	return n * m, true
end
local function meuPlot()
	if not Plots then return nil end
	if trein.plotIndex then
		local p = Plots:FindFirstChild("Plot" .. trein.plotIndex)
		if p then return p end
	end
	for _, pet in ipairs(meusPets or {}) do
		local plot = pet.Parent and pet.Parent.Parent
		if plot and plot.Parent == Plots then return plot end
	end
	for _, plot in ipairs(Plots:GetChildren()) do
		for _, v in pairs(plot:GetAttributes()) do
			if v == lp.UserId or v == lp.Name or v == lp.DisplayName or v == tostring(lp.UserId) then return plot end
		end
	end
	return treino.plot
end
local function acharPlaca(plot)
	local placa = plot and plot:FindFirstChild("DummyUpgradePlaque")
	if not placa then return nil end
	local pr = placa:FindFirstChildWhichIsA("ProximityPrompt", true)
	local pos
	local pai = pr and pr.Parent
	if pai then
		if pai:IsA("Attachment") then pos = pai.WorldPosition
		elseif pai:IsA("BasePart") then pos = pai.Position
		elseif pai:IsA("Model") then pos = pai:GetPivot().Position end
	end
	if not pos then
		local ok, p = pcall(function() return placa:GetPivot().Position end)
		if ok then pos = p end
	end
	return placa, pr, pos
end
local function pontoTreino()
	local plot = meuPlot()
	if not plot then return nil, "plot não identificado" end
	treino.plot = plot
	local _, _, pos = acharPlaca(plot)
	local o = CFG.treinoOffset
	if pos then return Vector3.new(pos.X + o.x, pos.Y + o.y, pos.Z + o.z), plot end
	local idx = tonumber(string.match(plot.Name, "%d+"))
	if idx then -- placas do dummy nos dumps: X = -131.5 + 60 * (plot - 1), Y = 3.08, Z = 75.96
		return Vector3.new(-131.5 + 60 * (idx - 1) + o.x, 3.08 + o.y, 75.96 + o.z), plot
	end
	return nil, "placa não encontrada"
end
local function irAoTreino(forcar)
	local alvo, info = pontoTreino()
	if not alvo then
		if os.clock() - treino.avisoPlot > 20 then
			treino.avisoPlot = os.clock()
			registrarNotificacao("Treino: " .. tostring(info) .. ". Atire/treine uma vez para o jogo informar seu plot.", "info")
		end
		return false
	end
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root) then return false end
	treino.alvo = alvo
	treino.estado = "indo ao treino"
	evento("idas")
	movScriptAte = os.clock() + 16
	if CFG.treinoModo == "Teleporte" then
		root.CFrame = CFrame.lookAt(alvo, alvo + Vector3.new(0, 0, -1)) -- de frente para o dummy
		root.AssemblyLinearVelocity = Vector3.zero
		task.wait(0.3)
		treino.estado = "no treino"
		return true
	end
	local t0 = os.clock()
	while vivo and os.clock() - t0 < 14 do
		local r = char:FindFirstChild("HumanoidRootPart")
		if not r then return false end
		if (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(alvo.X, 0, alvo.Z)).Magnitude < 3 then
			treino.estado = "no treino"
			movScriptAte = os.clock() + 0.8
			return true
		end
		movScriptAte = os.clock() + 1.2
		hum:MoveTo(alvo)
		task.wait(0.3)
	end
	return false
end
local function calibrarTreino()
	local plot = meuPlot()
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not (plot and root) then registrarNotificacao("Calibrar: plot ou personagem não encontrado", "erro"); return end
	local _, _, pos = acharPlaca(plot)
	if not pos then registrarNotificacao("Calibrar: placa do dummy não encontrada em " .. plot.Name, "erro"); return end
	local d = root.Position - pos
	CFG.treinoOffset = { x = d.X, y = d.Y, z = d.Z }
	registrarNotificacao(string.format("Treino calibrado em %s: desloc. %.2f, %.2f, %.2f", plot.Name, d.X, d.Y, d.Z), "ok")
	pcall(agendarSalvar)
end
local function textosDaPlaca(placa)
	local out = {}
	for _, d in ipairs(placa:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then out[#out + 1] = d.Text end
	end
	for _, g in ipairs(playerGui:GetChildren()) do
		if g:IsA("BillboardGui") or g:IsA("SurfaceGui") then
			local ad = g.Adornee
			if ad and ad:IsDescendantOf(placa) then
				for _, d in ipairs(g:GetDescendants()) do
					if d:IsA("TextLabel") then out[#out + 1] = d.Text end
				end
			end
		end
	end
	return out
end
local function tentarUpgrade()
	local agora = os.clock()
	local plot = meuPlot()
	local placa, pr, pos = acharPlaca(plot)
	if not (placa and pr) then treino.estado = "placa do dummy não encontrada"; return end
	local custo, nivel
	for _, txt in ipairs(textosDaPlaca(placa)) do
		local c, comSufixo = lerDinheiro(txt)
		if c and comSufixo then custo = c end
		local lv = string.match(tostring(txt), "[Ll]evel%s*(%d+)")
		if lv and not nivel then nivel = tonumber(lv) end
	end
	treino.custo, treino.nivel = custo, nivel or treino.nivel
	if treino.pendente and agora - treino.ultimoUpg >= 3 then
		treino.pendente = false
		local subiu = treino.upgNotice >= treino.ultimoUpg or (nivel and treino.nivelAntes and nivel > treino.nivelAntes)
		local sabe = treino.upgNotice > 0 or (nivel ~= nil)
		if subiu then
			treino.falhasUpg = 0
			treino.upgFeitos = treino.upgFeitos + 1
			evento("upgrades")
			registrarNotificacao("Upgrade do treino feito" .. (nivel and (" · nível " .. nivel) or ""), "ok")
		elseif sabe then
			treino.falhasUpg = treino.falhasUpg + 1
			if treino.falhasUpg >= 5 then
				treino.falhasUpg = 0
				treino.pausaUpg = agora + 300
				treino.estado = "upgrade parado (já no máximo)"
				return
			end
		end
	end
	if custo and (tonumber(S.coins) or 0) < custo then
		treino.estado = "juntando dinheiro p/ upgrade (" .. abreviar(custo) .. ")"
		return
	end
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if pos and (root.Position - pos).Magnitude > (pr.MaxActivationDistance or 12) - 1 then
		treino.estado = "longe da placa (fique no círculo)"
		if not CFG.treinoAuto and agora - treino.avisoDist > 30 then
			treino.avisoDist = agora
			registrarNotificacao("Upgrade do treino: chegue perto da placa (ou ligue 'Ir ao treino automaticamente').", "info")
		end
		return
	end
	treino.nivelAntes = nivel
	treino.ultimoUpg = agora
	treino.pendente = true
	treino.estado = "fazendo upgrade do treino"
	if type(fireproximityprompt) == "function" then
		pcall(fireproximityprompt, pr)
	else
		pcall(function()
			pr:InputHoldBegin()
			task.wait((pr.HoldDuration or 0) + 0.1)
			pr:InputHoldEnd()
		end)
	end
end
local function treinoResumo()
	local l = {}
	l[#l + 1] = "Meu plot: " .. (treino.plot and treino.plot.Name or "ainda não identificado")
	l[#l + 1] = "Estado: " .. treino.estado
	if treino.alvo then l[#l + 1] = string.format("Ponto do treino: %.1f, %.1f, %.1f", treino.alvo.X, treino.alvo.Y, treino.alvo.Z) end
	if treino.nivel then l[#l + 1] = "Nível do dummy: " .. treino.nivel end
	if treino.custo then l[#l + 1] = "Próximo upgrade: " .. abreviar(treino.custo) .. " (você tem " .. abreviar(S.coins) .. ")" end
	l[#l + 1] = "Upgrades feitos: " .. treino.upgFeitos
	return table.concat(l, "\n")
end
local function lerRangeDaUI()
	local cam = Workspace.CurrentCamera
	local tela = cam and cam.ViewportSize or Vector2.new(800, 600)
	local coins = tonumber(S.coins) or 0
	local porNome, porPosicao
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("TextLabel") and d.Visible and not (d:FindFirstAncestor("MX_Bazuca") or d:FindFirstAncestor("MX_Tracers")) then
			local t = d.Text
			if t and #t < 14 and not string.find(t, "^%s*[%+%$]") then
				local v, comSufixo = lerDinheiro(t)
				if v and comSufixo then
					local eMoeda = coins > 0 and math.abs(v - coins) / coins < 0.05
					if not eMoeda then
						local caminho = string.lower(d:GetFullName())
						if string.find(caminho, "range", 1, true) then
							porNome = porNome or v
						else
							local p = d.AbsolutePosition
							if p.X < tela.X * 0.35 and p.Y > tela.Y * 0.55 then porPosicao = porPosicao or v end
						end
					end
				end
			end
		end
	end
	return porNome or porPosicao
end
local function posDoTexto(lbl)
	local g = lbl:FindFirstAncestorWhichIsA("BillboardGui") or lbl:FindFirstAncestorWhichIsA("SurfaceGui")
	if not g then return nil end
	local ad = g.Adornee or g.Parent
	if ad and ad:IsA("Attachment") then return ad.WorldPosition end
	if ad and ad:IsA("BasePart") then return ad.Position end
	if ad and ad:IsA("Model") then return ad:GetPivot().Position end
	return nil
end
local function ehMarcadorMax(t)
	return string.find(string.upper(tostring(t or "")), "MAX RANGE", 1, true) ~= nil
end
local function buscarMarcadorBarreira()
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("TextLabel") and ehMarcadorMax(d.Text) and not barreira.rej[d] and not (d:FindFirstAncestor("MX_Bazuca") or d:FindFirstAncestor("MX_Tracers")) then
			local p = posDoTexto(d)
			if p then return p, d end
		end
	end
	local mundo = Workspace:FindFirstChild("ArcheryWorld")
	local raizes = {}
	if mundo then
		for _, c in ipairs(mundo:GetChildren()) do
			if c.Name ~= "Targets" and c.Name ~= "Plots" then raizes[#raizes + 1] = c end
		end
	end
	local n = 0
	for _, r in ipairs(raizes) do
		for _, d in ipairs(r:GetDescendants()) do
			n = n + 1
			if n % 2500 == 0 then task.wait() end
			if d:IsA("TextLabel") and ehMarcadorMax(d.Text) and not barreira.rej[d] then
				local p = posDoTexto(d)
				if p then return p, d end
			elseif (d:IsA("BasePart") or d:IsA("Attachment")) then
				local nome = string.lower(d.Name)
				if string.find(nome, "maxrange", 1, true) or string.find(nome, "max_range", 1, true) or string.find(nome, "rangelimit", 1, true) or string.find(nome, "range_limit", 1, true) then
					return (d:IsA("Attachment") and d.WorldPosition or d.Position), d
				end
			end
		end
	end
	return nil
end
local function atualizarMarcador()
	if barreira.invalido then return end
	if barreira.obj and barreira.obj.Parent then -- já achado: só reler a posição (a barreira anda com o range)
		local o = barreira.obj
		local p
		if o:IsA("TextLabel") then p = posDoTexto(o) elseif o:IsA("Attachment") then p = o.WorldPosition elseif o:IsA("BasePart") then p = o.Position end
		if p then
			local lim = tonumber(S.rangeLimitZ)
			if p.Z > -20 or (lim and math.abs(p.Z - lim) > 300) then -- fora do corredor ou longe do que o jogo informou: não serve
				barreira.rej[o] = true
				barreira.z, barreira.obj = nil, nil
				return
			end
			barreira.z = p.Z
			return
		end
	end
	barreira.obj, barreira.z = nil, nil
	if os.clock() - barreira.ultimaBusca < 12 then return end
	barreira.ultimaBusca = os.clock()
	local p, obj = buscarMarcadorBarreira()
	if p then
		local lim = tonumber(S.rangeLimitZ)
		if p.Z > -20 or (lim and math.abs(p.Z - lim) > 300) then
			barreira.rej[obj] = true
			return
		end
		barreira.obj, barreira.z = obj, p.Z
		registrarNotificacao(string.format("Marcador MAX RANGE encontrado (%s): Z %.0f", obj.Name, p.Z), "ok")
	end
end
local function aprenderNomeArea()
	local alvo
	for _, inf in ipairs(alvosInfo or {}) do if (not alvo) or inf.dist < alvo.dist then alvo = inf end end
	if not alvo then return end
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("TextLabel") and d.Visible and string.find(string.upper(d.Text or ""), "CHOOSE AN ANIMAL", 1, true) and not d:FindFirstAncestor("MX_Bazuca") then
			local pai = d.Parent
			if pai then
				for _, irmao in ipairs(pai:GetChildren()) do
					if irmao ~= d and irmao:IsA("TextLabel") and irmao.Visible then
						local nome = (irmao.Text or ""):gsub("[^%w%s']", ""):gsub("^%s+", ""):gsub("%s+$", "")
						if #nome >= 3 and #nome <= 30 and not string.find(string.upper(nome), "CHOOSE", 1, true) then
							if type(CFG.areaNomes) ~= "table" then CFG.areaNomes = {} end
							local chave = (alvo.mundo or 1) .. ":" .. alvo.area
							if CFG.areaNomes[chave] ~= nome then
								CFG.areaNomes[chave] = nome
								registrarNotificacao("Nome da área aprendido: " .. nomeArea(alvo.mundo, alvo.area), "info")
							end
							return
						end
					end
				end
			end
		end
	end
end
local function iniciarLeituraRange()
	task.spawn(function()
		while vivo do
			task.wait(3)
			pcall(function()
				if not (CFG.rangeManual > 0 or S.rangeFonte == "State") then
					local v = lerRangeDaUI()
					if v and v > 0 then
						if S.range == nil then registrarNotificacao("Range lido da interface: " .. abreviar(v), "info") end
						S.range = v
						S.rangeFonte = "UI"
					end
				end
				atualizarMarcador()
				aprenderNomeArea()
			end)
		end
	end)
end
local function textoDiagCaptura()
	local c = { total = 0, esp = 0, area = 0, rar = 0, range = 0, bloq = 0, saida = 0, ok = 0, index = 0, dup = 0 }
	local agora = os.clock()
	local filtraEsp = next(CFG.capEspecies) ~= nil
	local nEsp = 0
	for _, info in ipairs(alvosInfo or {}) do
		if especieOk(CFG.capEspecies, info.petId) then nEsp = nEsp + 1 end
	end
	local ignoraEsp = filtraEsp and nEsp == 0 and CFG.capFallbackQualquer
	for _, info in ipairs(alvosInfo or {}) do
		c.total = c.total + 1
		if (not ignoraEsp) and not especieOk(CFG.capEspecies, info.petId) then c.esp = c.esp + 1
		elseif info.area < CFG.capAreaMin or info.area > CFG.capAreaMax then c.area = c.area + 1
		elseif CFG.raridadesCap[info.rarity] == false then c.rar = c.rar + 1
		elseif CFG.capSoFaltantes and descoberto(info.petId) then c.index = c.index + 1
		elseif math.floor(tonumber(CFG.capMaxPorEspecie) or 0) > 0 and qtdEspecie(info.petId) >= math.floor(CFG.capMaxPorEspecie) then c.dup = c.dup + 1
		elseif not info.acess or (info.semRange and next(CFG.capEspecies) == nil) then c.range = c.range + 1
		elseif cap.bloq[info.m] and cap.bloq[info.m] > agora then c.bloq = c.bloq + 1
		elseif CFG.capEvitarSaida and vaiSair(info, CFG.capMargemPredicao) then c.saida = c.saida + 1
		else c.ok = c.ok + 1 end
	end
	local l = {}
	local rg = rangeAtual()
	l[#l + 1] = "Range: " .. (rg > 0 and abreviar(rg) or "desconhecido") .. " · mundo " .. tostring(S.mundoAtual or "?") ..
		" · barreira Z: " .. (limiteZ() and tostring(math.floor(limiteZ())) or "?") .. (S.rangeLimitZ and " (jogo)" or " (calculada)")
	l[#l + 1] = "Marcador MAX RANGE no mundo: " .. (barreira.z and ("Z " .. math.floor(barreira.z)) or (barreira.invalido and "descartado" or "procurando..."))
	l[#l + 1] = string.format("Alvos na arena: %d · prontos para atirar: %d", c.total, c.ok)
	l[#l + 1] = string.format("Fora da espécie: %d · fora das áreas: %d · raridade: %d", c.esp, c.area, c.rar)
	l[#l + 1] = string.format("Já no índice: %d · acima do máx. por espécie: %d", c.index, c.dup)
	l[#l + 1] = string.format("Além do range ou da barreira: %d · recusados: %d · saindo da lane: %d", c.range, c.bloq, c.saida)
	if c.total == 0 then
		l[#l + 1] = "[!] Nenhum alvo visível agora."
	elseif ignoraEsp then
		l[#l + 1] = "Espécies escolhidas ausentes: capturando qualquer uma."
	elseif c.ok == 0 and c.esp == c.total then
		l[#l + 1] = "[!] A espécie escolhida não está na arena. Ligue 'Se não achar, qualquer espécie' ou limpe a lista."
	elseif c.ok == 0 and c.area == c.total then
		l[#l + 1] = "[!] Todos os alvos estão fora das áreas escolhidas (mundo " .. tostring(S.mundoAtual or "?") .. ")."
	elseif c.ok == 0 and c.range > 0 then
		l[#l + 1] = "[!] Os alvos restantes exigem mais range ou estão além da barreira."
	end
	return table.concat(l, "\n")
end
local function textoDiagEsp()
	local c = { total = 0, esp = 0, area = 0, rar = 0, dist = 0, alc = 0, ok = 0 }
	for _, info in ipairs(alvosInfo or {}) do
		c.total = c.total + 1
		if not especieOk(CFG.espEspecies, info.petId) then c.esp = c.esp + 1
		elseif info.area < CFG.espAreaMin or info.area > CFG.espAreaMax then c.area = c.area + 1
		elseif CFG.raridadesEsp[info.rarity] == false then c.rar = c.rar + 1
		elseif info.dist > CFG.espAlcanceMax then c.dist = c.dist + 1
		elseif not info.acess then c.alc = c.alc + 1
		else c.ok = c.ok + 1 end
	end
	local t = string.format("Lidos: %d · passam: %d\nEliminados por espécie %d · área %d · raridade %d · distância %d · além do range/barreira %d",
		c.total, c.ok, c.esp, c.area, c.rar, c.dist, c.alc)
	if S.erroAnalise then t = t .. "\n[!] Erro na leitura dos alvos: " .. S.erroAnalise end
	if c.total == 0 then t = t .. "\n[!] Nenhum alvo lido (Targets vazio ou erro acima)." end
	return t
end
local function textoResumo()
	local function oo(v) return v and "ON" or "OFF" end
	local rg, lz = rangeAtual(), limiteZ()
	return string.format("ESP %s · Captura %s · Treino %s\nRange %s · Barreira Z %s%s\nMeu plot: %s\nCiclo %s · Só índice %s · Máx/espécie %s",
		oo(CFG.espLigado), oo(CFG.capLigado), oo(CFG.treinoAuto), rg > 0 and abreviar(rg) or "?",
		lz and tostring(math.floor(lz)) or "?", lz and (S.rangeLimitZ and " (jogo)" or " (calculada)") or "",
		treino.plot and treino.plot.Name or "?",
		oo(CFG.cicloHibrido), oo(CFG.capSoFaltantes),
		(tonumber(CFG.capMaxPorEspecie) or 0) > 0 and tostring(math.floor(CFG.capMaxPorEspecie)) or "sem limite")
end
local anim = { snapA = nil, snapB = nil, base = nil, ate = 0, ocultos = 0, ultimaFoto = 0 }
local function ehNosso(d)
	return d:FindFirstAncestor("MX_Bazuca") or d:FindFirstAncestor("MX_Tracers") or d.Name == "MX_Bazuca" or d.Name == "MX_Tracers"
end
local function fotoInterface()
	local f = {}
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("ScreenGui") then f[d] = d.Enabled
		elseif d:IsA("GuiObject") then f[d] = d.Visible end
	end
	for _, d in ipairs(playerGui:GetChildren()) do
		if d:IsA("ScreenGui") then f[d] = d.Enabled end
	end
	return f
end
gatilhoAnim = function()
	if not CFG.capPularAnim then return end
	anim.base = anim.snapB or anim.snapA or fotoInterface()
	anim.ate = os.clock() + 12
	anim.ocultos = 0
end
local function esconderNovos()
	local cam = Workspace.CurrentCamera
	local tela = cam and cam.ViewportSize or Vector2.new(800, 600)
	local base = anim.base
	for _, sg in ipairs(playerGui:GetChildren()) do
		if sg:IsA("ScreenGui") and sg.Enabled and base[sg] ~= true and not ehNosso(sg) then
			sg.Enabled = false
			anim.ocultos = anim.ocultos + 1
		end
	end
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("GuiObject") and d.Visible and base[d] ~= true and not ehNosso(d) then
			local topo = d
			local p = d.Parent
			while p and p:IsA("GuiObject") and base[p] ~= true do topo = p; p = p.Parent end
			local sg = topo:FindFirstAncestorWhichIsA("ScreenGui")
			if sg then
				local s = topo.AbsoluteSize
				if s.X >= tela.X * 0.2 or s.Y >= tela.Y * 0.2 then
					topo.Visible = false
					anim.ocultos = anim.ocultos + 1
				end
			end
		end
	end
end
local function iniciarAnimacao()
	task.spawn(function()
		while vivo do
			task.wait(0.12)
			pcall(function()
				if not CFG.capPularAnim then return end
				local agora = os.clock()
				if agora < anim.ate and anim.base then
					esconderNovos()
					return
				end
				if agora - anim.ultimaFoto > 2 then
					anim.ultimaFoto = agora
					anim.snapB, anim.snapA = anim.snapA, fotoInterface()
				end
			end)
		end
	end)
end
local function httpPost(url, corpo)
	local req = (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
		or (syn and syn.request) or (fluxus and fluxus.request)
	if not req then return false, "executor sem request/http_request" end
	local ok, res = pcall(req, { Url = url, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = HttpService:JSONEncode(corpo) })
	if not ok then return false, tostring(res) end
	local code = tonumber(res and (res.StatusCode or res.Status)) or 0
	return code >= 200 and code < 300, tostring(code)
end
local function urlWebhook()
	local u = tostring(CFG.webhookUrl or "")
	if u ~= "" and (string.find(u, "^https://discord%.com/api/webhooks/") or string.find(u, "^https://discordapp%.com/api/webhooks/")
		or string.find(u, "^https://[%w]+%.discord%.com/api/webhooks/")) then return u end
	return nil
end
local function fmtTempo(seg)
	seg = math.max(0, math.floor(tonumber(seg) or 0))
	if seg < 60 then return seg .. "s" end
	local h, m = math.floor(seg / 3600), math.floor((seg % 3600) / 60)
	local s = seg % 60
	if h > 0 then return h .. "h " .. m .. "min" end
	if m < 3 then return m .. "min " .. s .. "s" end
	return m .. "min"
end
local function sinalNum(n) return (n >= 0 and "+" or "-") .. abreviar(math.abs(n)) end
local function enfileirar(embed)
	if not CFG.webhookAtivo or not urlWebhook() then return end
	if #wh.fila >= 12 then table.remove(wh.fila, 1) end
	wh.fila[#wh.fila + 1] = { username = "Bazuca", embeds = { embed } }
end
local function rodape()
	return { text = "Bazuca v3.6.2 · " .. tostring(lp.DisplayName or lp.Name) }
end
local SESSAO_ARQ = "BazucaSessao.json"
local function gravarSessao()
	if type(writefile) ~= "function" or not wh.inicioWall then return end
	pcall(function()
		writefile(SESSAO_ARQ, HttpService:JSONEncode({
			inicio = wh.inicioWall, coinsUlt = wh.coinsUlt, rangeUlt = wh.rangeUlt,
			ultimo = wh.ultimoWall, visto = os.time(),
		}))
	end)
end
local function lerSessao()
	if type(isfile) ~= "function" or type(readfile) ~= "function" then return nil end
	if not isfile(SESSAO_ARQ) then return nil end
	local ok, s = pcall(function() return HttpService:JSONDecode(readfile(SESSAO_ARQ)) end)
	if not ok or type(s) ~= "table" then return nil end
	if os.time() - (tonumber(s.visto) or 0) > 45 * 60 then return nil end
	if not tonumber(s.inicio) or tonumber(s.coinsUlt) == nil then return nil end
	return s
end
local function montarRelatorio(titulo, cor)
	local coins, rg = tonumber(S.coins) or 0, rangeAtual()
	local agoraW = os.time()
	if not wh.inicioWall then wh.inicioWall = agoraW end
	local medindo = wh.coinsUlt ~= nil
	local periodoSeg = medindo and math.max(0, agoraW - (wh.ultimoWall or wh.inicioWall)) or 0
	local dCoins = medindo and (coins - wh.coinsUlt) or 0
	local dRange = medindo and (rg - (wh.rangeUlt or rg)) or 0
	local function linha(valor, delta)
		if not medindo then return string.format("**%s**\ncontagem começou agora", valor) end
		return string.format("**%s**\n%s em %s", valor, sinalNum(delta), fmtTempo(periodoSeg))
	end
	local ev = wh.ev
	local function oo(v) return v and "ON" or "OFF" end
	local frases = {}
	if (ev.capturas or 0) > 0 then frases[#frases + 1] = "capturou " .. ev.capturas end
	if (ev.recusadas or 0) > 0 then frases[#frases + 1] = ev.recusadas .. " recusada(s)" end
	if (ev.upgrades or 0) > 0 then frases[#frases + 1] = ev.upgrades .. " upgrade(s) do treino" end
	if (ev.idas or 0) > 0 then frases[#frases + 1] = ev.idas .. " ida(s) ao treino" end
	if (ev.arcos or 0) > 0 then frases[#frases + 1] = "equipou arco " .. ev.arcos .. "x" end
	if (ev.dedos or 0) > 0 then frases[#frases + 1] = ev.dedos .. " clique(s) no dedo do treino" end
	if (ev.erros or 0) > 0 then frases[#frases + 1] = ev.erros .. " erro(s)" end
	local resumo = #frases > 0 and ("Neste período: " .. table.concat(frases, ", ") .. ".") or "Neste período: nada foi executado (tudo parado)."
	if wh.ultimaCaptura then resumo = resumo .. "\nÚltima captura: " .. wh.ultimaCaptura end
	local embed = {
		title = titulo, color = cor,
		description = string.format("**%s** · ativo há %s", tostring(lp.DisplayName or lp.Name), fmtTempo(agoraW - wh.inicioWall)),
		fields = {
			{ name = "💰 Money", value = linha(abreviar(coins), dCoins), inline = true },
			{ name = "🎯 Range", value = linha(rg > 0 and abreviar(rg) or "?", dRange), inline = true },
			{ name = "🐾 Capturas", value = string.format("+%d agora\n%d na sessão", ev.capturas or 0, cap.sessao or 0), inline = true },
			{ name = "⚙️ Ligado", value = string.format("ESP %s · Captura %s · Treino %s", oo(CFG.espLigado), oo(CFG.capLigado), oo(CFG.treinoAuto)), inline = false },
			{ name = "📝 Resumo", value = resumo, inline = false },
		},
		footer = rodape(), timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
	}
	wh.coinsUlt, wh.rangeUlt, wh.ultimoWall, wh.ultimoRelatorio = coins, rg, agoraW, os.clock()
	gravarSessao()
	wh.ev = {}
	return embed
end
enviarErroWebhook = function(msg)
	if not CFG.webhookErros then return end
	wh.ev.erros = (wh.ev.erros or 0) + 1
	local chave = string.sub(msg, 1, 80)
	local agora = os.clock()
	if wh.errosVistos[chave] and agora - wh.errosVistos[chave] < 120 then return end -- mesmo erro: 1 vez a cada 2 min
	wh.errosVistos[chave] = agora
	local recentes = {}
	for _, t in ipairs(wh.errosRecentes) do if agora - t < 600 then recentes[#recentes + 1] = t end end
	wh.errosRecentes = recentes
	if #recentes >= 8 then return end -- no máx. 8 erros por 10 min
	wh.errosRecentes[#wh.errosRecentes + 1] = agora
	enfileirar({
		title = "⚠️ Erro no script", color = 0xE74C3C,
		description = "```\n" .. string.sub(msg, 1, 1500) .. "\n```",
		fields = {
			{ name = "Jogador", value = tostring(lp.DisplayName or lp.Name), inline = true },
			{ name = "Money / Range", value = abreviar(tonumber(S.coins) or 0) .. " / " .. (rangeAtual() > 0 and abreviar(rangeAtual()) or "?"), inline = true },
		},
		footer = rodape(), timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
	})
end
local function enviarRelatorioAgora(titulo, cor)
	if not urlWebhook() then registrarNotificacao("Discord: cole o link do webhook na aba Config", "erro"); return end
	enfileirar(montarRelatorio(titulo or "📊 Relatório do Bazuca", cor or 0x9B59FF))
end
local function iniciarWebhook()
	if wh.iniciado then return end
	wh.iniciado = true
	if CFG.webhookUrl == nil or CFG.webhookUrl == "" then
		local ge = type(getgenv) == "function" and getgenv() or nil
		local v = (ge and ge.BAZUCA_WEBHOOK) or shared.BAZUCA_WEBHOOK
		if type(v) == "string" then CFG.webhookUrl = v end
	end
	wh.proximo = os.clock() + CFG.webhookMin * 60
	task.spawn(function() -- envio: 1 mensagem a cada 2,5 s; 429 = espera e tenta de novo
		local falhas = 0
		while vivo do
			task.wait(1)
			local item = wh.fila[1]
			local url = urlWebhook()
			if item and url and CFG.webhookAtivo then
				local ok, info = httpPost(url, item)
				if ok then
					table.remove(wh.fila, 1)
					falhas = 0
					task.wait(1.5)
				elseif info == "429" then
					task.wait(6)
				else
					falhas = falhas + 1
					if falhas >= 3 then
						table.remove(wh.fila, 1)
						falhas = 0
						pcall(function() warn("[Bazuca] webhook falhou: " .. tostring(info)) end)
					else
						task.wait(4)
					end
				end
			elseif item and not url then
				wh.fila = {}
			end
		end
	end)
	task.spawn(function()
		local t0 = os.clock()
		while vivo and os.clock() - t0 < 25 do
			if (tonumber(S.coins) or 0) > 0 or rangeAtual() > 0 then break end
			task.wait(0.5)
		end
		local sess = lerSessao()
		if sess then
			wh.inicioWall = tonumber(sess.inicio)
			wh.coinsUlt = tonumber(sess.coinsUlt)
			wh.rangeUlt = tonumber(sess.rangeUlt)
			wh.ultimoWall = tonumber(sess.ultimo) or wh.inicioWall
		end
		if CFG.webhookAtivo and urlWebhook() then
			enfileirar(montarRelatorio(sess and "🔁 Bazuca no servidor novo" or "✅ Bazuca iniciado", 0x2ECC71))
		else
			wh.inicioWall = wh.inicioWall or os.time()
			wh.coinsUlt, wh.rangeUlt, wh.ultimoWall = tonumber(S.coins) or 0, rangeAtual(), os.time()
			gravarSessao()
		end
		local vistoSalvo = os.time()
		while vivo do
			task.wait(5)
			if os.time() - vistoSalvo >= 60 then
				vistoSalvo = os.time()
				gravarSessao()
			end
			if os.clock() >= wh.proximo then
				wh.proximo = os.clock() + math.max(1, CFG.webhookMin) * 60
				pcall(enfileirar, montarRelatorio("📊 Relatório do Bazuca", 0x9B59FF))
			end
		end
	end)
end
local boot = {}
do
local dedo = { semeado = nil, visto = {}, gasto = {}, ultimo = nil, total = 0, ultimoQuando = 0 }
local PALAVRAS_DEDO = { "boost", "finger", "hand", "pointer", "tapbtn", "tapbutton", "speedup", "speed_up" }
local EMOJIS_DEDO = { "👆", "☝", "☝️", "👇", "👉", "👈", "🫵", "✋" }
local NOMES_IGNORAR = { "shop", "index", "reward", "animal", "leave", "menu", "lucky", "invite", "detail", "backpack", "setting", "topbar", "roblox" }
local function candidatoClicavel(d)
	if d:IsA("GuiButton") then return true end
	return d:IsA("GuiObject") and d.Active == true
end
local function visivelDeVerdade(d)
	if not d:IsA("GuiObject") or not d.Visible or d.AbsoluteSize.X <= 0 then return false end
	if ehNosso(d) then return false end
	local p = d.Parent
	while p and p:IsA("GuiObject") do
		if not p.Visible then return false end
		p = p.Parent
	end
	local sg = d:FindFirstAncestorWhichIsA("ScreenGui")
	return sg ~= nil and sg.Enabled
end
local function formatoDedo(d)
	local s = d.AbsoluteSize
	if s.X < 36 or s.Y < 36 or s.X > 280 or s.Y > 280 then return false end
	local r = s.X / math.max(1, s.Y)
	return r > 0.72 and r < 1.4
end
local function nomeBloqueado(d)
	local n = d
	for _ = 1, 4 do
		if not (n and n:IsA("Instance")) then break end
		local nome = string.lower(tostring(n.Name))
		for _, p in ipairs(NOMES_IGNORAR) do
			if string.find(nome, p, 1, true) then return true end
		end
		n = n.Parent
	end
	return false
end
local function bonusDedo(d)
	local score = 0
	local n = d
	for _ = 1, 3 do
		if n and n:IsA("GuiObject") then
			local nome = string.lower(n.Name)
			for _, p in ipairs(PALAVRAS_DEDO) do if string.find(nome, p, 1, true) then score = score + 3; break end end
			n = n.Parent
		end
	end
	local textos = {}
	if d:IsA("TextButton") or d:IsA("TextLabel") then textos[#textos + 1] = d.Text end
	for _, x in ipairs(d:GetDescendants()) do
		if x:IsA("TextLabel") or x:IsA("TextButton") then textos[#textos + 1] = x.Text end
	end
	for _, t in ipairs(textos) do
		for _, e in ipairs(EMOJIS_DEDO) do if string.find(t or "", e, 1, true) then score = score + 4 end end
	end
	return score
end
local function noMiolo(d)
	local cam = Workspace.CurrentCamera
	local tela = cam and cam.ViewportSize
	if not tela or tela.X < 50 then return false end
	local c = d.AbsolutePosition + d.AbsoluteSize / 2
	return c.X > tela.X * 0.18 and c.X < tela.X * 0.82 and c.Y > tela.Y * 0.16 and c.Y < tela.Y * 0.84
end
local function clicarGui(d)
	local feito = false
	if d:IsA("GuiButton") then
		if type(firesignal) == "function" then
			feito = pcall(function() firesignal(d.MouseButton1Click) end) or feito
			pcall(function() firesignal(d.Activated) end)
		elseif type(getconnections) == "function" then
			for _, c in ipairs(getconnections(d.MouseButton1Click)) do
				pcall(function() c:Fire() end)
				feito = true
			end
		end
	end
	return feito
end
local function clicarPorToque(d) -- plano B: toque/clique real na posição do botão
	local ok, vim = pcall(function() return game:GetService("VirtualInputManager") end)
	if not ok or not vim then return false end
	local pos, tam = d.AbsolutePosition, d.AbsoluteSize
	local inset = 0
	local sg = d:FindFirstAncestorWhichIsA("ScreenGui")
	if sg and not sg.IgnoreGuiInset then
		local okI, gi = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
		if okI and gi then inset = gi.Y end
	end
	local x, y = pos.X + tam.X / 2, pos.Y + tam.Y / 2 + inset
	return pcall(function()
		vim:SendMouseButtonEvent(x, y, 0, true, game, 1)
		task.wait(0.05)
		vim:SendMouseButtonEvent(x, y, 0, false, game, 1)
	end)
end
local function iniciarDedo()
	task.spawn(function()
		while vivo do
			task.wait(0.25)
			pcall(function()
				if not CFG.treinoDedo then dedo.semeado = nil; return end
				local agora = os.clock()
				local treinando = trein.ultimoHit and agora - trein.ultimoHit < 6
				local atuais = {}
				for _, d in ipairs(playerGui:GetDescendants()) do
					if candidatoClicavel(d) and visivelDeVerdade(d) and formatoDedo(d) then atuais[d] = true end
				end
				for d in pairs(dedo.gasto) do
					if not atuais[d] then dedo.gasto[d] = nil end
				end
				if not dedo.semeado then
					dedo.semeado = true
					dedo.visto = atuais
					return
				end
				if not treinando or dedo.agindo then
					if not treinando then dedo.visto = atuais end
					return
				end
				if (agora - dedo.ultimoQuando) < 1.2 then return end
				local melhor, ms = nil, 0
				for d in pairs(atuais) do
					if not dedo.gasto[d] and not nomeBloqueado(d) then
						local novo = not dedo.visto[d]
						local bonus = bonusDedo(d)
						local miolo = noMiolo(d)
						if novo or bonus >= 4 or miolo then
							local sc = (novo and 5 or 0) + bonus + (miolo and 2 or 0)
							if sc > ms then melhor, ms = d, sc end
						end
					end
				end
				dedo.visto = atuais
				if not melhor then return end
				local pos, tam = melhor.AbsolutePosition, melhor.AbsoluteSize
				for d in pairs(atuais) do
					local c = d.AbsolutePosition + d.AbsoluteSize / 2
					if c.X >= pos.X and c.X <= pos.X + tam.X and c.Y >= pos.Y and c.Y <= pos.Y + tam.Y then
						dedo.gasto[d] = true
					end
				end
				dedo.gasto[melhor] = true
				dedo.agindo = true
				task.wait(math.max(0, CFG.dedoAtraso or 0))
				if melhor.Parent and visivelDeVerdade(melhor) then
					local f = clicarGui(melhor)
					task.wait(0.35)
					if melhor.Parent and visivelDeVerdade(melhor) then clicarPorToque(melhor) end
					dedo.total = dedo.total + 1
					dedo.ultimoQuando = os.clock()
					dedo.ultimo = melhor:GetFullName()
					evento("dedos")
					registrarNotificacao("Boost do treino: dedo clicado (" .. melhor.Name .. ")" .. (f and "" or " por toque"), "ok")
				end
				dedo.agindo = false
			end)
		end
	end)
end
local function gerarRelatorio()
	local l = {}
	l[#l + 1] = "== Bazuca diagnóstico =="
	l[#l + 1] = string.format("range=%s (%s) mundoAtual=%s barreiraJogo=%s calculada=%s marcadorZ=%s", tostring(S.range), tostring(S.rangeFonte),
		tostring(S.mundoAtual), tostring(S.rangeLimitZ), tostring(limiteCalculado(rangeAtual())), tostring(barreira.z))
	l[#l + 1] = "marcadorObj=" .. (barreira.obj and barreira.obj:GetFullName() or "nenhum") .. " invalido=" .. tostring(barreira.invalido)
	local ids = {}
	for id, v in pairs(S.bowsOwned or {}) do if v then ids[#ids + 1] = tostring(id) end end
	table.sort(ids)
	l[#l + 1] = "arcos: " .. table.concat(ids, ", ") .. " | fixo=" .. tostring(CFG.arcoPreferido) .. " | melhor=" .. tostring(melhorArco())
	l[#l + 1] = "areas: min=" .. tostring(CFG.capAreaMin) .. " max=" .. tostring(CFG.capAreaMax) .. " especies=" .. (function() local n = 0 for _ in pairs(CFG.capEspecies) do n = n + 1 end return n end)()
	l[#l + 1] = "dedo: cliques=" .. tostring(dedo and dedo.total) .. " ultimo=" .. tostring(dedo and dedo.ultimo)
	do
		local n = 0
		for _, d in ipairs(playerGui:GetDescendants()) do
			if d:IsA("GuiObject") and d.Visible and candidatoClicavel(d) and not ehNosso(d) and d.AbsoluteSize.X > 0 and n < 25 then
				n = n + 1
				local tx = d:IsA("TextButton") and d.Text or ""
				l[#l + 1] = string.format("  clicavel: %s (%s) %dx%d %s", d:GetFullName(), d.ClassName, d.AbsoluteSize.X, d.AbsoluteSize.Y, string.sub(tx, 1, 20))
			end
		end
	end
	local arr = {}
	for _, inf in ipairs(alvosInfo or {}) do arr[#arr + 1] = inf end
	table.sort(arr, function(a, b) return a.dist < b.dist end)
	for i = 1, math.min(8, #arr) do
		local inf = arr[i]
		l[#l + 1] = string.format("[%d] %s petId=%s raridade=%s mundo=%s area=%s minRange=%s z=%.1f posZ=%.1f acess=%s dist=%.0f",
			i, inf.m.Name, inf.petId, inf.rarity, tostring(inf.mundo), tostring(inf.area), tostring(inf.minRange), inf.z, inf.pos.Z, tostring(inf.acess), inf.dist)
		local at, n = {}, 0
		for k, v in pairs(inf.m:GetAttributes()) do
			n = n + 1
			if n <= 24 and #tostring(v) < 40 then at[#at + 1] = k .. "=" .. tostring(v) end
		end
		l[#l + 1] = "     attrs: " .. table.concat(at, ", ")
	end
	return table.concat(l, "\n")
end
boot.iniciarDedo = iniciarDedo
boot.gerarRelatorio = gerarRelatorio
boot.candidato = candidatoClicavel
boot.visivel = visivelDeVerdade
boot.clicarGui = clicarGui
boot.clicarPorToque = clicarPorToque
end
do
local function iniciarTreino()
	task.spawn(function()
		local ultimoChar
		while vivo do
			task.wait(0.25)
			pcall(function()
				checarMeta()
				local agora = os.clock()
				local char = lp.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local forcar = treino.forcarIr
				treino.forcarIr = false
				if char ~= ultimoChar then
					ultimoChar = char
					forcar = true
				end
				if CFG.treinoPararNaArea and CFG.treinoAuto then
					local th = type(S.nextArea) == "table" and tonumber(S.nextArea.threshold)
					local rg = rangeAtual()
					if th and th > 0 and rg > 0 then
						-- na entrada do servidor o range já pode estar acima da meta; só desliga se cruzar agora
						if not treino.rangeVisto then
							treino.rangeVisto = rg
						elseif treino.rangeVisto < th and rg >= th then
							CFG.treinoAuto = false
							pcall(UI.retema)
							pcall(agendarSalvar)
							if not treino.parouArea then
								treino.parouArea = true
								registrarNotificacao("Range da próxima área atingido (" .. tostring(S.nextArea.name or "") .. "). Treino automático desligado.", "ok")
							end
						end
						if rg > treino.rangeVisto then treino.rangeVisto = rg end
					end
				elseif not CFG.treinoPararNaArea then
					treino.parouArea = false
					treino.rangeVisto = nil
				end
				local cdCap = cooldownRestante()
				local margemCap = math.max(8, (tonumber(CFG.cacaTimeout) or 20) * 0.45)
				local hibrido = CFG.cicloHibrido and CFG.capLigado and CFG.treinoAuto and cdCap > margemCap
				if CFG.treinoAuto and root and not treino.ocupado and ((not CFG.capLigado) or hibrido) then
					local alvo = pontoTreino()
					if alvo then
						treino.alvo = alvo
						local d = (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(alvo.X, 0, alvo.Z)).Magnitude
						if d > CFG.treinoRaio then
							treino.foraDesde = treino.foraDesde or agora
							local falta = CFG.treinoVoltarApos - (agora - treino.foraDesde)
							if forcar then falta = 0 end
							if falta <= 0 then
								treino.ocupado = true
								irAoTreino()
								treino.ocupado = false
								treino.foraDesde = nil
							else
								treino.estado = string.format("fora do treino (volta em %d s)", math.ceil(falta))
							end
						else
							treino.foraDesde = nil
							treino.estado = "no treino"
						end
					end
				elseif CFG.treinoAuto and CFG.capLigado and CFG.cicloHibrido then
					treino.foraDesde = nil
					treino.estado = "pausa: voltando para a caça"
				elseif not CFG.treinoAuto then
					treino.foraDesde = nil
					treino.estado = CFG.capLigado and "Auto-Capture ligado" or "automático desligado"
				end
				if CFG.treinoUpgrade and agora >= treino.pausaUpg and agora - (treino.ultimoCheck or 0) >= 1
					and agora - treino.ultimoUpg >= CFG.treinoUpgIntervalo then
					treino.ultimoCheck = agora
					tentarUpgrade()
				end
			end)
		end
	end)
end
local function iniciarQoL()
	task.spawn(function()
		while vivo do
			task.wait(5)
			pcall(function()
				if CFG.qolAutoArco and Request then
					local b = melhorArco()
					if b and b ~= ultimoArcoAuto then
						if equiparArco(b) then ultimoArcoAuto = b end
					end
				end
			end)
		end
	end)
end
local vistosEsp = {}
local function vigiarEspecies()
	if not CFG.avisarEspecie or next(CFG.capEspecies) == nil then return end
	local agora = {}
	for _, info in ipairs(alvosInfo) do
		if especieOk(CFG.capEspecies, info.petId) and info.area >= CFG.capAreaMin and info.area <= CFG.capAreaMax then
			agora[info.m] = info
		end
	end
	for m, info in pairs(agora) do
		if not vistosEsp[m] then
			vistosEsp[m] = true
			registrarNotificacao(info.petId .. " passou na área " .. tostring(info.area), "info")
		end
	end
	for m in pairs(vistosEsp) do if not agora[m] then vistosEsp[m] = nil end end
end
local function iniciarAntiAfk()
	conectar(lp.Idled, function()
		if not CFG.antiAfk then return end
		pcall(function()
			local vu = game:GetService("VirtualUser")
			vu:CaptureController()
			vu:ClickButton2(Vector2.new())
		end)
	end)
end
local PALAVRAS_RECOMPENSA = { "claim", "collect", "resgatar", "coletar", "recompensa" }
local function iniciarRecompensa()
	local gasto, ultimo = {}, 0
	task.spawn(function()
		while vivo do
			task.wait(1.2)
			pcall(function()
				if not CFG.recompensaAuto then return end
				local agora = os.clock()
				if agora - ultimo < 6 then return end
				local atuais = {}
				for _, d in ipairs(playerGui:GetDescendants()) do
					if boot.candidato(d) and boot.visivel(d) and not ehNosso(d) then
						local s = d.AbsoluteSize
						if s.X >= 40 and s.Y >= 24 and s.X <= 420 and s.Y <= 160 then
							local nome = string.lower(d.Name .. " " .. (d:IsA("TextButton") and d.Text or ""))
							for _, x in ipairs(d:GetDescendants()) do
								if x:IsA("TextLabel") or x:IsA("TextButton") then nome = nome .. " " .. string.lower(x.Text or "") end
							end
							for _, p in ipairs(PALAVRAS_RECOMPENSA) do
								if string.find(nome, p, 1, true) then atuais[d] = true; break end
							end
						end
					end
				end
				for d in pairs(gasto) do if not atuais[d] then gasto[d] = nil end end
				for d in pairs(atuais) do
					if not gasto[d] then
						gasto[d] = true
						ultimo = agora
						boot.clicarGui(d)
						task.wait(0.2)
						if d.Parent and boot.visivel(d) then boot.clicarPorToque(d) end
						registrarNotificacao("Recompensa: botão apertado (" .. d.Name .. ")", "ok")
						return
					end
				end
			end)
		end
	end)
end
local voo = { con = nil, segurando = {} }
local function soltarParedes()
	for p, orig in pairs(voo.segurando) do
		pcall(function() if p.Parent then p.CanCollide = orig end end)
		voo.segurando[p] = nil
	end
end
local function pararMovimento()
	if voo.con then pcall(function() voo.con:Disconnect() end); voo.con = nil end
	soltarParedes()
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		local lv = root:FindFirstChild("BZ_Voo")
		if lv then lv:Destroy() end
		pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	end
	if hum then hum.PlatformStand = false end
end
local function aplicarMovimento()
	pararMovimento()
	if not (CFG.voar or CFG.atravessar) then return end
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root) then return end
	local lv
	if CFG.voar then
		hum.PlatformStand = true
		local att = root:FindFirstChild("RootAttachment")
		if not att then
			att = Instance.new("Attachment")
			att.Name = "BZ_Att"
			att.Parent = root
		end
		lv = Instance.new("LinearVelocity")
		lv.Name = "BZ_Voo"
		lv.Attachment0 = att
		lv.MaxForce = 1e6
		lv.VectorVelocity = Vector3.zero
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.Parent = root
	end
	voo.con = RunService.Heartbeat:Connect(function()
		if not vivo then return end
		char = lp.Character
		hum = char and char:FindFirstChildOfClass("Humanoid")
		root = char and char:FindFirstChild("HumanoidRootPart")
		if not (hum and root) then return end
		if CFG.pausarAoMover and os.clock() > movScriptAte and hum.MoveDirection.Magnitude > 0.2 and not CFG.voar then
			cap.pausaJogador = os.clock() + math.max(1, tonumber(CFG.pausaMoverSeg) or 4)
		end
		if CFG.voar and lv and lv.Parent then
			local cam = Workspace.CurrentCamera
			local md = hum.MoveDirection
			local speed = math.clamp(tonumber(CFG.voarVel) or 70, 10, 200)
			local vel = Vector3.zero
			if cam and md.Magnitude > 0.05 then
				local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
				local flatL, flatR = Vector3.new(look.X, 0, look.Z), Vector3.new(right.X, 0, right.Z)
				flatL = flatL.Magnitude > 0.05 and flatL.Unit or Vector3.new(0, 0, -1)
				flatR = flatR.Magnitude > 0.05 and flatR.Unit or Vector3.new(1, 0, 0)
				local dir = look * md:Dot(flatL) + right * md:Dot(flatR)
				if dir.Magnitude > 0.05 then vel = dir.Unit * speed * math.clamp(md.Magnitude, 0, 1) end
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { char }
			local chao = Workspace:Raycast(root.Position, Vector3.new(0, -6, 0), params)
			if chao and vel.Y < 0 and chao.Distance < 3.2 then vel = Vector3.new(vel.X, 0, vel.Z) end
			lv.VectorVelocity = vel
		elseif hum.PlatformStand and not CFG.voar then
			hum.PlatformStand = false
		end
		if not CFG.atravessar then soltarParedes(); return end
		local op = OverlapParams.new()
		op.FilterType = Enum.RaycastFilterType.Exclude
		op.FilterDescendantsInstances = { char }
		local okP, partes = pcall(function() return Workspace:GetPartBoundsInBox(root.CFrame, Vector3.new(5, 6, 5), op) end)
		if not okP or not partes then return end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { char }
		local chaoHit = Workspace:Raycast(root.Position, Vector3.new(0, -8, 0), rp)
		local chaoP = chaoHit and chaoHit.Instance
		local manter = {}
		for _, p in ipairs(partes) do
			if p:IsA("BasePart") and p ~= chaoP and not p:IsDescendantOf(char) then
				local dir = p.Position - root.Position
				if dir.Magnitude > 0.3 and dir.Magnitude < 10 and p.Position.Y > root.Position.Y - 2.2 then
					local hit = Workspace:Raycast(root.Position, dir.Unit * math.min(dir.Magnitude + 0.5, 8), rp)
					if hit and hit.Instance == p and math.abs(hit.Normal.Y) < 0.5 then
						if voo.segurando[p] == nil then voo.segurando[p] = p.CanCollide end
						p.CanCollide = false
						manter[p] = true
					end
				end
			end
		end
		for p, orig in pairs(voo.segurando) do
			if not manter[p] then
				pcall(function() if p.Parent then p.CanCollide = orig end end)
				voo.segurando[p] = nil
			end
		end
	end)
	conexoes[#conexoes + 1] = voo.con
end
local function iniciarMovimento()
	conectar(lp.CharacterAdded, function()
		task.wait(0.4)
		if vivo and (CFG.voar or CFG.atravessar or CFG.pausarAoMover) then aplicarMovimento() end
	end)
	if CFG.voar or CFG.atravessar or CFG.pausarAoMover then aplicarMovimento() end
end
local Lighting = game:GetService("Lighting")
local function restaurarAmbiente()
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and qol.velBase[hum] then hum.WalkSpeed = qol.velBase[hum] end
	pcall(function()
		for _, p in ipairs(Players:GetPlayers()) do
			local ch = p.Character
			if p ~= lp and ch then
				for _, d in ipairs(ch:GetDescendants()) do
					if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then d.LocalTransparencyModifier = 0 end
				end
			end
		end
	end)
	if qol.fogEnd ~= nil then
		Lighting.FogEnd = qol.fogEnd
		Lighting.FogStart = qol.fogStart or 0
		local at = Lighting:FindFirstChildOfClass("Atmosphere")
		if at and qol.dens ~= nil then at.Density = qol.dens; at.Haze = qol.haze or 0 end
		qol.fogEnd = nil
	end
end
local function aplicarJogadores()
	for _, p in ipairs(Players:GetPlayers()) do
		local ch = p.Character
		if p ~= lp and ch then
			for _, d in ipairs(ch:GetDescendants()) do
				if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then
					d.LocalTransparencyModifier = CFG.esconderPlayers and 1 or 0
				end
			end
		end
	end
end
local function aplicarNeblina()
	local at = Lighting:FindFirstChildOfClass("Atmosphere")
	if CFG.semNeblina then
		if qol.fogEnd == nil then
			qol.fogEnd = Lighting.FogEnd
			qol.fogStart = Lighting.FogStart
			if at then qol.dens, qol.haze = at.Density, at.Haze end
		end
		Lighting.FogStart = 1e6
		Lighting.FogEnd = 1e6
		if at then at.Density = 0; at.Haze = 0 end
	elseif qol.fogEnd ~= nil then
		Lighting.FogEnd = qol.fogEnd
		Lighting.FogStart = qol.fogStart or 0
		if at and qol.dens ~= nil then at.Density = qol.dens; at.Haze = qol.haze or 0 end
		qol.fogEnd = nil
	end
end
local function aplicarVelocidade()
	if CFG.voar then return end
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local quer = math.floor(tonumber(CFG.velWalk) or 16)
	if quer <= 16 then
		local base = qol.velBase[hum]
		if base and math.abs(hum.WalkSpeed - base) > 0.1 then hum.WalkSpeed = base end
		return
	end
	if not qol.velBase[hum] then qol.velBase[hum] = (hum.WalkSpeed > 0 and hum.WalkSpeed < quer) and hum.WalkSpeed or 16 end
	if math.abs(hum.WalkSpeed - quer) > 0.1 then hum.WalkSpeed = quer end
end
local function proximoArco()
	local bestId, bestS = nil, -1
	for id, v in pairs(S.bowsOwned or {}) do
		if v then
			local s = pontuacaoArco(id)
			if s > bestS then bestId, bestS = tostring(id), s end
		end
	end
	local n = bestId and string.match(bestId, "^exp_bow_(%d+)$")
	if n then return string.format("exp_bow_%d", tonumber(n) + 1) end
	n = bestId and string.match(bestId, "^bow_(%d+)$")
	if n then return string.format("bow_%02d", tonumber(n) + 1) end
	if not (S.bowsOwned and S.bowsOwned.bow_01) then return "bow_01" end
	return nil
end
local function tentarComprarArco()
	if not CFG.comprarArco or not Request then return end
	if os.clock() < qol.arcoPausa then return end
	local id = proximoArco()
	if not id or (S.bowsOwned and S.bowsOwned[id]) or qol.arcoTrava == id then return end
	local ok, res = invocar("BuyBow", { id = id })
	local msg = string.lower(ok and msgDe(res) or tostring(res))
	if ok and type(res) == "table" and res.ok == true then
		mesclarEstado(res.state)
		if S.bowsOwned and S.bowsOwned[id] then
			qol.arcoTrava = nil
			qol.arcoPausa = os.clock() + 8
			registrarNotificacao("Arco comprado: " .. id, "ok")
			return
		end
	end
	if string.find(msg, "invalid", 1, true) or string.find(msg, "unknown", 1, true) or string.find(msg, "exist", 1, true) or string.find(msg, "not found", 1, true) then
		qol.arcoTrava = id
		registrarNotificacao("Não existe arco depois de " .. id .. ". Compra automática parou nessa linha.", "info")
		return
	end
	qol.arcoPausa = os.clock() + 30
	if os.clock() >= qol.arcoAviso then
		qol.arcoAviso = os.clock() + 180
		registrarNotificacao("Próximo arco (" .. id .. ") ainda não disponível.", "info")
	end
end
local function iniciarExtras()
	conectar(lp.CharacterAdded, function()
		task.wait(0.3)
		aplicarVelocidade()
	end)
	pcall(function()
		local overlay = game:GetService("CoreGui"):WaitForChild("RobloxPromptGui", 8):WaitForChild("promptOverlay", 8)
		conectar(overlay.ChildAdded, function(c)
			if c.Name ~= "ErrorPrompt" or not vivo or not CFG.voltarSozinho then return end
			if os.clock() < (qol.voltaEm or 0) then return end
			qol.voltaEm = os.clock() + 25
			registrarNotificacao("O jogo caiu. Entrando de novo...", "aviso")
			task.wait(1.2)
			if vivo and CFG.voltarSozinho then
				pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, lp) end)
			end
		end)
	end)
	task.spawn(function()
		while vivo do
			task.wait(1)
			pcall(function()
				if CFG.revezar and not qol.metaAvisou then
					local agora = os.clock()
					if qol.faseAte <= 0 then
						qol.fase = "caca"
						qol.faseAte = agora + math.max(1, tonumber(CFG.minCaca) or 10) * 60
						CFG.capLigado, CFG.treinoAuto = true, false
						pcall(UI.retema)
						registrarNotificacao("Revezamento: caçando por " .. math.floor(CFG.minCaca) .. " min", "info")
					elseif agora >= qol.faseAte then
						if qol.fase == "caca" then
							qol.fase = "treino"
							qol.faseAte = agora + math.max(1, tonumber(CFG.minTreino) or 10) * 60
							CFG.capLigado, CFG.treinoAuto = false, true
							treino.forcarIr = true
							registrarNotificacao("Revezamento: treinando por " .. math.floor(CFG.minTreino) .. " min", "info")
						else
							qol.fase = "caca"
							qol.faseAte = agora + math.max(1, tonumber(CFG.minCaca) or 10) * 60
							CFG.capLigado, CFG.treinoAuto = true, false
							registrarNotificacao("Revezamento: caçando por " .. math.floor(CFG.minCaca) .. " min", "info")
						end
						pcall(UI.retema)
					end
				elseif not CFG.revezar then
					qol.faseAte = 0
				end
				tentarComprarArco()
				if CFG.esconderPlayers or qol.jogadoresLimpos then
					aplicarJogadores()
					qol.jogadoresLimpos = CFG.esconderPlayers
				end
				aplicarNeblina()
			end)
		end
	end)
	conectar(RunService.Heartbeat, function()
		if not vivo then return end
		aplicarVelocidade()
		if CFG.semNeblina then aplicarNeblina() end
	end)
end
boot.iniciarTreino = iniciarTreino
boot.iniciarQoL = iniciarQoL
boot.vigiar = vigiarEspecies
boot.antiAfk = iniciarAntiAfk
boot.recompensa = iniciarRecompensa
boot.parar = pararMovimento
boot.aplicar = aplicarMovimento
boot.mover = iniciarMovimento
boot.extras = iniciarExtras
boot.restaurar = restaurarAmbiente
end
local THEMES = {
	Ametista = { bg = Color3.fromRGB(13, 16, 22), bgDeep = Color3.fromRGB(8, 10, 14), side = Color3.fromRGB(22, 27, 36),
		card = Color3.fromRGB(30, 36, 48), stroke = Color3.fromRGB(96, 165, 250), acc = Color3.fromRGB(147, 197, 253),
		txt = Color3.fromRGB(241, 245, 249), mut = Color3.fromRGB(148, 163, 184), ok = Color3.fromRGB(52, 211, 153),
		aviso = Color3.fromRGB(251, 191, 36), erro = Color3.fromRGB(251, 113, 133) },
	Sangue = { bg = Color3.fromRGB(22, 10, 14), bgDeep = Color3.fromRGB(12, 6, 8), side = Color3.fromRGB(32, 14, 18),
		card = Color3.fromRGB(48, 22, 28), stroke = Color3.fromRGB(248, 113, 113), acc = Color3.fromRGB(254, 165, 165),
		txt = Color3.fromRGB(255, 241, 242), mut = Color3.fromRGB(214, 168, 174), ok = Color3.fromRGB(52, 211, 153),
		aviso = Color3.fromRGB(251, 191, 36), erro = Color3.fromRGB(239, 68, 68) },
	Cyber = { bg = Color3.fromRGB(8, 16, 28), bgDeep = Color3.fromRGB(5, 10, 18), side = Color3.fromRGB(12, 24, 40),
		card = Color3.fromRGB(16, 36, 58), stroke = Color3.fromRGB(34, 211, 238), acc = Color3.fromRGB(125, 211, 252),
		txt = Color3.fromRGB(236, 254, 255), mut = Color3.fromRGB(153, 198, 214), ok = Color3.fromRGB(52, 211, 153),
		aviso = Color3.fromRGB(251, 191, 36), erro = Color3.fromRGB(248, 113, 113) },
	Ouro = { bg = Color3.fromRGB(20, 16, 10), bgDeep = Color3.fromRGB(12, 10, 6), side = Color3.fromRGB(32, 26, 14),
		card = Color3.fromRGB(48, 38, 22), stroke = Color3.fromRGB(250, 204, 21), acc = Color3.fromRGB(253, 224, 71),
		txt = Color3.fromRGB(254, 252, 232), mut = Color3.fromRGB(209, 193, 150), ok = Color3.fromRGB(52, 211, 153),
		aviso = Color3.fromRGB(251, 146, 60), erro = Color3.fromRGB(248, 113, 113) },
}
local TEMA = {}
local function carregarTema(nome)
	local t = THEMES[nome] or THEMES.Ametista
	for k, v in pairs(t) do TEMA[k] = v end
end
carregarTema("Ametista")
local F_SEMI, F_BOLD, F_BLACK = Enum.Font.GothamSemibold, Enum.Font.GothamBold, Enum.Font.GothamBlack
local function criar(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = pai
	return o
end
local function canto(o, r) criar("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local painelRef, guiRef
local pontoSalvo
local fecharScript -- definido no BOOTSTRAP
local function construirUI()
	carregarTema(CFG.tema)
	local binders = {}
	local function ligar(fn) binders[#binders + 1] = fn; pcall(fn) end
	local function retema() for _, fn in ipairs(binders) do pcall(fn) end end
	UI.retema = retema
	local function mudou() pcall(agendarSalvar) end
	local gui = criar("ScreenGui", { Name = "MX_Bazuca", ResetOnSpawn = false, DisplayOrder = 10001,
		IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	guiRef = gui
	local function vp()
		local a = gui.AbsoluteSize
		if a.X > 0 and a.Y > 0 then return a end
		local c = Workspace.CurrentCamera
		return c and c.ViewportSize or Vector2.new(800, 600)
	end
	local MINY = 56 -- abaixo da barra superior do Roblox (menu, chat, mochila, engrenagem)
	local main = criar("Frame", { Name = "Painel", Size = UDim2.fromOffset(CFG.panelW, CFG.panelH), BackgroundTransparency = CFG.uiAlpha,
		BorderSizePixel = 0, Active = true, ClipsDescendants = true, ZIndex = 10 }, gui)
	painelRef = main
	canto(main, 18)
	local mainStroke = criar("UIStroke", { Thickness = 1.15, Transparency = 0.15 }, main)
	local escala = criar("UIScale", { Scale = 1 }, main)
	local grad = criar("UIGradient", { Rotation = 135 }, main)
	local layout = function() end -- layout responsivo: definido no fim (depende das abas)
	local function caber()
		local v = vp()
		local s = escala.Scale
		CFG.panelW = math.clamp(math.min(CFG.panelW, (v.X - 16) / s), 330, 780)
		CFG.panelH = math.clamp(math.min(CFG.panelH, (v.Y - MINY - 8) / s), 240, 540)
		main.Size = UDim2.fromOffset(CFG.panelW, CFG.panelH)
	end
	local function fit()
		local v = vp()
		local s = math.clamp(math.min((v.X - 16) / CFG.panelW, (v.Y - MINY - 8) / CFG.panelH), 0.75, 1.15)
		escala.Scale = s
		caber()
		return s
	end
	local function limitesPos(w, h)
		local v = vp()
		local visX = math.min(110, w * 0.4)
		local visY = math.min(44 * escala.Scale, h)
		return -(w - visX), v.X - visX, MINY, math.max(MINY, v.Y - visY)
	end
	local function posicionar(modo)
		local v = vp()
		local w, h = CFG.panelW * escala.Scale, CFG.panelH * escala.Scale
		local x, y
		if modo == "salvo" and CFG.posX >= 0 and CFG.posY >= 0 then
			x, y = CFG.posX * v.X, CFG.posY * v.Y
		elseif modo == "manter" then
			local p = main.AbsolutePosition
			x, y = p.X, p.Y
		else
			x, y = (v.X - w) / 2, MINY + 4
		end
		local minX, maxX, minY, maxY = limitesPos(w, h)
		if modo ~= "manter" then y = math.max(y, MINY) end -- posição inicial fica abaixo da barra do Roblox
		x = math.clamp(x, minX, maxX)
		y = math.clamp(y, minY, maxY)
		main.AnchorPoint = Vector2.new(0, 0)
		main.Position = UDim2.fromScale(x / v.X, y / v.Y)
	end
	if CFG.uiEscala > 0 then
		escala.Scale = math.clamp(CFG.uiEscala, 0.7, 1.3)
		caber()
	else
		fit()
	end
	posicionar("salvo")
	local arrasto
	conectar(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
		if arrasto then return end
		caber()
		layout()
		local p, v = main.AbsolutePosition, vp()
		local w, h = CFG.panelW * escala.Scale, CFG.panelH * escala.Scale
		local minX, maxX, minY, maxY = limitesPos(w, h)
		if p.X < minX - 2 or p.X > maxX + 2 or p.Y < minY - 2 or p.Y > maxY + 2 then
			posicionar("manter")
		end
	end)
	local header = criar("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 0.05, BorderSizePixel = 0, ZIndex = 13, Active = true }, main)
	local logo = criar("TextLabel", { Size = UDim2.fromOffset(32, 32), Position = UDim2.new(0, 10, 0.5, -16), Text = "BZ",
		Font = F_BLACK, TextSize = 12, ZIndex = 14 }, header)
	canto(logo, 10)
	local logoStroke = criar("UIStroke", { Thickness = 0, Transparency = 1 }, logo)
	local titulo = criar("TextLabel", { Size = UDim2.new(1, -200, 0, 22), Position = UDim2.fromOffset(50, 6), BackgroundTransparency = 1,
		Font = F_BLACK, Text = "Bazuca", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 14 }, header)
	local subtitulo = criar("TextLabel", { Size = UDim2.new(1, -200, 0, 14), Position = UDim2.fromOffset(50, 28), BackgroundTransparency = 1,
		Font = F_SEMI, Text = "abas embaixo · arraste esta faixa", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 14 }, header)
	local abrirMenuPrincipal, abrirBusca -- definidos depois dos menus
	local acoesHeader = criar("Frame", { Size = UDim2.new(0, 0, 0, 26), AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0), BackgroundTransparency = 1, ZIndex = 15 }, header)
	criar("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, acoesHeader)
	local function btnHeader(txt, ordem, w, cb)
		local b = criar("TextButton", { Size = UDim2.fromOffset(w, 26), LayoutOrder = ordem, Font = F_BOLD, Text = txt,
			TextSize = 11, ZIndex = 15, BorderSizePixel = 0 }, acoesHeader)
		canto(b, 6)
		b.Activated:Connect(function() pcall(cb) end)
		ligar(function() b.BackgroundColor3 = TEMA.card; b.TextColor3 = TEMA.txt end)
		return b
	end
	local function aplicarEscala(s)
		escala.Scale = math.clamp(s, 0.7, 1.3)
		CFG.uiEscala = escala.Scale
		caber()
		layout()
		posicionar("manter")
		mudou()
	end
	btnHeader("🔍", 1, 32, function() if abrirBusca then abrirBusca() end end)
	btnHeader("–", 3, 30, function() main.Visible = false end)
	btnHeader("X", 4, 30, function() if fecharScript then fecharScript() end end)
	local area = criar("Frame", { Size = UDim2.new(1, -16, 1, -112), Position = UDim2.fromOffset(8, 54), BackgroundTransparency = 1, ZIndex = 13 }, main)
	local barraAbas = criar("Frame", { Size = UDim2.new(1, 0, 0, 52), Position = UDim2.new(0, 0, 1, -52), BorderSizePixel = 0, ZIndex = 20 }, main)
	local barraLinha = criar("Frame", { Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, ZIndex = 21 }, barraAbas)
	local function iniciarArrasto(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			arrasto = { ini = Vector2.new(i.Position.X, i.Position.Y), pos = main.AbsolutePosition, ok = false }
		end
	end
	header.InputBegan:Connect(iniciarArrasto)
	conectar(UserInputService.InputChanged, function(i)
		if not arrasto then return end
		if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
		local dedo = Vector2.new(i.Position.X, i.Position.Y)
		local d = dedo - arrasto.ini
		if not arrasto.ok then
			if d.Magnitude < 14 then return end
			if d.Magnitude > 90 then -- toque no celular às vezes manda a posição 0 e o painel pulava para o topo
				arrasto.ini = dedo
				arrasto.pos = main.AbsolutePosition
				return
			end
			arrasto.ok = true
		end
		local v = vp()
		local w, h = CFG.panelW * escala.Scale, CFG.panelH * escala.Scale
		local minX, maxX, minY, maxY = limitesPos(w, h)
		local nx = math.clamp(arrasto.pos.X + (dedo.X - arrasto.ini.X), minX, maxX)
		local ny = math.clamp(arrasto.pos.Y + (dedo.Y - arrasto.ini.Y), minY, maxY)
		main.Position = UDim2.fromScale(nx / v.X, ny / v.Y)
	end)
	conectar(UserInputService.InputEnded, function(i)
		if arrasto and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			local moveu = arrasto.ok
			arrasto = nil
			if moveu then
				local v, p = vp(), main.AbsolutePosition
				CFG.posX, CFG.posY = p.X / v.X, p.Y / v.Y
				mudou()
			end
		end
	end)
	local alca = criar("TextButton", { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -30, 1, -80), BackgroundTransparency = 1, Text = "◢",
		Font = F_BOLD, TextSize = 15, ZIndex = 25 }, main)
	do
		local est
		alca.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				est = { p0 = Vector2.new(i.Position.X, i.Position.Y), w = CFG.panelW, h = CFG.panelH }
			end
		end)
		conectar(UserInputService.InputChanged, function(i)
			if est and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local v, p = vp(), main.AbsolutePosition
				local d = (Vector2.new(i.Position.X, i.Position.Y) - est.p0) / escala.Scale
				local maxW = math.min(780, (v.X - p.X - 4) / escala.Scale)
				local maxH = math.min(540, (v.Y - p.Y - 4) / escala.Scale)
				CFG.panelW = math.clamp(est.w + d.X, 330, math.max(330, maxW))
				CFG.panelH = math.clamp(est.h + d.Y, 240, math.max(240, maxH))
				main.Size = UDim2.fromOffset(CFG.panelW, CFG.panelH)
				layout()
			end
		end)
		conectar(UserInputService.InputEnded, function(i)
			if est and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
				est = nil
				mudou()
			end
		end)
	end
	ligar(function()
		main.BackgroundColor3 = TEMA.bg
		if not CFG.uiRgb then mainStroke.Color = TEMA.stroke end
		grad.Color = ColorSequence.new(TEMA.bg, TEMA.bgDeep)
		header.BackgroundColor3 = TEMA.bgDeep
		logo.BackgroundColor3 = TEMA.acc; logo.TextColor3 = TEMA.bgDeep; logoStroke.Color = TEMA.acc
		titulo.TextColor3 = TEMA.txt
		subtitulo.TextColor3 = TEMA.mut
		barraAbas.BackgroundColor3 = TEMA.bgDeep
		barraLinha.BackgroundColor3 = TEMA.stroke
		alca.TextColor3 = TEMA.acc
	end)
	local paginas, botoesAba, todosCards, linhas, abaTexto, abas = {}, {}, {}, {}, {}, {}
	local function textoAba(nome)
		return abaTexto[nome] or nome
	end
	local abaAtual = "Início"
	local abaPonto = {}
	local function pintarAba(nome, b)
		local on = abaAtual == nome
		local lbl, ind, ponto = b:FindFirstChild("Nome"), b:FindFirstChild("Ind"), b:FindFirstChild("Ponto")
		if lbl then
			lbl.Text = textoAba(nome)
			lbl.TextColor3 = on and TEMA.bgDeep or TEMA.mut
		end
		if ind then ind.Visible = on; ind.BackgroundColor3 = on and TEMA.bgDeep or TEMA.acc end
		if ponto then ponto.Visible = abaPonto[nome] == true; ponto.BackgroundColor3 = TEMA.ok end
		b.BackgroundColor3 = on and TEMA.acc or TEMA.bgDeep
		b.BackgroundTransparency = on and 0 or 1
	end
	local function mostrar(nome)
		abaAtual = nome
		CFG.ultimaAba = nome
		for n, p in pairs(paginas) do p.scroll.Visible = (n == nome) end
		if paginas[nome] then paginas[nome].scroll.CanvasPosition = Vector2.new(0, 0) end
		for n, b in pairs(botoesAba) do pintarAba(n, b) end
	end
	local function criarAba(nome)
		abas[#abas + 1] = nome
		local curto = (nome == "Ajustes") and "Ajuste" or nome
		local b = criar("TextButton", { BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 21, BorderSizePixel = 0 }, barraAbas)
		canto(b, 8)
		local ind = criar("Frame", { Name = "Ind", Size = UDim2.new(0.4, 0, 0, 3), Position = UDim2.new(0.3, 0, 0, 4), BorderSizePixel = 0, ZIndex = 22, Visible = false }, b)
		canto(ind, 2)
		local ponto = criar("Frame", { Name = "Ponto", Size = UDim2.fromOffset(5, 5), Position = UDim2.new(0.5, 10, 0, 8), BorderSizePixel = 0, ZIndex = 22, Visible = false }, b)
		canto(ponto, 3)
		criar("TextLabel", { Name = "Nome", Size = UDim2.new(1, -2, 0, 16), Position = UDim2.new(0, 1, 1, -20), BackgroundTransparency = 1,
			Font = F_BOLD, Text = curto, TextSize = 10, ZIndex = 22, TextTruncate = Enum.TextTruncate.AtEnd }, b)
		botoesAba[nome] = b
		abaTexto[nome] = curto
		local sc = criar("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 14 }, area)
		criar("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
		criar("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingBottom = UDim.new(0, 16) }, sc)
		local pg = { scroll = sc, fila = nil, ordem = 0, nome = nome }
		paginas[nome] = pg
		b.Activated:Connect(function() mostrar(nome) end)
		ligar(function()
			sc.ScrollBarImageColor3 = TEMA.stroke
			pintarAba(nome, b)
		end)
		return pg
	end
	local COLS = 1
	local function regSecao(pg, f)
		local s = pg.secAtual
		if s then s.itens[#s.itens + 1] = f; f.Visible = not s.fechada end
	end
	local function slot(pg, altura, cheio, meia)
		if pg.secAtual and pg.secAtual.body then
			pg.fila = nil
			pg.ordem = pg.ordem + 1
			local f = criar("Frame", { Size = UDim2.new(1, 0, 0, altura), BackgroundTransparency = 1, LayoutOrder = pg.ordem, ZIndex = 15 }, pg.secAtual.body)
			return f, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0)
		end
		if COLS == 1 and not meia then cheio = true end
		if cheio then
			pg.fila = nil
			pg.ordem = pg.ordem + 1
			local f = criar("Frame", { Size = UDim2.new(1, 0, 0, altura), BackgroundTransparency = 1, LayoutOrder = pg.ordem }, pg.scroll)
			linhas[#linhas + 1] = f
			regSecao(pg, f)
			return f, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0)
		end
		if (not pg.fila) or pg.fila.n >= 2 or pg.fila.h ~= altura then
			pg.ordem = pg.ordem + 1
			local f = criar("Frame", { Size = UDim2.new(1, 0, 0, altura), BackgroundTransparency = 1, LayoutOrder = pg.ordem }, pg.scroll)
			linhas[#linhas + 1] = f
			regSecao(pg, f)
			pg.fila = { frame = f, n = 0, h = altura }
		end
		pg.fila.n = pg.fila.n + 1
		local pos = (pg.fila.n == 1) and UDim2.new(0, 0, 0, 0) or UDim2.new(0.5, 4, 0, 0)
		return pg.fila.frame, UDim2.new(0.5, -4, 1, 0), pos
	end
	local function achatar(pg, card, st, estilo)
		if not (pg.secAtual and pg.secAtual.body) then return end
		local div = criar("Frame", { Size = UDim2.new(1, -12, 0, 1), Position = UDim2.new(0, 6, 1, -1), BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = 16 }, card)
		ligar(function()
			if estilo == "primario" then
				card.BackgroundColor3 = TEMA.acc
				card.TextColor3 = TEMA.bgDeep
				card.BackgroundTransparency = 0
			else
				card.BackgroundTransparency = 1
			end
			if st then st.Transparency = 1 end
			div.BackgroundColor3 = TEMA.stroke
		end)
	end
	local function registrar(card, texto, pg)
		todosCards[#todosCards + 1] = { card = card, texto = texto, titulo = string.lower(texto), pg = pg, sec = pg and pg.secAtual }
	end
	local modalAtual
	local function fecharModal()
		if modalAtual then pcall(function() modalAtual:Destroy() end); modalAtual = nil end
	end
	local function abrirModal(c)
		fecharModal()
		local v = vp()
		local multi = (c.modo == "multi")
		local fundo = criar("TextButton", { Name = "MX_Modal", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.5, Text = "", AutoButtonColor = false, ZIndex = 200 }, gui)
		modalAtual = fundo
		local topo = 72
		local W = math.clamp(v.X - 28, 260, 380)
		local H = math.clamp(v.Y - topo - 16, 200, 460)
		local caixa = criar("Frame", { Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(v.X * 0.5, topo),
			BackgroundColor3 = TEMA.bg, BorderSizePixel = 0, Active = true, ZIndex = 201 }, fundo)
		canto(caixa, 14)
		criar("UIStroke", { Color = TEMA.stroke, Thickness = 1.6 }, caixa)
		local tituloLbl = criar("TextLabel", { Size = UDim2.new(1, -52, 0, 34), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1, Text = c.titulo,
			Font = F_BLACK, TextSize = 13, TextColor3 = TEMA.acc, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 202 }, caixa)
		local sel, alterado, avisou, apenasMarcadas = {}, false, false, false
		for _, it in ipairs(c.itens) do if it.marcado then sel[it.id] = true end end
		local function contar() local n = 0; for _ in pairs(sel) do n = n + 1 end; return n end
		local btnConcluir, btnVisiveis, chip
		local montar
		local function atualizarCabecalho()
			if not multi then return end
			local n = contar()
			tituloLbl.Text = c.titulo .. " · " .. (n == 0 and "todas" or (n .. " marcada" .. (n > 1 and "s" or "")))
			if btnConcluir then btnConcluir.Text = n > 0 and ("Concluir (" .. n .. ")") or "Concluir" end
		end
		local filtroTxt = ""
		local function visiveis()
			local out = {}
			for _, it in ipairs(c.itens) do
				local hay = string.lower(tostring(it.texto) .. " " .. tostring(it.sub or ""))
				if (filtroTxt == "" or string.find(hay, filtroTxt, 1, true)) and (not apenasMarcadas or sel[it.id]) then out[#out + 1] = it end
			end
			return out
		end
		local function atualizarBotaoVisiveis()
			if not btnVisiveis then return end
			local vis = visiveis()
			local todos = #vis > 0
			for _, it in ipairs(vis) do if not sel[it.id] then todos = false end end
			btnVisiveis.Text = todos and "Desmarcar visíveis" or "Marcar visíveis"
		end
		local function tentarFechar()
			if multi and alterado and not avisou then
				avisou = true
				registrarNotificacao("Há seleções não aplicadas. Toque em Concluir (ou toque fora de novo para descartar).", "info")
				if btnConcluir then
					local orig = btnConcluir.BackgroundColor3
					btnConcluir.BackgroundColor3 = Color3.new(1, 1, 1)
					TweenService:Create(btnConcluir, TweenInfo.new(0.6), { BackgroundColor3 = orig }):Play()
				end
				return
			end
			fecharModal()
		end
		fundo.Activated:Connect(tentarFechar)
		local fechar = criar("TextButton", { Size = UDim2.fromOffset(28, 24), Position = UDim2.new(1, -36, 0, 5), Text = "X", Font = F_BOLD,
			TextSize = 13, BackgroundColor3 = TEMA.card, TextColor3 = TEMA.txt, BorderSizePixel = 0, ZIndex = 203 }, caixa)
		canto(fechar, 6)
		fechar.Activated:Connect(tentarFechar)
		local yTopo = 36
		local dica = c.dica or (multi and "Toque para marcar. Nada marcado = todas." or nil)
		if dica then
			criar("TextLabel", { Size = UDim2.new(1, -24, 0, 16), Position = UDim2.fromOffset(12, yTopo), BackgroundTransparency = 1, Text = dica,
				Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = TEMA.mut, TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 202 }, caixa)
			yTopo = yTopo + 20
		end
		local caixaFiltro
		if c.filtro then
			local linha = criar("Frame", { Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, yTopo), BackgroundTransparency = 1, ZIndex = 202 }, caixa)
			caixaFiltro = criar("TextBox", { Size = UDim2.new(1, multi and -122 or -34, 1, 0), PlaceholderText = "Buscar", Text = "",
				ClearTextOnFocus = false, Font = F_SEMI, TextSize = 13, TextColor3 = TEMA.txt, PlaceholderColor3 = TEMA.mut,
				BackgroundColor3 = TEMA.card, BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 202 }, linha)
			canto(caixaFiltro, 8)
			criar("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }, caixaFiltro)
			local limpar = criar("TextButton", { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, multi and -116 or -30, 0, 1),
				Text = "×", Font = F_BOLD, TextSize = 16, BackgroundTransparency = 1, TextColor3 = TEMA.mut, ZIndex = 204 }, linha)
			limpar.Activated:Connect(function() caixaFiltro.Text = "" end)
			if multi then
				chip = criar("TextButton", { Size = UDim2.fromOffset(84, 30), Position = UDim2.new(1, -84, 0, 0), Text = "Só marcadas", Font = F_BOLD,
					TextSize = 10, BackgroundColor3 = TEMA.card, TextColor3 = TEMA.txt, BorderSizePixel = 0, ZIndex = 203 }, linha)
				canto(chip, 8)
				chip.Activated:Connect(function()
					apenasMarcadas = not apenasMarcadas
					chip.BackgroundColor3 = apenasMarcadas and TEMA.acc or TEMA.card
					chip.TextColor3 = apenasMarcadas and TEMA.bgDeep or TEMA.txt
					montar()
				end)
			end
			yTopo = yTopo + 36
		end
		local rodapeH = multi and 40 or 0
		local lista = criar("ScrollingFrame", { Size = UDim2.new(1, -24, 1, -(yTopo + rodapeH + 10)), Position = UDim2.fromOffset(12, yTopo),
			BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = TEMA.stroke,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 202 }, caixa)
		criar("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, lista)
		local vazio = criar("TextLabel", { Size = UDim2.new(1, -24, 0, 40), Position = UDim2.fromOffset(12, yTopo + 20), BackgroundTransparency = 1,
			Text = "Nada encontrado", Font = F_SEMI, TextSize = 12, TextColor3 = TEMA.mut, Visible = false, ZIndex = 203 }, caixa)
		local marcaCor = TEMA.card:Lerp(TEMA.stroke, 0.35)
		montar = function()
			local posScroll = lista.CanvasPosition
			for _, ch in ipairs(lista:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
			local n, ordem, ultimoGrupo = 0, 0, nil
			for _, it in ipairs(visiveis()) do
				n = n + 1
				if it.grupo and it.grupo ~= ultimoGrupo then
					ultimoGrupo = it.grupo
					ordem = ordem + 1
					criar("TextLabel", { LayoutOrder = ordem, Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = string.upper(it.grupo),
						Font = F_BOLD, TextSize = 10, TextColor3 = TEMA.acc, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 203 }, lista)
				end
				ordem = ordem + 1
				local b = criar("TextButton", { LayoutOrder = ordem, Size = UDim2.new(1, 0, 0, it.sub and 42 or 34), BorderSizePixel = 0,
					Text = "", AutoButtonColor = false, ZIndex = 203 }, lista)
				canto(b, 8)
				local st = criar("UIStroke", { Color = TEMA.ok, Thickness = 1.3 }, b)
				criar("TextLabel", { Size = UDim2.new(1, -44, 0, it.sub and 20 or 34), Position = UDim2.fromOffset(10, it.sub and 3 or 0),
					BackgroundTransparency = 1, Text = tostring(it.texto), Font = F_BOLD, TextSize = 12, TextColor3 = it.cor or TEMA.txt,
					TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 204 }, b)
				if it.sub then
					criar("TextLabel", { Size = UDim2.new(1, -44, 0, 16), Position = UDim2.fromOffset(10, 22), BackgroundTransparency = 1,
						Text = tostring(it.sub), Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = TEMA.mut,
						TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 204 }, b)
				end
				local ck = criar("TextLabel", { Size = UDim2.fromOffset(30, 26), Position = UDim2.new(1, -38, 0.5, -13), BackgroundTransparency = 1,
					Font = F_BLACK, TextSize = 11, TextColor3 = TEMA.ok, ZIndex = 204, Text = "" }, b)
				local function visual()
					local m = (multi and sel[it.id]) or (c.modo == "single" and it.marcado)
					b.BackgroundColor3 = m and marcaCor or TEMA.card
					st.Transparency = m and 0.15 or 1
					ck.Text = m and "OK" or ""
				end
				visual()
				b.Activated:Connect(function()
					if multi then
						sel[it.id] = (not sel[it.id]) or nil
						alterado = true
						avisou = false
						if apenasMarcadas then montar() else visual() end
						atualizarCabecalho()
						atualizarBotaoVisiveis()
					elseif c.modo == "single" then
						fecharModal()
						if c.aoEscolher then pcall(c.aoEscolher, it.id) end
					else
						fecharModal()
						if it.fn then pcall(it.fn) elseif c.aoEscolher then pcall(c.aoEscolher, it.id) end
					end
				end)
			end
			vazio.Text = (apenasMarcadas and filtroTxt == "") and "Nenhuma espécie marcada" or "Nada encontrado"
			vazio.Visible = (n == 0)
			task.defer(function() if lista.Parent then lista.CanvasPosition = posScroll end end)
			atualizarBotaoVisiveis()
		end
		if multi then
			local rod = criar("Frame", { Size = UDim2.new(1, -24, 0, 30), Position = UDim2.new(0, 12, 1, -38), BackgroundTransparency = 1, ZIndex = 202 }, caixa)
			criar("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4) }, rod)
			local function bt(txt, largura, primario, fn)
				local b = criar("TextButton", { Size = UDim2.new(largura, -3, 1, 0), BackgroundColor3 = primario and TEMA.acc or TEMA.card, BorderSizePixel = 0,
					Text = txt, Font = F_BOLD, TextSize = 11, TextColor3 = primario and TEMA.bgDeep or TEMA.txt, ZIndex = 203 }, rod)
				canto(b, 8)
				b.Activated:Connect(fn)
				return b
			end
			btnVisiveis = bt("Marcar visíveis", 0.4, false, function()
				local vis = visiveis()
				local todos = #vis > 0
				for _, it in ipairs(vis) do if not sel[it.id] then todos = false end end
				for _, it in ipairs(vis) do sel[it.id] = (not todos) or nil end
				alterado = true
				avisou = false
				montar()
				atualizarCabecalho()
			end)
			bt("Limpar", 0.25, false, function()
				sel = {}
				alterado = true
				avisou = false
				montar()
				atualizarCabecalho()
			end)
			btnConcluir = bt("Concluir", 0.35, true, function()
				fecharModal()
				if c.aoConfirmar then pcall(c.aoConfirmar, sel) end
			end)
		end
		if caixaFiltro then
			local versao = 0
			caixaFiltro:GetPropertyChangedSignal("Text"):Connect(function()
				versao = versao + 1
				local minha = versao
				task.delay(0.12, function()
					if minha == versao and modalAtual == fundo then
						filtroTxt = string.lower(caixaFiltro.Text or "")
						montar()
					end
				end)
			end)
		end
		atualizarCabecalho()
		montar()
	end
	local function itensEspecies(setTbl)
		local por = {}
		for _, md in pairs(meta) do
			local e = por[md.petId]
			if not e then por[md.petId] = { rarity = md.rarity, area = md.area, mundo = md.mundo }
			elseif md.area < e.area then e.area = md.area end
		end
		local arr = {}
		for nome, e in pairs(por) do
			arr[#arr + 1] = { id = nome, texto = nome, sub = e.rarity, grupo = nomeArea(e.mundo, e.area), cor = CORES[e.rarity] or TEMA.txt,
				marcado = setTbl[nome] == true, a = e.area, r = RAR_IDX[e.rarity] or 0 }
		end
		table.sort(arr, function(x, y)
			if x.a ~= y.a then return x.a < y.a end
			if x.r ~= y.r then return x.r < y.r end
			return x.texto < y.texto
		end)
		return arr
	end
	local function secao(pg, texto, fechadoPadrao)
		local chave = pg.nome .. "/" .. texto
		local fechada = fechadoPadrao == true
		if type(CFG.secoesFechadas) == "table" and CFG.secoesFechadas[chave] ~= nil then fechada = CFG.secoesFechadas[chave] == true end
		pg.secAtual = nil
		pg.fila = nil
		pg.ordem = pg.ordem + 1
		local wrap = criar("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, LayoutOrder = pg.ordem, ZIndex = 14 }, pg.scroll)
		canto(wrap, 14)
		local st = criar("UIStroke", { Thickness = 1, Transparency = 0.35 }, wrap)
		criar("UIListLayout", { Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder }, wrap)
		local head = criar("TextButton", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Font = F_BOLD, TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, ZIndex = 15, LayoutOrder = 1, BorderSizePixel = 0 }, wrap)
		criar("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 10) }, head)
		local body = criar("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			Visible = not fechada, ZIndex = 15, LayoutOrder = 2, BorderSizePixel = 0 }, wrap)
		criar("UIListLayout", { Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder }, body)
		criar("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4) }, body)
		local sec = { itens = {}, fechada = fechada, body = body }
		local function ref()
			head.Text = (sec.fechada and "▸   " or "▾   ") .. texto
			body.Visible = not sec.fechada
		end
		head.Activated:Connect(function()
			sec.fechada = not sec.fechada
			if type(CFG.secoesFechadas) ~= "table" then CFG.secoesFechadas = {} end
			CFG.secoesFechadas[chave] = sec.fechada
			ref()
			mudou()
		end)
		ligar(function()
			wrap.BackgroundColor3 = TEMA.side
			wrap.BackgroundTransparency = 0
			st.Color = TEMA.stroke
			head.TextColor3 = TEMA.txt
		end)
		sec.ref = ref
		ref()
		pg.secAtual = sec
	end
	local function solto(pg)
		pg.secAtual = nil
		pg.fila = nil
	end
	local function nota(pg, texto)
		pg.ordem = pg.ordem + 1
		pg.fila = nil
		local destino = (pg.secAtual and pg.secAtual.body) or pg.scroll
		local l = criar("TextLabel", { Size = UDim2.new(1, -16, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = texto,
			Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = pg.ordem, ZIndex = 15 }, destino)
		criar("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6) }, l)
		if not pg.secAtual then regSecao(pg, l) end
		ligar(function() l.TextColor3 = TEMA.mut end)
		return l
	end
	local function toggle(pg, label, tbl, chave, aoMudar)
		local pai, tam, pos = slot(pg, 46, false)
		local card = criar("TextButton", { Size = tam, Position = pos, Text = "", AutoButtonColor = false, BackgroundTransparency = 0.04,
			BorderSizePixel = 0, ZIndex = 15 }, pai)
		canto(card, 12)
		local st = criar("UIStroke", { Thickness = 1.2 }, card)
		local lbl = criar("TextLabel", { Size = UDim2.new(1, -54, 1, 0), Position = UDim2.fromOffset(9, 0), BackgroundTransparency = 1, Font = F_SEMI,
			Text = label, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 }, card)
		local trilho = criar("Frame", { Size = UDim2.fromOffset(36, 18), Position = UDim2.new(1, -44, 0.5, -9), ZIndex = 16, BorderSizePixel = 0 }, card)
		canto(trilho, 9)
		local bola = criar("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 17, BorderSizePixel = 0 }, trilho)
		canto(bola, 7)
		local ultimo = nil
		ligar(function()
			local on = tbl[chave] == true
			card.BackgroundColor3 = TEMA.card
			lbl.TextColor3 = TEMA.txt
			st.Color = on and TEMA.ok or TEMA.stroke
			st.Transparency = on and 0.1 or 0.65
			trilho.BackgroundColor3 = on and TEMA.ok or TEMA.bgDeep
			local alvoPos = on and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
			if ultimo == nil then
				bola.Position = alvoPos
			elseif ultimo ~= on then
				TweenService:Create(bola, TweenInfo.new(0.15), { Position = alvoPos }):Play()
			end
			ultimo = on
		end)
		card.Activated:Connect(function()
			tbl[chave] = not (tbl[chave] == true)
			retema()
			if aoMudar then pcall(aoMudar, tbl[chave]) end
			mudou()
		end)
		achatar(pg, card, st)
		registrar(card, label, pg)
	end
	local function acao(pg, label, fn, estilo, confirmar)
		local pai, tam, pos = slot(pg, 46, false)
		local card = criar("TextButton", { Size = tam, Position = pos, BackgroundTransparency = 0.04, Font = F_BOLD, Text = label, TextSize = 12,
			TextWrapped = true, ZIndex = 15, BorderSizePixel = 0 }, pai)
		canto(card, 12)
		local st = criar("UIStroke", { Transparency = 0.35 }, card)
		ligar(function()
			local cor = (estilo == "perigo" and TEMA.erro) or TEMA.acc
			if estilo == "primario" then
				card.BackgroundColor3 = TEMA.acc; card.TextColor3 = TEMA.bgDeep; card.BackgroundTransparency = 0.05
			else
				card.BackgroundColor3 = TEMA.card; card.TextColor3 = cor
			end
			st.Color = cor
		end)
		local armado = false
		card.Activated:Connect(function()
			if confirmar and not armado then
				armado = true
				card.Text = "Toque de novo p/ confirmar"
				task.delay(3, function()
					armado = false
					if card.Parent then card.Text = label end
				end)
				return
			end
			armado = false
			card.Text = label
			local ok, e = pcall(fn)
			if not ok then registrarNotificacao("Erro: " .. tostring(e), "erro") end
		end)
		if pg.secAtual and estilo ~= "primario" then
			card.TextXAlignment = Enum.TextXAlignment.Left
			criar("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }, card)
		end
		achatar(pg, card, st, estilo)
		registrar(card, label, pg)
		return card
	end
	local function ciclo(pg, label, tbl, chave, opcoes, aoMudar)
		local pai, tam, pos = slot(pg, 46, false)
		local card = criar("TextButton", { Size = tam, Position = pos, Text = "", AutoButtonColor = false, BackgroundTransparency = 0.04,
			BorderSizePixel = 0, ZIndex = 15 }, pai)
		canto(card, 12)
		local st = criar("UIStroke", { Transparency = 0.5 }, card)
		local lbl = criar("TextLabel", { Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(9, 0), BackgroundTransparency = 1, Font = F_SEMI,
			Text = label, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 }, card)
		local val = criar("TextLabel", { Size = UDim2.new(0.46, -8, 0, 26), Position = UDim2.new(0.52, 0, 0.5, -13), Font = F_BOLD,
			Text = "", TextSize = 11, ZIndex = 16, BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd }, card)
		canto(val, 6)
		ligar(function()
			card.BackgroundColor3 = TEMA.card; st.Color = TEMA.stroke; lbl.TextColor3 = TEMA.txt
			val.BackgroundColor3 = TEMA.bgDeep; val.TextColor3 = TEMA.acc; val.Text = tostring(tbl[chave]) .. "  ▾"
		end)
		card.Activated:Connect(function()
			local itens = {}
			for _, o in ipairs(opcoes) do itens[#itens + 1] = { id = o, texto = tostring(o), marcado = (tbl[chave] == o) } end
			abrirModal({ titulo = label, modo = "single", itens = itens, aoEscolher = function(id)
				tbl[chave] = id
				retema()
				if aoMudar then pcall(aoMudar, id) end
				mudou()
			end })
		end)
		achatar(pg, card, st)
		registrar(card, label, pg)
	end
	local function itensAreas(atual, modo)
		local mundo = S.mundoAtual or 1
		local maxA = 20
		for _, inf in ipairs(alvosInfo or {}) do if inf.mundo == mundo and inf.area > maxA then maxA = inf.area end end
		local arr = {}
		if modo == "max" then
			arr[#arr + 1] = { id = 99, texto = "Sem limite", sub = "qualquer área", marcado = atual >= 99 }
		end
		for a = 1, maxA do
			local sub = (modo == "max") and ("até a área " .. a) or (a == 1 and "todas as áreas" or ("de " .. a .. " em diante"))
			arr[#arr + 1] = { id = a, texto = nomeArea(mundo, a), sub = sub, marcado = math.floor(atual) == a }
		end
		return arr
	end
	local function seletorEspecies(pg, label, setTbl, aoMudar)
		local pai, tam = slot(pg, 46, true)
		local card = criar("TextButton", { Size = tam, Text = "", AutoButtonColor = false, BackgroundTransparency = 0.04, BorderSizePixel = 0, ZIndex = 15 }, pai)
		canto(card, 12)
		local st = criar("UIStroke", { Transparency = 0.5 }, card)
		local lbl = criar("TextLabel", { Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(9, 0), BackgroundTransparency = 1, Font = F_SEMI,
			Text = label, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 }, card)
		local val = criar("TextLabel", { Size = UDim2.new(0.46, -8, 0, 26), Position = UDim2.new(0.52, 0, 0.5, -13), Font = F_BOLD,
			Text = "", TextSize = 11, ZIndex = 16, BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd }, card)
		canto(val, 6)
		ligar(function()
			local n = 0
			for _ in pairs(setTbl) do n = n + 1 end
			card.BackgroundColor3 = TEMA.card; st.Color = TEMA.stroke; lbl.TextColor3 = TEMA.txt
			val.BackgroundColor3 = TEMA.bgDeep; val.TextColor3 = TEMA.acc
			val.Text = (n == 0 and "Todas" or (n .. " marcada" .. (n > 1 and "s" or ""))) .. "  ▾"
		end)
		card.Activated:Connect(function()
			local itens = itensEspecies(setTbl)
			if #itens == 0 then registrarNotificacao("A lista de espécies ainda está carregando. Tente de novo em instantes.", "info"); return end
			abrirModal({ titulo = label, modo = "multi", filtro = "Filtrar espécie (ex.: zebra, camelo)", itens = itens, aoConfirmar = function(sel)
				for k in pairs(setTbl) do setTbl[k] = nil end
				for k in pairs(sel) do setTbl[k] = true end
				retema()
				if aoMudar then pcall(aoMudar) end
				mudou()
			end })
		end)
		achatar(pg, card, st)
		registrar(card, label, pg)
	end
	local function campoTexto(pg, label, tbl, chave, dica)
		local pai, tam = slot(pg, 46, true)
		local card = criar("Frame", { Size = tam, BackgroundTransparency = 0.04, ZIndex = 15, BorderSizePixel = 0 }, pai)
		canto(card, 12)
		local st = criar("UIStroke", { Transparency = 0.5 }, card)
		local lbl = criar("TextLabel", { Size = UDim2.new(0.3, 0, 1, 0), Position = UDim2.fromOffset(9, 0), BackgroundTransparency = 1, Font = F_SEMI,
			Text = label, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 }, card)
		local caixa = criar("TextBox", { Size = UDim2.new(0.66, -8, 0, 28), Position = UDim2.new(0.32, 0, 0.5, -14), Font = F_BOLD, Text = "",
			PlaceholderText = dica, TextSize = 10, ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 16, BorderSizePixel = 0 }, card)
		canto(caixa, 6)
		local function mostrar()
			local v = tostring(tbl[chave] or "")
			caixa.Text = v == "" and "" or ("..." .. string.sub(v, -10))
		end
		mostrar()
		caixa.Focused:Connect(function() caixa.Text = tostring(tbl[chave] or "") end)
		caixa.FocusLost:Connect(function()
			local t = string.gsub(caixa.Text, "%s+", "")
			if t == "" then tbl[chave] = ""
			elseif not string.find(t, "^%.%.%.") then tbl[chave] = t end
			mudou()
			mostrar()
		end)
		achatar(pg, card, st)
		ligar(function()
			card.BackgroundColor3 = TEMA.card; st.Color = TEMA.stroke; lbl.TextColor3 = TEMA.txt
			caixa.BackgroundColor3 = TEMA.bgDeep; caixa.TextColor3 = TEMA.acc; caixa.PlaceholderColor3 = TEMA.mut
		end)
		registrar(card, label, pg)
	end
	local function seletorValor(pg, label, getTexto, getItens, aplicar)
		local pai, tam, pos = slot(pg, 46, false)
		local card = criar("TextButton", { Size = tam, Position = pos, Text = "", AutoButtonColor = false, BackgroundTransparency = 0.04,
			BorderSizePixel = 0, ZIndex = 15 }, pai)
		canto(card, 12)
		local st = criar("UIStroke", { Transparency = 0.5 }, card)
		local lbl = criar("TextLabel", { Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(9, 0), BackgroundTransparency = 1, Font = F_SEMI,
			Text = label, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 }, card)
		local val = criar("TextLabel", { Size = UDim2.new(0.46, -8, 0, 26), Position = UDim2.new(0.52, 0, 0.5, -13), Font = F_BOLD,
			Text = "", TextSize = 11, ZIndex = 16, BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd }, card)
		canto(val, 6)
		ligar(function()
			card.BackgroundColor3 = TEMA.card; st.Color = TEMA.stroke; lbl.TextColor3 = TEMA.txt
			val.BackgroundColor3 = TEMA.bgDeep; val.TextColor3 = TEMA.acc; val.Text = getTexto() .. "  ▾"
		end)
		card.Activated:Connect(function()
			abrirModal({ titulo = label, modo = "single", filtro = nil, itens = getItens(), aoEscolher = function(id)
				aplicar(id)
				retema()
				mudou()
			end })
		end)
		achatar(pg, card, st)
		registrar(card, label, pg)
	end
	local function slider(pg, label, tbl, chave, minV, maxV, passo, fmt, aoMudar)
		local pai, tam = slot(pg, 56, true)
		local card = criar("Frame", { Size = tam, BackgroundTransparency = 0.04, ZIndex = 15, BorderSizePixel = 0 }, pai)
		canto(card, 12)
		local st = criar("UIStroke", { Transparency = 0.55 }, card)
		local lbl = criar("TextLabel", { Size = UDim2.new(0.5, -9, 0, 22), Position = UDim2.fromOffset(9, 4), BackgroundTransparency = 1, Font = F_SEMI,
			Text = label, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 16 }, card)
		local val = criar("TextLabel", { Size = UDim2.new(0.5, -72, 0, 22), Position = UDim2.new(0.5, 0, 0, 4), BackgroundTransparency = 1, Font = F_BOLD,
			TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 16 }, card)
		local function mini(txt, x)
			local b = criar("TextButton", { Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, x, 0, 4), Text = txt, Font = F_BOLD, TextSize = 14,
				ZIndex = 17, BorderSizePixel = 0, AutoButtonColor = true }, card)
			canto(b, 6)
			return b
		end
		local bMenos, bMais = mini("-", -62), mini("+", -34)
		local barra = criar("TextButton", { Size = UDim2.new(1, -18, 0, 14), Position = UDim2.fromOffset(9, 34), Text = "", AutoButtonColor = false,
			ZIndex = 16, BorderSizePixel = 0 }, card)
		canto(barra, 7)
		local fill = criar("Frame", { ZIndex = 17, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0) }, barra)
		canto(fill, 7)
		local function visual()
			local v = tonumber(tbl[chave]) or minV
			fill.Size = UDim2.fromScale(math.clamp((v - minV) / (maxV - minV), 0, 1), 1)
			val.Text = fmt and fmt(v) or tostring(v)
		end
		ligar(function()
			card.BackgroundColor3 = TEMA.card; st.Color = TEMA.stroke; lbl.TextColor3 = TEMA.txt
			val.TextColor3 = TEMA.acc; barra.BackgroundColor3 = TEMA.bgDeep; fill.BackgroundColor3 = TEMA.acc
			for _, b in ipairs({ bMenos, bMais }) do b.BackgroundColor3 = TEMA.bgDeep; b.TextColor3 = TEMA.acc end
			visual()
		end)
		local function definir(v)
			tbl[chave] = math.clamp(math.floor(v * 100 + 0.5) / 100, minV, maxV)
			visual()
			if aoMudar then pcall(aoMudar, tbl[chave]) end
		end
		bMenos.Activated:Connect(function() definir((tonumber(tbl[chave]) or minV) - passo); mudou() end)
		bMais.Activated:Connect(function() definir((tonumber(tbl[chave]) or minV) + passo); mudou() end)
		local ativo = false
		local function aplicar(x)
			local pct = math.clamp((x - barra.AbsolutePosition.X) / math.max(barra.AbsoluteSize.X, 1), 0, 1)
			definir(math.floor((minV + pct * (maxV - minV)) / passo + 0.5) * passo)
		end
		barra.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				ativo = true
				aplicar(i.Position.X)
			end
		end)
		conectar(UserInputService.InputChanged, function(i)
			if ativo and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then aplicar(i.Position.X) end
		end)
		conectar(UserInputService.InputEnded, function(i)
			if ativo and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
				ativo = false
				mudou()
			end
		end)
		achatar(pg, card, st)
		registrar(card, label, pg)
	end
	local function infoCard(pg, texto)
		local dentro = pg.secAtual and pg.secAtual.body
		local pai = slot(pg, 0, true)
		pai.AutomaticSize = Enum.AutomaticSize.Y
		local l = criar("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = dentro and 1 or 0.04, Text = texto,
			Font = F_SEMI, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 15, BorderSizePixel = 0 }, pai)
		if not dentro then canto(l, 12) end
		criar("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, l)
		local st = (not dentro) and criar("UIStroke", { Transparency = 0.5 }, l) or nil
		ligar(function()
			l.TextColor3 = TEMA.txt
			if st then l.BackgroundColor3 = TEMA.card; st.Color = TEMA.stroke end
		end)
		return l
	end
	local function kpi(pg, titulo)
		local pai, tam, pos = slot(pg, 54, false, true)
		local card = criar("Frame", { Size = tam, Position = pos, BackgroundTransparency = 0.04, ZIndex = 15, BorderSizePixel = 0 }, pai)
		canto(card, 12)
		local st = criar("UIStroke", { Transparency = 0.5 }, card)
		local t = criar("TextLabel", { Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 1, Text = titulo,
			Font = F_SEMI, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 }, card)
		local v = criar("TextLabel", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(8, 22), BackgroundTransparency = 1, Text = "-",
			Font = F_BLACK, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 16 }, card)
		ligar(function() card.BackgroundColor3 = TEMA.card; st.Color = TEMA.stroke; t.TextColor3 = TEMA.mut; v.TextColor3 = TEMA.acc end)
		return v
	end
	local gradesRar = {}
	local function gradeRaridades(pg, tbl)
		local pai = slot(pg, 0, true)
		pai.AutomaticSize = Enum.AutomaticSize.Y
		local g = criar("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, pai)
		criar("UIGridLayout", { CellSize = UDim2.new(0.333, -4, 0, 28), CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder }, g)
		local btns = {}
		local function ref()
			for nome, b in pairs(btns) do
				local on = tbl[nome] ~= false
				b.BackgroundColor3 = on and TEMA.card or TEMA.bgDeep
				b.TextColor3 = on and (CORES[nome] or TEMA.txt) or TEMA.mut
				b.BackgroundTransparency = on and 0.15 or 0.4
			end
		end
		local function addBtn(nome)
			if btns[nome] then return end
			local b = criar("TextButton", { LayoutOrder = RAR_IDX[nome] or #RARIDADES, BorderSizePixel = 0, Font = F_BOLD, TextSize = 10, Text = nome, AutoButtonColor = false, ZIndex = 15 }, g)
			canto(b, 7)
			btns[nome] = b
			b.Activated:Connect(function() tbl[nome] = not (tbl[nome] ~= false); ref(); mudou() end)
			ref()
		end
		for _, nome in ipairs(RARIDADES) do addBtn(nome) end
		gradesRar[#gradesRar + 1] = addBtn
		ligar(ref)
		acao(pg, "Todas", function() for _, n in ipairs(RARIDADES) do tbl[n] = true end ref(); mudou() end)
		acao(pg, "Nenhuma", function() for _, n in ipairs(RARIDADES) do tbl[n] = false end ref(); mudou() end)
		local idx = 0
		acao(pg, "Raridade mínima > (toque p/ subir)", function()
			idx = idx % #RARIDADES + 1
			for i, n in ipairs(RARIDADES) do tbl[n] = (i >= idx) end
			ref(); mudou()
			registrarNotificacao("Raridade mínima: " .. RARIDADES[idx], "info")
		end)
	end
	UI.novaRaridade = function(n) for _, f in ipairs(gradesRar) do pcall(f, n) end end
	local pgInicio = criarAba("Início")
	local pgCap = criarAba("Caça")
	local pgTreino = criarAba("Treino")
	local pgEsp = criarAba("ESP")
	local pgQol = criarAba("Arcos")
	local pgCfg = criarAba("Ajustes")
	local pgLog = criarAba("Log")
	local cacaInfo
	secao(pgInicio, "Agora")
	toggle(pgInicio, "Auto-Capture", CFG, "capLigado", function(on) cap.falhas = 0; if on then registrarNotificacao("Auto-Capture ligado", "info") end end)
	toggle(pgInicio, "ESP de alvos", CFG, "espLigado", espForcar)
	acao(pgInicio, "Equipar melhor arco", function()
		local b = melhorArco()
		if b then equiparArco(b) else registrarNotificacao("Nenhum arco bow_NN encontrado", "erro") end
	end)
	local function panico()
		CFG.espLigado, CFG.capLigado, CFG.qolAutoArco, CFG.espTracer, CFG.capIgnorarLimite = false, false, false, false, false
		CFG.espMeusPets, CFG.voar, CFG.atravessar, CFG.revezar, CFG.comprarArco = false, false, false, false, false
		CFG.velWalk = 16
		retema()
		espForcar()
		pcall(boot.parar)
		task.spawn(function() if Request then invocar("SetAiming", false) end end)
		registrarNotificacao("PÂNICO: tudo desligado", "erro")
	end
	acao(pgInicio, "PÂNICO (desliga tudo)", panico, "perigo")
	secao(pgInicio, "Movimento")
	toggle(pgInicio, "Voar", CFG, "voar", function(on)
		boot.aplicar()
		registrarNotificacao(on and "Voo ligado: o analógico segue a câmera" or "Voo desligado", "info")
	end)
	slider(pgInicio, "Velocidade do voo", CFG, "voarVel", 20, 180, 10, function(v) return math.floor(v) .. " studs/s" end)
	slider(pgInicio, "Velocidade ao andar", CFG, "velWalk", 16, 120, 4, function(v) return v <= 16 and "normal" or (math.floor(v) .. "") end)
	toggle(pgInicio, "Atravessar parede", CFG, "atravessar", function(on)
		boot.aplicar()
		registrarNotificacao(on and "Paredes liberadas. O chão continua sólido." or "Colisão de parede normal", "info")
	end)
	nota(pgInicio, "No voo, empurre o analógico olhando para cima ou para baixo. Atravessar não fura o chão nem deixa o voo descer através dele.")
	solto(pgInicio)
	local resumoInfo = infoCard(pgInicio, "Resumo: aguardando...")
	local areaInfo = infoCard(pgInicio, "Próxima área: aguardando...")
	local placarInfo = infoCard(pgInicio, "Placar: aguardando...")
	local kCap = kpi(pgInicio, "Capturas (sessão)")
	local kTaxa = kpi(pgInicio, "Taxa de acerto")
	local kRange = kpi(pgInicio, "Range / limite Z")
	local kCd = kpi(pgInicio, "Cooldown")
	local kAlvos = kpi(pgInicio, "Alvos acessíveis")
	local kCoins = kpi(pgInicio, "Coins")
	local kEstado = kpi(pgInicio, "Estado do Auto-Capture")
	local kProx = kpi(pgInicio, "Próximo alvo")
	local histInfo = infoCard(pgInicio, "Últimas capturas: (nenhuma)")
	secao(pgEsp, "Status")
	local espInfo = infoCard(pgEsp, "ESP: ...")
	acao(pgEsp, "Desligar TODOS os ESPs", function()
		CFG.espLigado, CFG.espMeusPets, CFG.espTracer = false, false, false
		retema(); espForcar(); mudou()
		registrarNotificacao("Todos os ESPs desligados", "info")
	end, "perigo")
	acao(pgEsp, "Limpar filtros do ESP", function()
		for k in pairs(CFG.espEspecies) do CFG.espEspecies[k] = nil end
		CFG.espUnicos = false
		CFG.espAreaMin, CFG.espAreaMax = 1, 99
		for _, n in ipairs(RARIDADES) do CFG.raridadesEsp[n] = true end
		retema(); espForcar(); mudou()
		registrarNotificacao("Filtros do ESP limpos", "ok")
	end)
	secao(pgEsp, "Ligar / desligar")
	toggle(pgEsp, "ESP de alvos (animais)", CFG, "espLigado", espForcar)
	toggle(pgEsp, "Cortar além do marcador MAX RANGE", CFG, "usarMarcador")
	toggle(pgEsp, "ESP dos meus pets", CFG, "espMeusPets", espForcar)
	toggle(pgEsp, "Tracer (linhas)", CFG, "espTracer", espForcar)
	toggle(pgEsp, "1 por espécie", CFG, "espUnicos", espForcar)
	toggle(pgEsp, "Destacar o próximo alvo do Auto-Capture 🎯", CFG, "espDestacarProximo", espForcar)
	secao(pgEsp, "Texto do marcador", true)
	toggle(pgEsp, "Modo compacto", CFG, "espCompacto")
	toggle(pgEsp, "Nome da raridade", CFG, "espRaridade")
	toggle(pgEsp, "Área e MinRange", CFG, "espArea")
	toggle(pgEsp, "Distância", CFG, "espDistancia")
	secao(pgEsp, "Limites", true)
	ciclo(pgEsp, "Quem aparece primeiro", CFG, "espOrdem", { "Distância", "Raridade" }, espForcar)
	slider(pgEsp, "Alcance (da câmera)", CFG, "espAlcanceMax", 50, 6000, 50, function(v) return math.floor(v) .. " studs" end)
	slider(pgEsp, "Máx. de marcações", CFG, "espMaxItens", 4, 120, 1, function(v) return tostring(math.floor(v)) end)
	slider(pgEsp, "Máx. de contornos", CFG, "espMaxHighlight", 0, 40, 1, function(v) return tostring(math.floor(v)) end)
	seletorValor(pgEsp, "Mostrar a partir da área", function() return nomeArea(S.mundoAtual, math.floor(CFG.espAreaMin)) end,
		function() return itensAreas(CFG.espAreaMin) end, function(id) CFG.espAreaMin = id end)
	secao(pgEsp, "Filtros")
	seletorEspecies(pgEsp, "Espécies no ESP", CFG.espEspecies, espForcar)
	gradeRaridades(pgEsp, CFG.raridadesEsp)
	secao(pgCap, "Auto-Capture")
	toggle(pgCap, "Atirar sozinho", CFG, "capLigado", function(on) cap.falhas = 0; cap.pausaAte = 0; if on then registrarNotificacao("Auto-Capture ligado", "info") end end)
	toggle(pgCap, "Ciclo caça + treino no cooldown", CFG, "cicloHibrido")
	nota(pgCap, "Com o treino automático ligado: no cooldown longo vai ao dummy. Quando falta pouco tempo, volta sozinho para a linha de caça.")
	nota(pgCap, "Automático: só alvos dentro do seu range e da barreira MAX RANGE (calculada pelo seu range), evitando os que estão saindo da lane. Fluxo: zona de caça → mira → captura → cooldown → RetryHunt (SHOOT AGAIN).")
	local capDiag = infoCard(pgCap, "Diagnóstico: aguardando...")
	secao(pgCap, "Zona de caça", true)
	cacaInfo = infoCard(pgCap, "Ponto de caça: nenhum salvo ainda")
	toggle(pgCap, "Ir sozinho até a zona de caça", CFG, "cacaAuto")
	ciclo(pgCap, "Como ir até lá", CFG, "cacaModo", { "Andar", "Teleporte" })
	acao(pgCap, "Ir ao ponto de caça agora", function() task.spawn(irAteCaca, true) end)
	acao(pgCap, "Salvar onde estou agora", function()
		local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not root then registrarNotificacao("Personagem não encontrado", "erro"); return end
		local p = root.Position
		CFG.cacaPonto = { x = p.X, y = p.Y, z = p.Z }
		registrarNotificacao(string.format("Ponto de caça salvo: %.0f, %.0f, %.0f", p.X, p.Y, p.Z), "ok")
		mudou()
	end)
	slider(pgCap, "Tempo máx. para chegar", CFG, "cacaTimeout", 5, 40, 1, function(v) return math.floor(v) .. " s" end)
	nota(pgCap, "Em 'Andar' o personagem caminha até o ponto. 'Teleporte' pula direto. Use 'Salvar onde estou agora' parado depois da linha vermelha.")
	secao(pgCap, "Escolha do alvo")
	ciclo(pgCap, "Prioridade", CFG, "capPrioridade", { "Raridade", "Mais perto", "Menor área" })
	seletorValor(pgCap, "Capturar a partir da área", function() return nomeArea(S.mundoAtual, math.floor(CFG.capAreaMin)) end,
		function() return itensAreas(CFG.capAreaMin) end, function(id) CFG.capAreaMin = id end)
	seletorValor(pgCap, "Capturar até a área", function()
		return CFG.capAreaMax >= 99 and "Sem limite" or nomeArea(S.mundoAtual, math.floor(CFG.capAreaMax))
	end, function() return itensAreas(CFG.capAreaMax, "max") end, function(id) CFG.capAreaMax = id end)
	seletorEspecies(pgCap, "Espécies a capturar", CFG.capEspecies)
	toggle(pgCap, "Avisar quando a espécie passar", CFG, "avisarEspecie")
	toggle(pgCap, "Se não achar, qualquer espécie", CFG, "capFallbackQualquer")
	toggle(pgCap, "Só o que falta no índice", CFG, "capSoFaltantes")
	slider(pgCap, "Máx. por espécie (0 = sem limite)", CFG, "capMaxPorEspecie", 0, 20, 1, function(v) return (v or 0) <= 0 and "sem limite" or tostring(math.floor(v)) end)
	local ordemInfo = infoCard(pgCap, "Ordem de espécie: nenhuma.")
	acao(pgCap, "Colocar espécie no topo da ordem", function()
		local itens = itensEspecies({})
		if #itens == 0 then registrarNotificacao("A lista de espécies ainda está carregando. Tente de novo em instantes.", "info"); return end
		abrirModal({ titulo = "Prioridade de espécie", modo = "single", filtro = "Filtrar espécie", itens = itens, aoEscolher = function(id)
			if type(CFG.capOrdemEspecie) ~= "table" then CFG.capOrdemEspecie = {} end
			for i, nome in ipairs(CFG.capOrdemEspecie) do
				if nome == id then table.remove(CFG.capOrdemEspecie, i); break end
			end
			table.insert(CFG.capOrdemEspecie, 1, id)
			retema(); mudou()
		end })
	end)
	acao(pgCap, "Limpar ordem de espécie", function() CFG.capOrdemEspecie = {}; retema(); mudou() end)
	secao(pgCap, "Depois da captura")
	toggle(pgCap, "Pular animação de captura (experimental)", CFG, "capPularAnim")
	nota(pgCap, "Esconde as telas grandes (trevos, LUCKY, SIZE) que aparecem após capturar. O RetryHunt continua automático; o servidor só espera o cooldown.")
	secao(pgCap, "Quando parar", true)
	toggle(pgCap, "Parar ao capturar mutação", CFG, "pararMutacao")
	toggle(pgCap, "Parar ao capturar tamanho grande", CFG, "pararTamanho")
	toggle(pgCap, "Pausar se eu mexer no personagem", CFG, "pausarAoMover", function() boot.aplicar() end)
	slider(pgCap, "Pausa depois que eu mexer", CFG, "pausaMoverSeg", 1, 20, 1, function(v) return math.floor(v) .. " s" end)
	toggle(pgCap, "Trocar de servidor sem alvo", CFG, "hopSemAlvo")
	slider(pgCap, "Minutos sem alvo para trocar", CFG, "hopMinutos", 1, 15, 1, function(v) return math.floor(v) .. " min" end)
	nota(pgCap, "Mutação e tamanho só são conhecidos depois do tiro. Tamanho grande: Large, Huge, Giant e parecidos. A troca de servidor usa a área e as espécies que você marcou.")
	secao(pgCap, "Meta da sessão", true)
	ciclo(pgCap, "Parar após ganhar coins", CFG, "metaCoins", { "off", "100K", "500K", "1M", "5M", "10M", "50M" }, function() qol.metaAvisou = false end)
	ciclo(pgCap, "Parar após ganhar range", CFG, "metaRange", { "off", "1K", "5K", "25K", "100K", "500K" }, function() qol.metaAvisou = false end)
	nota(pgCap, "O ganho conta a partir do momento em que o script abriu, não do total da conta. Ao bater a meta, caça, treino e revezamento desligam. O limite de capturas continua em Ritmo e segurança.")
	secao(pgCap, "Ritmo e segurança", true)
	slider(pgCap, "Delay extra após o cooldown", CFG, "capDelayExtra", 0, 5, 0.1, function(v) return string.format("%.1f s", v) end)
	slider(pgCap, "Parar após N capturas (0 = nunca)", CFG, "capLimite", 0, 500, 5, function(v) return v == 0 and "nunca" or tostring(math.floor(v)) end)
	secao(pgCap, "Ferramentas", true)
	acao(pgCap, "Copiar diagnóstico (barreira, arcos, alvos)", function()
		task.spawn(function()
			local txt = boot.gerarRelatorio()
			if type(setclipboard) == "function" then pcall(setclipboard, txt) end
			if type(writefile) == "function" then pcall(writefile, "BazukaDiag.txt", txt) end
			print(txt)
			registrarNotificacao("Diagnóstico copiado (e salvo em BazukaDiag.txt)", "ok")
		end)
	end)
	acao(pgCap, "Zerar contadores", function()
		cap.sessao, cap.tiros, cap.acertos, cap.falhas = 0, 0, 0, 0
		cap.historico, cap.placarMut, cap.placarSize, cap.placarRar = {}, {}, {}, {}
	end)
	secao(pgCap, "Raridades a capturar")
	gradeRaridades(pgCap, CFG.raridadesCap)
	secao(pgTreino, "Ir ao dummy")
	toggle(pgTreino, "Ir ao treino automaticamente", CFG, "treinoAuto", function(on) if on then treino.forcarIr = true; treino.parouArea = false; treino.rangeVisto = nil end end)
	toggle(pgTreino, "Parar ao atingir a próxima área", CFG, "treinoPararNaArea")
	ciclo(pgTreino, "Como ir ao treino", CFG, "treinoModo", { "Teleporte", "Andar" })
	slider(pgTreino, "Distância que conta como fora do círculo", CFG, "treinoRaio", 2, 20, 1, function(v) return math.floor(v) .. " studs" end)
	slider(pgTreino, "Voltar ao treino após ficar fora", CFG, "treinoVoltarApos", 1, 60, 1, function(v) return math.floor(v) .. " s" end)
	acao(pgTreino, "Ir ao treino agora", function() task.spawn(function() irAoTreino(true) end) end)
	acao(pgTreino, "Calibrar: estou no círculo agora", calibrarTreino)
	secao(pgTreino, "Revezar caça e treino")
	toggle(pgTreino, "Revezar sozinho", CFG, "revezar", function(on)
		qol.faseAte = 0
		registrarNotificacao(on and "Revezamento ligado: começa pela caça" or "Revezamento desligado", "info")
	end)
	slider(pgTreino, "Minutos caçando", CFG, "minCaca", 1, 60, 1, function(v) return math.floor(v) .. " min" end)
	slider(pgTreino, "Minutos treinando", CFG, "minTreino", 1, 60, 1, function(v) return math.floor(v) .. " min" end)
	nota(pgTreino, "Na caça o treino desliga. No treino a caça desliga e o personagem vai ao dummy. Não use junto com o ciclo do cooldown se quiser os minutos certinhos.")
	secao(pgTreino, "Boost do dedo")
	toggle(pgTreino, "Clicar sozinho no dedo", CFG, "treinoDedo")
	slider(pgTreino, "Atraso antes de clicar", CFG, "dedoAtraso", 0, 2, 0.1, function(v) return string.format("%.1f s", v) end)
	nota(pgTreino, "O 👆 aparece em qualquer lugar durante o treino. Clica quando surge e de novo só quando some e volta.")
	secao(pgTreino, "Upgrade da placa")
	toggle(pgTreino, "Upgrade automático do dummy", CFG, "treinoUpgrade")
	slider(pgTreino, "Intervalo entre tentativas", CFG, "treinoUpgIntervalo", 2, 30, 1, function(v) return math.floor(v) .. " s" end)
	nota(pgTreino, "Só tenta com dinheiro e perto da placa. Se já estiver no máximo, para sozinho e não manda aviso.")
	solto(pgTreino)
	local treinoInfo = infoCard(pgTreino, "Treino: aguardando...")
	local trackerInfo = infoCard(pgTreino, "Treino: aguardando...")
	secao(pgQol, "Arco")
	toggle(pgQol, "Auto-equipar melhor arco", CFG, "qolAutoArco")
	toggle(pgQol, "Comprar o próximo arco", CFG, "comprarArco")
	nota(pgQol, "Tenta o arco numerado seguinte ao seu melhor. Se faltar dinheiro ou range, espera e tenta de novo. Não inventa preço.")
	acao(pgQol, "Equipar melhor agora", function()
		local b = melhorArco()
		if b then equiparArco(b) else registrarNotificacao("Nenhum arco bow_NN encontrado", "erro") end
	end)
	nota(pgQol, "Toque no nome para equipar. FIXAR trava o arco que o automático vai usar.")
	pgQol.ordem = pgQol.ordem + 1; pgQol.fila = nil
	local arcosFrame = criar("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = pgQol.ordem, ZIndex = 15 }, pgQol.secAtual.body)
	criar("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, arcosFrame)
	secao(pgCfg, "Sessão", true)
	toggle(pgCfg, "Notificações da sessão", CFG, "qolNotificar")
	toggle(pgCfg, "Auto-salvar config", CFG, "qolAutoSalvar", function(on) if on then salvarConfig() end end)
	toggle(pgCfg, "Anti-AFK", CFG, "antiAfk")
	toggle(pgCfg, "Coletar recompensa sozinho", CFG, "recompensaAuto")
	nota(pgCfg, "Anti-AFK impede o chute por ficar parado. A recompensa aperta o botão de Claim/Coletar quando ele aparece na tela.")
	local arcosSig = ""
	local function atualizarArcos()
		local ids = {}
		for id, v in pairs(S.bowsOwned or {}) do if v then ids[#ids + 1] = tostring(id) end end
		table.sort(ids, function(a, b)
			local pa, pb = pontuacaoArco(a), pontuacaoArco(b)
			if pa ~= pb then return pa > pb end
			return a < b
		end)
		local sig = table.concat(ids, ",") .. "|" .. tostring(CFG.arcoPreferido)
		if sig == arcosSig then return end
		arcosSig = sig
		for _, c in ipairs(arcosFrame:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		for n, id in ipairs(ids) do
			local fixo = CFG.arcoPreferido == id
			local linha = criar("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = n }, arcosFrame)
			local b = criar("TextButton", { Size = UDim2.new(1, -62, 1, 0), Text = "Equipar  " .. id .. (fixo and "   (fixo)" or ""), Font = F_BOLD, TextSize = 11,
				ZIndex = 15, BorderSizePixel = 0, BackgroundTransparency = 0.28 }, linha)
			canto(b, 9)
			local st = criar("UIStroke", { Transparency = 0.35 }, b)
			local f = criar("TextButton", { Size = UDim2.new(0, 56, 1, 0), Position = UDim2.new(1, -56, 0, 0), Text = fixo and "SOLTAR" or "FIXAR",
				Font = F_BOLD, TextSize = 10, ZIndex = 15, BorderSizePixel = 0, BackgroundTransparency = 0.28 }, linha)
			canto(f, 9)
			local st2 = criar("UIStroke", { Transparency = 0.35 }, f)
			ligar(function()
				b.BackgroundColor3 = TEMA.card; b.TextColor3 = TEMA.acc; st.Color = TEMA.acc
				f.BackgroundColor3 = fixo and TEMA.acc or TEMA.card; f.TextColor3 = fixo and TEMA.bgDeep or TEMA.txt; st2.Color = TEMA.acc
			end)
			b.Activated:Connect(function() task.spawn(equiparArco, id) end)
			f.Activated:Connect(function()
				CFG.arcoPreferido = fixo and "" or id
				registrarNotificacao(fixo and "Arco fixo removido (volta o automático)" or ("Arco fixo: " .. id .. " (o 'Equipar melhor' usa este)"), "ok")
				arcosSig = ""
				mudou()
			end)
		end
	end
	secao(pgCfg, "Aparência")
	ciclo(pgCfg, "Tema visual", CFG, "tema", { "Ametista", "Sangue", "Cyber", "Ouro" }, function(nome) carregarTema(nome); retema() end)
	acao(pgCfg, "Interface menor", function() aplicarEscala(escala.Scale - 0.08) end)
	acao(pgCfg, "Interface maior", function() aplicarEscala(escala.Scale + 0.08) end)
	acao(pgCfg, "Ajustar tamanho à tela", function() fit(); CFG.uiEscala = escala.Scale; layout(); posicionar("manter"); mudou() end, nil, true)
	toggle(pgCfg, "Borda RGB animada", CFG, "uiRgb", function(on) if not on then retema() end end)
	slider(pgCfg, "Transparência do painel", CFG, "uiAlpha", 0, 0.45, 0.03, function(v) return string.format("%.2f", v) end, function(v) main.BackgroundTransparency = v end)
	toggle(pgCfg, "Mini-HUD flutuante", CFG, "uiMini")
	secao(pgCfg, "Desempenho", true)
	slider(pgCfg, "Limite de FPS (0 = sem limite)", CFG, "fpsLimit", 0, 240, 10, function(v) return v == 0 and "sem limite" or tostring(math.floor(v)) end)
	toggle(pgCfg, "Modo performance (ESP 10 Hz)", CFG, "perf")
	toggle(pgCfg, "Esconder outros jogadores", CFG, "esconderPlayers", function() qol.jogadoresLimpos = true end)
	toggle(pgCfg, "Tirar neblina", CFG, "semNeblina")
	toggle(pgCfg, "Voltar sozinho se cair", CFG, "voltarSozinho")
	nota(pgCfg, "Esconder e neblina são só na sua tela. Se o Roblox mostrar a tela de erro, o script entra de novo no jogo.")
	secao(pgCfg, "Discord (webhook)")
	toggle(pgCfg, "Enviar notificações ao Discord", CFG, "webhookAtivo")
	campoTexto(pgCfg, "Link do webhook", CFG, "webhookUrl", "https://discord.com/api/webhooks/...")
	slider(pgCfg, "Relatório a cada", CFG, "webhookMin", 5, 120, 5, function(v) return math.floor(v) .. " min" end, function() wh.proximo = os.clock() + CFG.webhookMin * 60 end)
	toggle(pgCfg, "Enviar erros do script", CFG, "webhookErros")
	acao(pgCfg, "Enviar relatório de teste agora", function() enviarRelatorioAgora("🧪 Teste do Bazuca", 0x3498DB); registrarNotificacao("Teste enfileirado (chega em alguns segundos)", "info") end)
	nota(pgCfg, "O relatório traz money, range, capturas e o que o script executou. Erros são enviados na hora (no máx. 1 igual a cada 2 min). Para não deixar o link no GitHub, cole aqui ou defina getgenv().BAZUCA_WEBHOOK antes do loadstring.")
	local btnTecla
	local esperandoTecla = false
	secao(pgCfg, "Atalhos e dados")
	acao(pgCfg, "Tecla: " .. CFG.tecla .. " (trocar)", function()
		esperandoTecla = true
		btnTecla.Text = "Aperte a tecla..."
	end)
	do
		local ult = todosCards[#todosCards]
		btnTecla = ult.card
	end
	acao(pgCfg, "SALVAR CONFIG", function() salvarConfig(); registrarNotificacao("Config salva", "ok") end, "primario")
	acao(pgCfg, "Restaurar padrões", function()
		local manter = { panelW = true, panelH = true, posX = true, posY = true, uiEscala = true }
		for k, v in pairs(CFG_PADRAO) do
			if not manter[k] then
				if type(v) == "table" then
					for kk in pairs(CFG[k]) do CFG[k][kk] = nil end
					for kk, vv in pairs(v) do CFG[k][kk] = vv end
				else
					CFG[k] = v
				end
			end
		end
		carregarTema(CFG.tema)
		retema(); espForcar(); mudou()
		registrarNotificacao("Configurações restauradas (tamanho/posição da interface mantidos)", "ok")
	end, "perigo", true)
	acao(pgCfg, "Descarregar script", function() if fecharScript then fecharScript() end end, "perigo", true)
	nota(pgCfg, "[CONFIRMAR] cores das raridades, efeito do RetryHunt e se maior bow_NN = melhor arco. A ordem das raridades vem das áreas onde cada uma aparece nos dumps.")
	local nLog = 0
	UI.log = function(linha, tipo)
		nLog = nLog + 1
		local l = criar("TextLabel", { LayoutOrder = nLog, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			Text = linha, TextWrapped = true, Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 15 }, pgLog.scroll)
		l.TextColor3 = (tipo == "erro" and TEMA.erro) or (tipo == "ok" and TEMA.ok) or TEMA.mut
		local filhos = {}
		for _, c in ipairs(pgLog.scroll:GetChildren()) do if c:IsA("TextLabel") then filhos[#filhos + 1] = c end end
		table.sort(filhos, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		while #filhos > 20 do filhos[1]:Destroy(); table.remove(filhos, 1) end
		task.defer(function() pgLog.scroll.CanvasPosition = Vector2.new(0, 1e6) end)
	end
	for _, l in ipairs(logLinhas) do UI.log(l) end
	local function irParaCard(it)
		mostrar(it.pg.nome)
		if it.sec and it.sec.fechada then it.sec.fechada = false; it.sec.ref() end -- abre a seção onde a opção está
		task.spawn(function()
			task.wait(0.05)
			local sc = it.pg.scroll
			local y = it.card.AbsolutePosition.Y - sc.AbsolutePosition.Y + sc.CanvasPosition.Y - 8
			sc.CanvasPosition = Vector2.new(0, math.max(0, y))
			local st = it.card:FindFirstChildOfClass("UIStroke")
			if st then
				st.Color = Color3.new(1, 1, 1)
				st.Transparency = 0
				TweenService:Create(st, TweenInfo.new(1.2), { Transparency = 0.6 }):Play()
				task.delay(1.3, function() retema() end)
			end
		end)
	end
	abrirBusca = function()
		local itens = {}
		for i, it in ipairs(todosCards) do
			if it.pg then itens[#itens + 1] = { id = i, texto = it.texto, sub = "Aba " .. it.pg.nome, fn = function() irParaCard(it) end } end
		end
		abrirModal({ titulo = "Buscar opção", modo = "acoes", filtro = "Digite parte do nome (ex.: tracer, tema, cooldown)",
			dica = "Toque no resultado para ir direto até a opção.", itens = itens })
	end
	abrirMenuPrincipal = function()
		local itens = {}
		local function add(texto, sub, fn, cor) itens[#itens + 1] = { id = #itens + 1, texto = texto, sub = sub, fn = fn, cor = cor } end
		for _, nome in ipairs(abas) do add("Ir para: " .. nome, nil, function() mostrar(nome) end) end
		add("Auto-Capture: " .. (CFG.capLigado and "DESLIGAR" or "LIGAR"), "mesmo atalho do botão CAP", function()
			CFG.capLigado = not CFG.capLigado; cap.falhas = 0; cap.pausaAte = 0; retema(); mudou()
		end, TEMA.ok)
		add("ESP de alvos: " .. (CFG.espLigado and "DESLIGAR" or "LIGAR"), nil, function()
			CFG.espLigado = not CFG.espLigado; retema(); espForcar(); mudou()
		end, TEMA.ok)
		add("Desligar todos os ESPs", "alvos, meus pets e tracer", function()
			CFG.espLigado, CFG.espMeusPets, CFG.espTracer = false, false, false
			retema(); espForcar(); mudou()
		end)
		add("Trocar tema", "Ametista · Sangue · Cyber · Ouro", function()
			local ordem = { "Ametista", "Sangue", "Cyber", "Ouro" }
			local idx = table.find(ordem, CFG.tema) or 1
			CFG.tema = ordem[(idx % #ordem) + 1]
			carregarTema(CFG.tema); retema(); mudou()
		end)
		add("Salvar config", nil, function() salvarConfig(); registrarNotificacao("Config salva", "ok") end)
		add("PÂNICO", "desliga tudo", panico, TEMA.erro)
		abrirModal({ titulo = "Menu", modo = "acoes", itens = itens })
	end
	local caixaToast = criar("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -96), Size = UDim2.fromOffset(280, 240),
		BackgroundTransparency = 1, ZIndex = 90 }, gui)
	criar("UIListLayout", { Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder }, caixaToast)
	UI.toast = function(msg, tipo)
		local ativos = {}
		for _, c in ipairs(caixaToast:GetChildren()) do if c:IsA("Frame") then ativos[#ativos + 1] = c end end
		while #ativos >= 3 do ativos[1]:Destroy(); table.remove(ativos, 1) end
		local cor = (tipo == "erro" and TEMA.erro) or (tipo == "ok" and TEMA.ok) or TEMA.acc
		local titulo = (tipo == "erro" and "Erro") or (tipo == "ok" and "Pronto") or "Bazuca"
		local c = criar("Frame", { Size = UDim2.fromOffset(270, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = TEMA.bgDeep,
			BackgroundTransparency = 0.08, BorderSizePixel = 0, ZIndex = 91 }, caixaToast)
		canto(c, 10)
		criar("UIStroke", { Color = cor, Thickness = 1.3 }, c)
		local cont = criar("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 92 }, c)
		criar("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 9) }, cont)
		criar("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, cont)
		criar("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = titulo, Font = F_BOLD, TextSize = 11, TextColor3 = cor,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 93, LayoutOrder = 1 }, cont)
		criar("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = msg, Font = Enum.Font.Gotham,
			TextSize = 11, TextColor3 = TEMA.txt, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 93, LayoutOrder = 2 }, cont)
		local prog = criar("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = cor, BorderSizePixel = 0, ZIndex = 94 }, c)
		TweenService:Create(prog, TweenInfo.new(2.8, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
		task.delay(2.9, function() if c.Parent then c:Destroy() end end)
	end
	local function botaoFlutuante(texto, pos, tam, aoClicar, corFn)
		local b = criar("TextButton", { Size = UDim2.fromOffset(tam, tam), Position = pos, Text = texto, Font = F_BLACK, TextSize = 12, ZIndex = 40,
			BorderSizePixel = 0, AutoButtonColor = false }, gui)
		canto(b, tam / 2)
		local st = criar("UIStroke", { Thickness = 1.8 }, b)
		local function ref() local bg, fg = corFn(); b.BackgroundColor3 = bg; b.TextColor3 = fg; st.Color = TEMA.stroke end
		ligar(ref)
		local ini, pos0, moveu
		b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				ini, pos0, moveu = true, Vector2.new(i.Position.X, i.Position.Y), false
			end
		end)
		conectar(UserInputService.InputChanged, function(i)
			if ini and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = Vector2.new(i.Position.X, i.Position.Y) - pos0
				if d.Magnitude > 6 then
					moveu = true
					local v = vp()
					local p = b.AbsolutePosition
					local nx = math.clamp(p.X + d.X, 0, v.X - tam)
					local ny = math.clamp(p.Y + d.Y, 0, v.Y - tam)
					b.Position = UDim2.fromOffset(nx, ny)
					pos0 = Vector2.new(i.Position.X, i.Position.Y)
				end
			end
		end)
		conectar(UserInputService.InputEnded, function(i)
			if ini and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
				if not moveu then pcall(aoClicar) end
				ini = nil
			end
		end)
		return b, ref
	end
	local function alternarPainel() main.Visible = not main.Visible end
	botaoFlutuante("BZ", UDim2.fromOffset(10, 150), 44, alternarPainel, function() return TEMA.bg, TEMA.acc end)
	local capBtn, capRef = botaoFlutuante("CAP", UDim2.fromOffset(14, 202), 38, function()
		CFG.capLigado = not CFG.capLigado
		cap.falhas = 0
		retema()
		mudou()
		registrarNotificacao(CFG.capLigado and "Auto-Capture LIGADO" or "Auto-Capture desligado", CFG.capLigado and "ok" or "info")
	end, function() if CFG.capLigado then return TEMA.ok, TEMA.bgDeep end return TEMA.card, TEMA.acc end)
	local mini = criar("Frame", { Size = UDim2.fromOffset(210, 40), Position = UDim2.new(0.5, -105, 0, 8), BackgroundTransparency = 0.15, Visible = CFG.uiMini,
		ZIndex = 35, BorderSizePixel = 0 }, gui)
	canto(mini, 10)
	local miniSt = criar("UIStroke", { Thickness = 1.3 }, mini)
	local miniTxt = criar("TextLabel", { Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), BackgroundTransparency = 1, Font = F_SEMI, TextSize = 11,
		TextWrapped = true, Text = "BAZUCA", ZIndex = 36 }, mini)
	ligar(function() mini.BackgroundColor3 = TEMA.bgDeep; miniSt.Color = TEMA.stroke; miniTxt.TextColor3 = TEMA.txt end)
	conectar(UserInputService.InputBegan, function(i, gp)
		if esperandoTecla and i.UserInputType == Enum.UserInputType.Keyboard then
			CFG.tecla = i.KeyCode.Name
			esperandoTecla = false
			btnTecla.Text = "Tecla: " .. CFG.tecla .. " (trocar)"
			mudou()
		elseif not gp and i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode.Name == CFG.tecla then
			alternarPainel()
		end
	end)
	local frames, ultimoT, hue, fpsAtual, fpsAplicado = 0, os.clock(), 0, 0, -1
	conectar(RunService.RenderStepped, function(dt)
		frames = frames + 1
		if CFG.uiRgb then
			hue = (hue + dt * 0.25) % 1
			mainStroke.Color = Color3.fromHSV(hue, 0.85, 1)
		end
	end)
	task.spawn(function()
		while vivo do
			task.wait(0.5)
			pcall(function()
				local agora = os.clock()
				fpsAtual = math.floor(frames / math.max(agora - ultimoT, 0.001) + 0.5)
				frames, ultimoT = 0, agora
				local ping = 0
				pcall(function() ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) end)
				local lz = limiteZ()
				local cd = cooldownRestante()
				subtitulo.Text = string.format("%s · %d fps · %dms · CD %.0fs", CFG.capLigado and "Caçando" or "Parado", fpsAtual, ping, cd)
				kCap.Text = tostring(cap.sessao)
				kTaxa.Text = cap.tiros > 0 and string.format("%d/%d (%d%%)", cap.acertos, cap.tiros, math.floor(cap.acertos * 100 / cap.tiros)) or "0/0"
				kRange.Text = abreviar(rangeAtual()) .. " / " .. (lz and tostring(math.floor(lz)) or "?")
				kCd.Text = string.format("%.1f s", cd)
				kAlvos.Text = tostring(S.nAcessiveis or 0)
				kCoins.Text = abreviar(S.coins)
				kEstado.Text = cap.estado
				kProx.Text = cap.proximo and (cap.proximo.petId .. " (" .. cap.proximo.rarity .. ")") or "-"
				cacaInfo.Text = (type(CFG.cacaPonto) == "table" and CFG.cacaPonto.x) and
					string.format("Ponto de caça salvo: %.0f, %.0f, %.0f · modo: %s", CFG.cacaPonto.x, CFG.cacaPonto.y, CFG.cacaPonto.z, CFG.cacaModo)
					or "Ponto de caça: nenhum salvo ainda"
				treinoInfo.Text = treinoResumo()
				resumoInfo.Text = textoResumo()
				areaInfo.Text = textoProximaArea()
				placarInfo.Text = textoPlacar()
				ordemInfo.Text = textoOrdemEspecie()
				capDiag.Text = textoDiagCaptura()
				local nf = 0
				for _, n in ipairs(RARIDADES) do if CFG.raridadesEsp[n] ~= false then nf = nf + 1 end end
				local filtros = {}
				local ne = 0
				for _ in pairs(CFG.espEspecies) do ne = ne + 1 end
				if ne > 0 then filtros[#filtros + 1] = ne .. " espécie" .. (ne > 1 and "s" or "") end
				if nf < #RARIDADES then filtros[#filtros + 1] = "raridades " .. nf .. "/" .. #RARIDADES end
				if CFG.espAreaMin > 1 then filtros[#filtros + 1] = "área ≥ " .. math.floor(CFG.espAreaMin) end
				if CFG.espUnicos then filtros[#filtros + 1] = "1 por espécie" end
				local function oo(v) return v and "ON" or "OFF" end
				local txt = string.format("Alvos %s · Pets %s · Tracer %s\nNa tela: %d de %d alvos que passam nos filtros · %d pets\nFiltros: %s", oo(CFG.espLigado),
					oo(CFG.espMeusPets), oo(CFG.espTracer), espStats.alvos, espStats.total, espStats.pets, #filtros > 0 and table.concat(filtros, " · ") or "nenhum")
				if CFG.espLigado and espStats.total > espStats.alvos + 1 then
					txt = txt .. "\n[!] Há mais alvos do que o limite de marcações. Aumente 'Máx. de marcações'."
				end
				if CFG.espLigado and espStats.alvos == 0 and #filtros > 0 then
					txt = txt .. "\n[!] Os filtros podem estar escondendo tudo. Use 'Limpar filtros do ESP'."
				end
				if CFG.espLigado then txt = txt .. "\n" .. textoDiagEsp() end
				espInfo.Text = txt
				local function marca(nome, ativo)
					local ligado = ativo and true or false
					if abaPonto[nome] == ligado then return end
					abaPonto[nome] = ligado
					local b = botoesAba[nome]
					if b then pintarAba(nome, b) end
				end
				marca("ESP", CFG.espLigado or CFG.espMeusPets)
				marca("Caça", CFG.capLigado)
				marca("Treino", CFG.treinoAuto or CFG.treinoDedo)
				local ls = {}
				for i, h in ipairs(cap.historico) do
					if i > 6 then break end
					ls[#ls + 1] = h.t .. "  " .. h.petId .. " [" .. h.rarity .. "] " .. h.mut .. " " .. h.size
				end
				histInfo.Text = #ls > 0 and ("Últimas capturas:\n" .. table.concat(ls, "\n")) or "Últimas capturas: (nenhuma)"
				local soma = 0
				for _, g in ipairs(trein.ganhos) do if agora - g[1] <= 10 then soma = soma + g[2] end end
				trackerInfo.Text = string.format("Treino: sessão %s · tiro %s · arco %s · período %s\nacertos %d/%d · range/s %s",
					tostring(trein.sessionId or "-"), tostring(trein.shotId or "-"), tostring(trein.bowId or "-"),
					tostring(trein.period or "-"), trein.hits, trein.windups, abreviar(soma / 10))
				mini.Visible = CFG.uiMini
				pcall(capRef) -- bolinha CAP sempre reflete o estado real
				if CFG.uiMini then miniTxt.Text = string.format("BAZUCA · %s\nFPS %d · CD %.0fs · caps %d", CFG.capLigado and "AUTO" or "manual", fpsAtual, cd, cap.sessao) end
				atualizarArcos()
				local f = math.floor(CFG.fpsLimit)
				if f ~= fpsAplicado and type(setfpscap) == "function" then
					fpsAplicado = f
					pcall(setfpscap, f)
				end
			end)
		end
	end)
	layout = function()
		local n = math.max(#abas, 1)
		for i, nome in ipairs(abas) do
			local b = botoesAba[nome]
			b.Size = UDim2.new(1 / n, -4, 1, -12)
			b.Position = UDim2.new((i - 1) / n, 2, 0, 6)
			pintarAba(nome, b)
		end
		area.Position = UDim2.fromOffset(8, 54)
		area.Size = UDim2.new(1, -16, 1, -112)
		titulo.Visible = true
		subtitulo.Visible = CFG.panelW >= 280
		titulo.Size = UDim2.new(1, -150, 0, 22)
	end
	layout()
	local abaInicial = CFG.ultimaAba
	if abaInicial == "Captura" then abaInicial = "Caça"
	elseif abaInicial == "Config" then abaInicial = "Ajustes" end
	mostrar(paginas[abaInicial] and abaInicial or "Início")
	retema()
	return { Alternar = alternarPainel }
end
local apiUI
local function iniciar()
	carregarConfig()
	for _, n in ipairs(RARIDADES) do
		if CFG.raridadesEsp[n] == nil then CFG.raridadesEsp[n] = true end
		if CFG.raridadesCap[n] == nil then CFG.raridadesCap[n] = true end
	end
	apiUI = construirUI()
	registrarNotificacao("Bazuca v3.6.2 carregado", "info")
	if not resolverRemotes() then
		registrarNotificacao("Remotes Archery não encontrados (PlaceId correto?)", "erro")
		return
	end
	local mundo = Workspace:WaitForChild("ArcheryWorld", 15)
	if mundo then
		Targets = mundo:WaitForChild("Targets", 10)
		Plots = mundo:FindFirstChild("Plots")
	end
	if not Targets then registrarNotificacao("ArcheryWorld.Targets não encontrado", "erro") end
	if StateRE then conectar(StateRE.OnClientEvent, function(t) pcall(mesclarEstado, t) end) end
	if NoticeRE then conectar(NoticeRE.OnClientEvent, function(t) pcall(aoNotice, t) end) end
	task.spawn(function()
		while vivo do
			local ok, err = pcall(analisarAlvos)
			S.erroAnalise = (not ok) and tostring(err) or nil
			if ok then pcall(boot.vigiar) end
			if not ok then registrarNotificacao("Erro na análise: " .. tostring(err)) task.wait(2) end
			task.wait(CFG.perf and 0.5 or 0.25)
		end
	end)
	iniciarESP()
	iniciarAutoCapture()
	boot.iniciarQoL()
	boot.iniciarTreino()
	iniciarLeituraRange()
	iniciarAnimacao()
	iniciarWebhook()
	boot.iniciarDedo()
	boot.antiAfk()
	boot.recompensa()
	boot.mover()
	boot.extras()
end
local function fechar()
	if not vivo then return end
	vivo = false
	CFG.capLigado = false
	pcall(boot.parar)
	for _, c in ipairs(conexoes) do pcall(function() c:Disconnect() end) end
	pcall(boot.restaurar)
	pcall(limparESP)
	pcall(function() if espRaiz then espRaiz:Destroy() end end)
	pcall(function() if tracerGui then tracerGui:Destroy() end end)
	pcall(function() if guiRef then guiRef:Destroy() end end)
	pcall(salvarConfig)
	pcall(gravarSessao)
	if env.BazucaAnimais and env.BazucaAnimais.Fechar == fechar then env.BazucaAnimais = nil end
end
fecharScript = fechar
env.BazucaAnimais = { Fechar = fechar }
local okBoot, errBoot = pcall(iniciar)
if not okBoot then
	warn("[Bazuca] erro no bootstrap: " .. tostring(errBoot))
	pcall(function() if iniciarWebhook then iniciarWebhook() end end)
	pcall(registrarNotificacao, "Erro no bootstrap: " .. tostring(errBoot), "erro")
end
