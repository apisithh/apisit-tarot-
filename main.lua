-- Fruit Quiz (Solar2D) : โหลดรูปและข้อความจาก GitHub

local BASE = "https://raw.githubusercontent.com/apisithh/apisit-tarot-/main/fruit/"
local TOTAL = 10   -- ใช้ไฟล์ 1.jpg/1.txt ถึง 10.jpg/10.txt
local W, H, CX = display.contentWidth, display.contentHeight, display.contentCenterX
local TMP = system.TemporaryDirectory

local texts, ready, done, failed = {}, {}, 0, 0
local screen, status
local flipSound = audio.loadSound("flip.wav")
local winSound = audio.loadSound("win.wav")
local showMenu, showQuestion, showResult, loadAll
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

local order, q, score = {}, 1, 0

local function name(i) return texts[i]:match("[^\r\n]+") end

local function picture(i, y, size)
  local img = display.newImageRect(screen, i .. ".jpg", TMP, size, size)
  img.x, img.y = CX, y
  return img
end

local function start()
  q, score = 1, 0
  for i = 1, TOTAL do order[i] = i end
  for i = TOTAL, 2, -1 do
    local j = math.random(i)
    order[i], order[j] = order[j], order[i]
  end
  showQuestion()
end

function showMenu()
  newScreen()
  label("เกมทายผลไม้", 70, 30)
  label("ดูรูปแล้วเลือกชื่อให้ถูก 10 ข้อ", 125, 16)
  picture(math.random(TOTAL), 260, 180)
  button("เริ่มเกม", 420, start)
end

function showQuestion()
  newScreen()
  local answer = order[q]
  label("ข้อ " .. q .. "/" .. TOTAL .. "   คะแนน " .. score, 20, 17)
  picture(answer, 145, 190)
  local result = label("นี่คือผลไม้อะไร", 265, 15)
  local choices, used = { answer }, { [answer] = true }
  while #choices < 3 do
    local c = math.random(TOTAL)
    if not used[c] then
      used[c] = true
      table.insert(choices, math.random(#choices + 1), c)
    end
  end
  local answered = false
  for k, c in ipairs(choices) do
    button(name(c), 265 + k * 55, function()
      if answered then return end
      answered = true
      if c == answer then
        score = score + 1
        audio.play(winSound)
        result.text = "ถูกต้อง!\n" .. texts[answer]
      else
        result.text = "ผิด คำตอบคือ\n" .. texts[answer]
      end
      result.y = 275
      result.size = 12
      timer.performWithDelay(2200, function()
        q = q + 1
        if q > TOTAL then showResult() else showQuestion() end
      end)
    end)
  end
end

function showResult()
  newScreen()
  audio.play(winSound)
  label("จบเกม", 70, 32)
  label("ได้ " .. score .. " จาก " .. TOTAL .. " คะแนน", 130, 20)
  picture(order[TOTAL], 265, 180)
  button("เล่นอีกครั้ง", 420, start)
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
