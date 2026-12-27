local player = {}
local obstacles = {}
local spawnTimer = 0
local spawnInterval = 1
local gameOver = false
local gameOverFont
local score = 0
local difficultyTimer = 0
local obstacleSpeed = 200

function love.load()
  love.graphics.setBackgroundColor(0.04, 0.05, 0.09)
  player.width = 24
  player.height = 24

  player.x = 400 - player.width / 2
  player.y = 500
  player.speed = 300

  gameOverFont = love.graphics.newFont(48)
end

function spawnObstacle()
  table.insert(obstacles, {x = love.math.random(0, 760), y = -40, width = 40, height = 40, speed = obstacleSpeed})
end

function checkCollision(a, b)
  return a.x < b.x + b.width and
  a.x + a.width > b.x and
  a.y < b.y + b.height and
  a.y + a.height > b.y
end

function love.update(dt)
  if gameOver then
    return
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

  for i = #obstacles, 1, -1 do
    local obstacle = obstacles[i]

    obstacle.y = obstacle.y + obstacle.speed * dt

    if obstacle.y > 600 then
      score = score + 1
      table.remove(obstacles, i)
    end

    if checkCollision(player, obstacle) then
      gameOver = true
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

    player.x = 400 - player.width / 2
  end
end

function love.draw()
  love.graphics.setColor(0.2, 0.85, 1)

  love.graphics.rectangle("fill", player.x, player.y, player.width, player.height)

  love.graphics.setColor(1, 1, 1)

  love.graphics.setColor(1, 0.2, 0.25)

  for _, obstacle in ipairs(obstacles) do
    love.graphics.rectangle("fill", obstacle.x, obstacle.y, obstacle.width, obstacle.height)
  end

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

  love.graphics.setColor(1, 1, 1)
  love.graphics.print("SCORE: " .. score, 20, 20)
end
