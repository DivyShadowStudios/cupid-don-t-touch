local gameCanvas
local brightCanvas
local blurCanvasA
local blurCanvasB
local brightShader
local blurShader
local player = {}
local obstacles = {}
local particles = {}
local spawnTimer = 0
local spawnInterval = 1
local trailTimer = 0
local shakeTimer = 0
local shakeIntensity = 8
local shakeDuration = 0.2
local gameOver = false
local gameOverFont
local hudFont
local newRecordFont
local score = 0
local highScore = 0
local newRecordTimer = 0
local newRecordCelebrationUsed = false
local difficultyTimer = 0
local obstacleSpeed = 200
local obstacleTypes = {{name = "standard", width = 40, height = 40, speedMultiplier = 1, color = {1, 0.2, 0.25}, points = 1}, {name = "sprinter", width = 25, height = 25, speedMultiplier = 1.7, color = {1, 0.5, 0.1}, points = 2}, {name = "heavy", width = 60, height = 60, speedMultiplier = 0.65, color = {0.7, 0.3, 1}, points = 2}, {name = "drifter", width = 35, height = 35, speedMultiplier = 1, color = {0.1, 1, 0.2}, drifting = true, points = 2}, {name = "my ex", width = 40, height = 40, speedMultiplier = 1, color = {1, 0.85, 0.1}, chaotic = true, points = 3}}

function love.load()
  love.graphics.setBackgroundColor(0.04, 0.05, 0.09)
  player.width = 24
  player.height = 24

  player.x = 400 - player.width / 2
  player.y = 500
  player.speed = 300

  gameOverFont = love.graphics.newFont(48)

  if love.filesystem.getInfo("highscore.txt") then
    local savedScore = love.filesystem.read("highscore.txt")
    highScore = tonumber(savedScore) or 0
  end

  hudFont = love.graphics.newFont("fonts/orbitron_font.ttf", 18)
  gameOverFont = love.graphics.newFont("fonts/orbitron_font.ttf", 42)
  newRecordFont = love.graphics.newFont("fonts/orbitron_font.ttf", 32)

  gameCanvas = love.graphics.newCanvas(800, 600)
  brightCanvas = love.graphics.newCanvas(800, 600)
  blurCanvasA = love.graphics.newCanvas(800, 600)
  blurCanvasB = love.graphics.newCanvas(800, 600)

  brightShader = love.graphics.newShader([[
    vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen_coords)
    {
      vec4 pixel = Texel(tex, uv);

      float brightness = max(pixel.r, max(pixel.g, pixel.b));

      if (brightness < 0.55)
      {
        return vec4(0.0);
      }

      return pixel;
    }
  ]])

  blurShader = love.graphics.newShader([[
    extern vec2 direction;

    vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen_coords)
    {
      vec4 result = Texel(tex, uv) * 0.227027;

      result += Texel(tex, uv + direction * 1.384615) * 0.316216;
      result += Texel(tex, uv - direction * 1.384615) * 0.316216;

      result += Texel(tex, uv + direction * 3.230769) * 0.070270;
      result += Texel(tex, uv - direction * 3.230769) * 0.070270;

      return result;
    }
  ]])
end

function spawnObstacle()
  local selectedType = obstacleTypes[love.math.random(#obstacleTypes)]

  table.insert(obstacles, {x = love.math.random(0, 800 - selectedType.width), y = -selectedType.height, width = selectedType.width, height = selectedType.height, speed = obstacleSpeed * selectedType.speedMultiplier, color = selectedType.color, drifting = selectedType.drifting or false, chaotic = selectedType.chaotic or false, points = selectedType.points, driftSpeed = love.math.random(80, 140) * (love.math.random(1, 2) == 1 and -1 or 1), baseSpeed = obstacleSpeed * selectedType.speedMultiplier, chaoticTimer = love.math.random(5, 15) / 10})
end

function spawnParticles(x, y, color)
  for i = 1, 12 do
    table.insert(particles, {x = x, y = y, dx = love.math.random(-150, 150), dy = love.math.random(-150, 150), life = 0.5, maxLife = 0.5, color = color})
  end
end

function spawnTrailParticle(x, y)
  table.insert(particles, {x = x, y = y, dx = love.math.random(-10, 10), dy = love.math.random(-10, 10), life = 0.2, maxLife = 0.2, color = {0.1, 0.9, 1}, size = 3})
end

function checkCollision(a, b)
  return a.x < b.x + b.width and
  a.x + a.width > b.x and
  a.y < b.y + b.height and
  a.y + a.height > b.y
end

function love.update(dt)
  if shakeTimer > 0 then
    shakeTimer = shakeTimer - dt
  end

  if gameOver then
    return
  end

  for i = #particles, 1, -1 do
    local particle = particles[i]

    particle.x = particle.x + particle.dx * dt
    particle.y = particle.y + particle.dy * dt

    particle.life = particle.life - dt
    if particle.life <= 0 then
      table.remove(particles, i)
    end
  end

  if newRecordTimer > 0 then
    newRecordTimer = newRecordTimer - dt
  end

  if love.keyboard.isDown("a", "left") then
    player.x = player.x - player.speed * dt
  end

  if love.keyboard.isDown("d", "right") then
    player.x = player.x + player.speed * dt
  end

  if player.x < 0 then
    player.x = 0
  end

  if player.x + player.width > 800 then
    player.x = 800 - player.width
  end

  trailTimer = trailTimer - dt

  if trailTimer <= 0 then
    if love.keyboard.isDown("a", "left", "d", "right") then
      spawnTrailParticle(player.x + player.width / 2, player.y + player.height / 2)

      trailTimer = 0.04
    end
  end

  for i = #obstacles, 1, -1 do
    local obstacle = obstacles[i]

    obstacle.y = obstacle.y + obstacle.speed * dt
    if obstacle.chaotic then
      obstacle.chaoticTimer = obstacle.chaoticTimer - dt

      if obstacle.chaoticTimer <= 0 then
        local multiplier = love.math.random(5, 18) / 10
        obstacle.speed = obstacle.baseSpeed * multiplier

        obstacle.chaoticTimer = love.math.random(5, 15) / 10
      end
    end

    if obstacle.drifting then
      obstacle.x = obstacle.x + obstacle.driftSpeed * dt

      if obstacle.x <= 0 then
        obstacle.x = 0
        obstacle.driftSpeed = math.abs(obstacle.driftSpeed)
      end

      if obstacle.x + obstacle.width >= 800 then
        obstacle.x = 800 - obstacle.width
        obstacle.driftSpeed = -math.abs(obstacle.driftSpeed)
      end
    end

    if obstacle.y > 600 then
      score = score + obstacle.points

      if score > highScore then
        highScore = score

       if not newRecordCelebrationUsed then
          newRecordTimer = 2
          newRecordCelebrationUsed = true
       end

        love.filesystem.write("highscore.txt", tostring(highScore))
      end

      spawnParticles(obstacle.x + obstacle.width / 2, obstacle.y + obstacle.height / 2, obstacle.color)

      table.remove(obstacles, i)
    end

    if checkCollision(player, obstacle) then
      gameOver = true
      shakeTimer = shakeDuration
    end

    difficultyTimer = difficultyTimer + dt

    if difficultyTimer >= 10 then
      difficultyTimer = 0

      obstacleSpeed = obstacleSpeed + 25
      spawnInterval = math.max(0.35, spawnInterval - 0.1)
    end
  end

  spawnTimer = spawnTimer + dt

  if spawnTimer >= spawnInterval then
    spawnObstacle()
    spawnTimer = 0
  end
end

function love.keypressed(key)
  if gameOver and key == "r" then
    gameOver = false

    obstacles = {}
    spawnTimer = 0
    score = 0
    difficultyTimer = 0
    obstacleSpeed = 200
    spawnInterval = 1
    newRecordTimer = 0
    newRecordCelebrationUsed = false

    player.x = 400 - player.width / 2
  end
end

function love.draw()

  -- Extract bright pixels
  love.graphics.setCanvas(brightCanvas)
  love.graphics.clear(0, 0, 0, 0)

  love.graphics.setShader(brightShader)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(gameCanvas, 0, 0)

  -- Horizontal blur
  love.graphics.setCanvas(blurCanvasA)
  love.graphics.clear(0, 0, 0, 0)

  blurShader:send("direction", {1 / 800, 0})

  love.graphics.setShader(blurShader)
  love.graphics.draw(brightCanvas, 0, 0)

  -- Vertical blur

  love.graphics.setCanvas(blurCanvasB)
  love.graphics.clear(0, 0, 0, 0)

  blurShader:send("direction", {0, 1 / 600})

  love.graphics.draw(blurCanvasA, 0, 0)

  -- Return to normal rendering
  love.graphics.setCanvas()
  love.graphics.setShader()

  -- Draw original game
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(gameCanvas, 0, 0)

  -- Add blurred light
  love.graphics.setBlendMode("add")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(blurCanvasB, 0, 0)

  -- Restore normal graphics state
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(1, 1, 1, 1)

  if shakeTimer > 0 then
    local offsetX = love.math.random(-shakeIntensity, shakeIntensity)
    local offsetY = love.math.random(-shakeIntensity, shakeIntensity)

    love.graphics.translate(offsetX, offsetY)
  end

  -- Enable additive lighting
  love.graphics.setBlendMode("add")

  -- Inner glow
  love.graphics.setColor(0.1, 0.8, 1, 0.3)
  love.graphics.rectangle("fill", player.x - 4, player.y - 4, player.width + 8, player.height + 8)

  -- Restoring the normal blending
  love.graphics.setBlendMode("alpha")

  -- Actual player
  love.graphics.setColor(0.1, 0.9, 1, 1)
  love.graphics.rectangle("fill", player.x, player.y, player.width, player.height)

  love.graphics.setColor(1, 1, 1)

  love.graphics.setColor(1, 0.2, 0.25)

  for _, obstacle in ipairs(obstacles) do
    love.graphics.setColor(unpack(obstacle.color))
    love.graphics.rectangle("fill", obstacle.x, obstacle.y, obstacle.width, obstacle.height)
  end

  -- Game Over Font
  love.graphics.setFont(gameOverFont)

  if gameOver then
    local text = "GAME OVER"
    love.graphics.setFont(gameOverFont)

    love.graphics.setColor(0, 0, 0, 0.85)
    love.graphics.rectangle("fill", 150, 240, 500, 110)

    love.graphics.setColor(1, 1, 1)

    local x = (800 - gameOverFont:getWidth(text)) / 2
    love.graphics.print(text, x, 265)

    local restartText = "PRESS R TO RESTART"

    love.graphics.setFont(love.graphics.newFont(18))
    local restartX = (800 - love.graphics.getFont():getWidth(restartText)) / 2

    love.graphics.setColor(0.6, 0.8, 0.9)
    love.graphics.print(restartText, restartX, 325)
  end

  for _, particle in ipairs(particles) do
    local alpha = particle.life / particle.maxLife

    love.graphics.setColor(particle.color[1], particle.color[2], particle.color[3], alpha)

    love.graphics.rectangle("fill", particle.x, particle.y, 5, 5)
  end

  -- HUD BACKGROUND
  love.graphics.setColor(0.02, 0.04, 0.09, 0.85)
  love.graphics.rectangle("fill", 10, 10, 230, 75, 8, 8)

  -- HUD Font
  love.graphics.setFont(hudFont)

  -- Current Score
  love.graphics.setColor(0.1, 0.9, 1)
  love.graphics.print("SCORE: " .. score, 22, 20)

  -- High Score
  love.graphics.setColor(1, 0.85, 0.1)
  love.graphics.print("BEST: " .. highScore, 22, 48)

  love.graphics.setColor(1, 1, 1)

  -- New Record
  if newRecordTimer > 0 then
    local text = "NEW RECORD!"

    local x = 400 - newRecordFont:getWidth(text) / 2

    -- Calculate animation scale
    local progress = math.min(1, (2 - newRecordTimer) / 0.2)
    local scale = 0.7 + (0.3 * progress)

    love.graphics.push()

    -- Scale around the screen centre
    love.graphics.translate(400, 122)
    love.graphics.scale(scale, scale)
    love.graphics.translate(-400, -122)

    -- Announcement background
    love.graphics.setColor(0.02, 0.04, 0.09, 0.9)
    love.graphics.rectangle("fill", 220, 90, 360, 65, 10, 10)

    -- Announcement text
    love.graphics.setFont(newRecordFont)
    love.graphics.setColor(1, 0.85, 0.1)
    love.graphics.print(text, x, 103)

    love.graphics.pop()
  end

  love.graphics.setColor(1, 1, 1)

  -- Finish rendering to the Canvas
  love.graphics.setCanvas()

  -- Draw the completed canvas on to the screen
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(gameCanvas, 0, 0)
end
