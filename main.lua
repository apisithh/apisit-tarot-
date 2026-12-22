-- Tarot Match (Solar2D) : โหลดรูปและข้อความจาก GitHub

local BASE = "https://raw.githubusercontent.com/apisithh/apisit-tarot-/main/"
local TOTAL = 10   -- ใช้ไฟล์ 1.jpg/1.txt ถึง 10.jpg/10.txt
local W, H, CX = display.contentWidth, display.contentHeight, display.contentCenterX
local TMP = system.TemporaryDirectory

local texts, ready, done, failed = {}, {}, 0, 0
local screen, status
local flipSound = audio.loadSound("flip.wav")
local winSound = audio.loadSound("win.wav")
local showMenu, showGame, showWin, loadAll
math.randomseed(os.time())

local bg = display.newRect(CX, display.contentCenterY, W, H + 100)
bg:setFillColor(0.10, 0.06, 0.20)

local function newScreen()
  if screen then screen:removeSelf() end
  screen = display.newGroup()
  status = nil
end

local function label(text, y, size, x)
  local t = display.newText({ parent = screen, text = text, x = x or CX, y = y,
    width = W - 30, font = native.systemFontBold, fontSize = size, align = "center" })
  t:setFillColor(1, 0.86, 0.45)
  return t
end

local function button(text, y, action)
  local r = display.newRoundedRect(screen, CX, y, 210, 40, 10)
  r:setFillColor(0.45, 0.22, 0.62)
  label(text, y, 17)
  r:addEventListener("tap", function()
    audio.play(flipSound)
    timer.performWithDelay(1, action)
    return true
  end)
end

local moves, pairsFound, startTime, seconds = 0, 0, 0, 0

function showMenu()
  newScreen()
  label("จับคู่ไพ่ทาโร่", 90, 30)
  label("เปิดไพ่ให้ตรงกันครบ 6 คู่\nใช้จำนวนครั้งให้น้อยที่สุด", 180, 16)
  button("เริ่มเกม", 320, function() showGame() end)
end

function showGame()
  newScreen()
  moves, pairsFound, startTime = 0, 0, os.time()
  local info = label("เปิดแล้ว 0 ครั้ง", 20, 17)
  local hint = label("", 465, 14)
  local pool, deck = {}, {}
  for i = 1, TOTAL do pool[i] = i end
  for n = 1, 6 do
    local id = table.remove(pool, math.random(#pool))
    deck[#deck + 1] = id
    deck[#deck + 1] = id
  end
  for i = #deck, 2, -1 do
    local j = math.random(i)
    deck[i], deck[j] = deck[j], deck[i]
  end

  local board, first, busy = screen, nil, false
  for k, id in ipairs(deck) do
    local x = 60 + ((k - 1) % 3) * 100
    local y = 95 + math.floor((k - 1) / 3) * 108
    local face = display.newImageRect(board, id .. ".jpg", TMP, 62, 102)
    face.x, face.y, face.isVisible = x, y, false
    local back = display.newRoundedRect(board, x, y, 62, 102, 8)
    back:setFillColor(0.45, 0.22, 0.62)
    back.strokeWidth = 3
    back:setStrokeColor(1, 0.86, 0.45)
    back:addEventListener("tap", function()
      if busy or not back.isVisible then return true end
      audio.play(flipSound)
      back.isVisible, face.isVisible = false, true
      if not first then
        first = { id = id, face = face, back = back }
        return true
      end
      moves = moves + 1
      info.text = "เปิดแล้ว " .. moves .. " ครั้ง"
      local a = first
      first = nil
      if a.id == id then
        pairsFound = pairsFound + 1
        audio.play(winSound)
        hint.text = "ได้คู่: " .. (texts[id]:match("[^\r\n]+") or "")
        if pairsFound == 6 then
          busy = true
          seconds = os.time() - startTime
          timer.performWithDelay(1200, function() showWin() end)
        end
      else
        busy = true
        timer.performWithDelay(900, function()
          face.isVisible, a.face.isVisible = false, false
          back.isVisible, a.back.isVisible = true, true
          busy = false
        end)
      end
      return true
    end)
  end
end

function showWin()
  newScreen()
  audio.play(winSound)
  label("ชนะแล้ว!", 50, 32)
  label("เปิด " .. moves .. " ครั้ง  เวลา " .. seconds .. " วินาที", 100, 17)
  local id = math.random(TOTAL)
  local img = display.newImageRect(screen, id .. ".jpg", TMP, 110, 182)
  img.x, img.y = CX, 220
  label("ไพ่นำโชคของคุณ\n" .. texts[id], 360, 13)
  button("เล่นอีกครั้ง", 440, function() showGame() end)
end

local function finish(ok)
  done = done + 1
  if not ok then failed = failed + 1 end
  status.text = "กำลังโหลด " .. done .. "/" .. (TOTAL * 2)
  if done == TOTAL * 2 then
    if failed == 0 then
      showMenu()
    else
      status.text = "โหลดไม่สำเร็จ " .. failed .. " ไฟล์"
      button("ลองใหม่", 300, loadAll)
    end
  end
end

function loadAll()
  newScreen()
  done, failed = 0, 0
  status = label("กำลังโหลดจาก GitHub...", 220, 18)
  for i = 1, TOTAL do
    network.download(BASE .. i .. ".jpg", "GET", function(e)
      if e.phase == "ended" or e.isError then
        finish(not e.isError and e.status == 200)
      end
    end, {}, i .. ".jpg", TMP)
    network.request(BASE .. i .. ".txt", "GET", function(e)
      local ok = not e.isError and e.status == 200
      if ok then texts[i] = e.response end
      finish(ok)
    end)
  end
end

loadAll()
