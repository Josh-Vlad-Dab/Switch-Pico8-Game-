pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--variables
function _init()
  game_name="sourcecode"
  game_state="title"
  title_blink=0
  start_x=60
  start_y=100
  reset_run_state()
  music(0)
end

function reset_run_state()
  if not map_restore_tiles then
    capture_map_state()
    capture_enemy_spawns()
  end
  restore_map_state()
  checkpoint_x=start_x
  checkpoint_y=start_y
  checkpoint_tile_x=nil
  checkpoint_tile_y=nil
  checkpoint_coins=0
  active_checkpoint_coins={}
  gravity=0.31
  friction=0.85
  cam_x=0
  cam_y=0
  shake=0
  laser_frame=0
  laser_timer=0
  enemy_frame=0
  enemy_timer=0
  projectile_frame=0
  projectile_timer=0
  goal_frame=0
  goal_timer=0
  lava_frame=0
  lava_timer=0
  coin_frame=0
  coin_timer=0
  coins=0
  total_deaths=0
  enemies_killed=0
  checkpoint_kills=0
  win_bonus=1000
  coin_score_value=100
  enemy_score_value=500
  death_penalty=100
  fade_timer=0
  fade_dur=0.8
  end_timer=0
  restart_blink=0
  final_score=0
  enemies={}
  projectiles={}
  spawn_player(checkpoint_x,checkpoint_y)
  spawn_enemies()
end

function start_game()
  reset_run_state()
  game_state="play"
end

function return_to_title()
  reset_run_state()
  game_state="title"
  title_blink=0
end

function spawn_player(spawn_x,spawn_y)
  player={
    sp=1,x=spawn_x,y=spawn_y,w=8,h=8,
    flip=false,dx=0,dy=0,
    max_dx=2,max_dy=3,
    acc=0.5,acc_y=4,
    anim=0,
    running=false,jumping=false,
    falling=false,landed=false,
    fall_y=0,
    form=1,
    form_timer=0,form_dur=0.2,
    stun_timer=0,
    dashing=false,
    dash_timer=0,dash_dur=0.15,
    dash_cooldown=0,dash_cooldown_dur=0.4,
    dash_speed=4,dash_dir=1,
    attacking=false,
    attack_timer=0,attack_dur=0.4,
    attack_lunge=1.5,
    attack_cooldown=0,attack_cooldown_dur=0.3,
    hp=3,max_hp=3,
    invincible=false,inv_timer=0,inv_dur=0.6,
    hurt_flash=0,hurt_flash_dur=0.12,
    coyote_timer=0,coyote_dur=0.1,
    jump_buffer_timer=0,jump_buffer_dur=0.12,
    drop_timer=0,drop_dur=0.18,
    dead=false,
    knockback_x=0,knockback_y=0
  }
  sfx(20)
end

function hit_player(kb_x,kb_y)
  if player.dead then return end
  if game_state!="play" then return end
  if player.invincible or player.dashing then return end
  player.hp-=1
  shake=6
  player.knockback_x=kb_x or 0
  player.knockback_y=kb_y or 0
  player.hurt_flash=player.hurt_flash_dur
  player.dashing=false
  player.attacking=false
  sfx(18)
  if player.hp<=0 then
    player_die()
  else
    player.invincible=true
    player.inv_timer=player.inv_dur
  end
end

function player_die()
  local rx,ry=get_respawn_pos()
  sfx(19)
  player.dead=true
  total_deaths+=1
  -- reset kills to checkpoint kills to prevent farming
  enemies_killed=checkpoint_kills
  restore_checkpoint_coins()
  projectiles={}
  spawn_player(rx,ry)
end

function save_checkpoint(tile_x,tile_y)
  if checkpoint_tile_x and checkpoint_tile_y then
    mset(checkpoint_tile_x,checkpoint_tile_y,97)
  end
  checkpoint_tile_x=tile_x
  checkpoint_tile_y=tile_y
  checkpoint_x=tile_x*8
  checkpoint_y=tile_y*8-8
  checkpoint_coins=coins
  checkpoint_kills=enemies_killed
  active_checkpoint_coins={}
  player.hp=player.max_hp
  player.invincible=false
  player.inv_timer=0
  mset(tile_x,tile_y,98)
end

function restore_checkpoint_coins()
  for coin in all(active_checkpoint_coins) do
    mset(coin.x,coin.y,coin.tile)
  end
  active_checkpoint_coins={}
  coins=checkpoint_coins
end

function get_respawn_pos()
  return checkpoint_x,checkpoint_y
end

function start_win_sequence()
  if game_state!="play" then return end
  game_state="fade"
  fade_timer=0
  final_score=get_total_score()
  player.dx=0
  player.dy=0
  player.dashing=false
  player.attacking=false
end

function update_game_state()
  if game_state=="fade" then
    fade_timer=min(fade_dur,fade_timer+(1/60))
    if fade_timer>=fade_dur then
      game_state="end"
      end_timer=0
      restart_blink=0
    end
  elseif game_state=="end" then
    end_timer+=1/60
    restart_blink+=1/60
    if btnp(5) then return_to_title() end
  elseif game_state=="title" then
    title_blink+=1/60
  end
end

function is_coin_tile(tile)
  return tile==70 or tile==86
end

function is_checkpoint_tile(tile)
  return tile==97 or tile==98
end

function is_goal_tile(tile)
  return tile==53 or tile==55
end

function is_walker_spawn_tile(tile)
  return tile==76 or tile==77
end

function is_shooter_spawn_tile(tile)
  return tile==10
end

function is_enemy_spawn_tile(tile)
  return is_walker_spawn_tile(tile) or is_shooter_spawn_tile(tile)
end

function is_laser_tile(tile)
  return tile==73 or tile==74
    or tile==89 or tile==90
    or tile==104 or tile==105
    or tile==106 or tile==107
end

function is_lava_tile(tx,ty)
  return tile_has_flag(tx,ty,4)
end

function is_lava_surface_tile(tile)
  return tile==113 or tile==114
end

function get_coin_sprite()
  return coin_frame==0 and 70 or 86
end

function get_laser_sprite(tile)
  if tile==73 or tile==74 then
    return laser_frame%2==0 and 73 or 74
  elseif tile==89 or tile==90 then
    return laser_frame%2==0 and 89 or 90
  elseif tile==104 or tile==105 or tile==106 or tile==107 then
    local frames={104,107,105,106}
    return frames[laser_frame+1]
  end
  return tile
end

function get_lava_surface_sprite(tile)
  return lava_frame==0 and tile or (tile==113 and 114 or 113)
end

function get_goal_sprite(tile)
  return goal_frame==0 and tile or (tile==53 and 55 or 53)
end

function get_player_tile_checks()
  return {
    {x=flr((player.x+1)/8),   y=flr((player.y+1)/8)},
    {x=flr((player.x+player.w-2)/8),y=flr((player.y+1)/8)},
    {x=flr((player.x+1)/8),   y=flr((player.y+player.h-2)/8)},
    {x=flr((player.x+player.w-2)/8),y=flr((player.y+player.h-2)/8)}
  }
end

function get_player_laser_checks()
  local mid_y=flr((player.y+player.h/2)/8)
  return {
    {x=flr(player.x/8),           y=mid_y,dir=-1},
    {x=flr((player.x+player.w)/8),y=mid_y,dir=1}
  }
end

function get_attack_hitbox()
  if player.form!=1 or not player.attacking then return nil end
  local progress=1-(player.attack_timer/player.attack_dur)
  if progress<0.15 or progress>=0.75 then return nil end
  local hit_w=10
  local hit_x=player.flip and player.x-hit_w or player.x+player.w
  return {x=hit_x,y=player.y,w=hit_w,h=player.h}
end

function get_enemy_contact_kb(enemy)
  local pm=player.x+player.w/2
  local em=enemy.x+enemy.w/2
  return pm<em and -3 or 3
end

function get_coin_score()  return coins*coin_score_value end
function get_enemy_score() return enemies_killed*enemy_score_value end
function get_death_penalty() return total_deaths*death_penalty end
function get_total_score()
  return max(0,get_coin_score()+get_enemy_score()+win_bonus-get_death_penalty())
end

function capture_map_state()
  map_restore_tiles={}
  for ty=0,63 do
    for tx=0,127 do
      local tile=mget(tx,ty)
      if is_coin_tile(tile)
      or is_checkpoint_tile(tile)
      or is_enemy_spawn_tile(tile) then
        add(map_restore_tiles,{x=tx,y=ty,tile=tile})
      end
    end
  end
end

function restore_map_state()
  for entry in all(map_restore_tiles) do
    mset(entry.x,entry.y,entry.tile)
  end
end

function capture_enemy_spawns()
  enemy_spawns={}
  for entry in all(map_restore_tiles) do
    if is_walker_spawn_tile(entry.tile) then
      add(enemy_spawns,{kind="walker",x=entry.x*8,y=entry.y*8,
        tile=entry.tile,tx=entry.x,ty=entry.y})
    elseif is_shooter_spawn_tile(entry.tile) then
      add(enemy_spawns,{kind="shooter",x=entry.x*8,y=entry.y*8,
        tile=entry.tile,tx=entry.x,ty=entry.y})
    end
  end
end

function spawn_enemies()
  enemies={}
  projectiles={}
  for spawn in all(enemy_spawns) do
    if spawn.kind=="walker" then
      add(enemies,{
        kind="walker",
        x=spawn.x,y=spawn.y,w=8,h=8,
        dir=1,speed=0.5,flip=false,sp=76
      })
    else
      add(enemies,{
        kind="shooter",
        x=spawn.x,y=spawn.y,w=8,h=8,
        flip=false,sp=10,
        shot_timer=0.8,shot_delay=1.2
      })
    end
    mset(spawn.tx,spawn.ty,0)
  end
end

function rect_overlap(ax,ay,aw,ah,bx,by,bw,bh)
  return ax<bx+bw and ax+aw>bx
     and ay<by+bh and ay+ah>by
end
-->8
function _update()
  if game_state=="title" then
    if btnp(5) then start_game() end
  elseif game_state=="play" then
    player_update()
    player_animate()
    hazard_update()
    enemy_update()
    checkpoint_update()
    coin_update()
    goal_update()
    local tx=player.x-64+player.w/2
    local ty=player.y-64+player.h/2
    local dx=tx-cam_x
    local dy=ty-cam_y
    if abs(dx)>0.5 then cam_x+=dx*0.25 end
    if abs(dy)>0.5 then cam_y+=dy*0.25 end
  end
  update_game_state()
end

function hazard_update()
  laser_timer+=1/60
  if laser_timer>=0.125 then
    laser_timer=0
    laser_frame=(laser_frame+1)%4
  end

  enemy_timer+=1/60
  if enemy_timer>=0.2 then
    enemy_timer=0
    enemy_frame=1-enemy_frame
  end

  projectile_timer+=1/60
  if projectile_timer>=0.18 then
    projectile_timer=0
    projectile_frame=1-projectile_frame
  end

  goal_timer+=1/60
  if goal_timer>=0.25 then
    goal_timer=0
    goal_frame=1-goal_frame
  end

  lava_timer+=1/60
  if lava_timer>=0.25 then
    lava_timer=0
    lava_frame=1-lava_frame
  end

  -- laser collision using left/right edge checks for correct knockback dir
  if not player.dashing then
    for check in all(get_player_laser_checks()) do
      if is_laser_tile(mget(check.x,check.y)) then
        hit_player(check.dir*4,-3)
        break
      end
    end
  end

  -- lava collision
  for check in all(get_player_tile_checks()) do
    if is_lava_tile(check.x,check.y) then
      local lava_top=check.y*8
      player.y=lava_top-player.h
      player.dy=0
      player.falling=false
      player.jumping=false
      player.landed=false
      hit_player(0,-4)
      break
    end
  end
end

function enemy_update()
  local attack_box=get_attack_hitbox()

  for enemy in all(enemies) do
    if enemy.kind=="walker" then
      enemy.sp=enemy_frame==0 and 76 or 77
      enemy.x+=enemy.speed*enemy.dir
      enemy.flip=enemy.dir<0
      if enemy.dir<0 and collide_map(enemy,"left",1) then
        enemy.x+=1
        enemy.dir=1
      elseif enemy.dir>0 and collide_map(enemy,"right",1) then
        enemy.x-=1
        enemy.dir=-1
      end
    else
      -- shooter always faces player
      local pm=player.x+player.w/2
      local em=enemy.x+enemy.w/2
      enemy.flip=pm<em
      enemy.shot_timer-=1/60
      if enemy.shot_timer<=0 then
        fire_enemy_projectile(enemy)
        enemy.shot_timer=enemy.shot_delay
      end
    end

    if attack_box and rect_overlap(
      attack_box.x,attack_box.y,attack_box.w,attack_box.h,
      enemy.x,enemy.y,enemy.w,enemy.h) then
      sfx(16)
      enemies_killed+=1
      del(enemies,enemy)
    elseif rect_overlap(
      player.x,player.y,player.w,player.h,
      enemy.x,enemy.y,enemy.w,enemy.h) then
      hit_player(get_enemy_contact_kb(enemy),-2.5)
    end
  end

  for projectile in all(projectiles) do
    projectile.x+=projectile.speed*projectile.dir
    local wall_hit=(projectile.dir<0 and collide_map(projectile,"left",1))
               or (projectile.dir>0 and collide_map(projectile,"right",1))
    if wall_hit or projectile.x<cam_x-16 or projectile.x>cam_x+144 then
      del(projectiles,projectile)
    elseif rect_overlap(
      player.x,player.y,player.w,player.h,
      projectile.x,projectile.y,projectile.w,projectile.h) then
      hit_player(projectile.dir*3,-1.5)
      del(projectiles,projectile)
    end
  end
end

function fire_enemy_projectile(enemy)
  -- direction based on player position, not flip state
  local pm=player.x+player.w/2
  local em=enemy.x+enemy.w/2
  local dir=pm>em and 1 or -1
  local proj_x=dir>0 and enemy.x+enemy.w or enemy.x-8
  add(projectiles,{
    x=proj_x,y=enemy.y+1,w=8,h=6,
    dir=dir,speed=2.0
  })
end

function checkpoint_update()
  for check in all(get_player_tile_checks()) do
    if mget(check.x,check.y)==97 then
      save_checkpoint(check.x,check.y)
      break
    end
  end
end

function goal_update()
  for check in all(get_player_tile_checks()) do
    if is_goal_tile(mget(check.x,check.y)) then
      start_win_sequence()
      break
    end
  end
end

function coin_update()
  coin_timer+=1/60
  if coin_timer>=0.25 then
    coin_timer=0
    coin_frame=1-coin_frame
  end
  for check in all(get_player_tile_checks()) do
    local tile=mget(check.x,check.y)
    if is_coin_tile(tile) then
      add(active_checkpoint_coins,{x=check.x,y=check.y,tile=tile})
      mset(check.x,check.y,0)
      coins+=1
      sfx(21)
    end
  end
end

function _draw()
  cls()
  if game_state=="title" then
    draw_title_screen()
    return
  elseif game_state=="end" then
    draw_end_screen()
    return
  end

  local sx,sy=0,0
  if shake>0 then
    shake-=1
    sx=rnd(2*shake)-shake
    sy=rnd(2*shake)-shake
  end
  camera(flr(cam_x+sx),flr(cam_y+sy))
  map(0,0)

  local x0=flr(cam_x/8)
  local y0=flr(cam_y/8)
  for ty=y0,y0+17 do
    for tx=x0,x0+17 do
      local tile=mget(tx,ty)
      if is_laser_tile(tile) then
        spr(get_laser_sprite(tile),tx*8,ty*8)
      elseif is_goal_tile(tile) then
        spr(get_goal_sprite(tile),tx*8,ty*8)
      elseif is_lava_surface_tile(tile) then
        spr(get_lava_surface_sprite(tile),tx*8,ty*8)
      elseif is_coin_tile(tile) then
        rectfill(tx*8,ty*8,tx*8+7,ty*8+7,0)
        spr(get_coin_sprite(),tx*8,ty*8)
      end
    end
  end

  for enemy in all(enemies) do
    spr(enemy.sp,flr(enemy.x),flr(enemy.y),1,1,enemy.flip)
  end

  for projectile in all(projectiles) do
    local proj_sp=projectile_frame==0 and 26 or 42
    spr(proj_sp,flr(projectile.x),flr(projectile.y),1,1,projectile.dir<0)
  end

  if player.form==3 and player.dash_cooldown>0 then
    pal(12,6)
    pal(1,5)
  end
  if player.hurt_flash>0 then
    pal(1,8)  pal(2,8)  pal(3,8)
    pal(4,14) pal(6,8)  pal(7,8)
    pal(9,8)  pal(10,8) pal(11,14)
    pal(12,8) pal(14,7)
  end
  if player.hurt_flash>0
  or not player.invincible
  or (flr(player.inv_timer*10)%2==0) then
    spr(player.sp,flr(player.x),flr(player.y),1,1,player.flip)
  end
  pal()

  if player.attacking then
    local progress=1-(player.attack_timer/player.attack_dur)
    if progress>=0.15 and progress<0.75 then
      local effect_sp=progress>0.45 and 52 or 36
      local effect_x=player.flip and player.x-8 or player.x+8
      spr(effect_sp,effect_x,player.y,1,1,player.flip,false,2,2)
    end
  end

  camera()
  for i=1,player.max_hp do
    spr(i<=player.hp and 81 or 82,2+(i-1)*9,2)
  end
  spr(get_coin_sprite(),2,12)
  print("x"..coins,12,14,10)
  draw_fade_overlay()
end

function draw_title_screen()
  cls(0)
  -- red band
  rectfill(0,0,127,40,8)
  -- blue band
  rectfill(0,41,127,83,1)
  -- yellow band
  rectfill(0,84,127,127,10)
  -- game name centred on red band
  print(game_name,64-(#game_name*2),16,7)
  -- form icons hinting at the three shapes
  -- red form (triangle-ish)
  pset(30,60,8) pset(31,59,8) pset(32,58,8)
  pset(29,61,8) pset(33,61,8)
  -- blue form (circle-ish)
  circfill(64,61,5,12)
  -- yellow form (square)
  rectfill(94,56,100,66,10)
  -- score labels on yellow band
  print("coins x"..coin_score_value,28,90,0)
  print("kills x"..enemy_score_value,28,100,0)
  print("win +"..win_bonus,28,110,0)
  if flr(title_blink*2)%2==0 then
    print("press x to start",28,120,0)
  end
end

function draw_fade_overlay()
  if game_state!="fade" then return end
  local progress=mid(0,fade_timer/fade_dur,1)
  if progress<0.2 then
    fillp(0b1000010000100001)
  elseif progress<0.4 then
    fillp(0b1010010110100101)
  elseif progress<0.6 then
    fillp(0b1110011111100111)
  elseif progress<0.8 then
    fillp(0b1111110111111110)
  else
    fillp()
  end
  rectfill(0,0,127,127,0)
  fillp()
end

function draw_end_screen()
  cls(0)
  print("goal reached!",40,6,7)
  if end_timer>=0.2  then print("coins: "..coins.." x "..coin_score_value,  20,20,10) end
  if end_timer>=0.55 then print("coin score: "..get_coin_score(),            20,30,7)  end
  if end_timer>=0.9  then print("kills: "..enemies_killed.." x "..enemy_score_value,20,44,8) end
  if end_timer>=1.25 then print("kill score: "..get_enemy_score(),           20,54,7)  end
  if end_timer>=1.6  then print("win bonus: +"..win_bonus,                   20,68,11) end
  if end_timer>=1.95 then print("deaths: "..total_deaths.." x -"..death_penalty,20,82,6) end
  if end_timer>=2.3  then print("death penalty: -"..get_death_penalty(),     20,92,7)  end
  if end_timer>=2.65 then print("total: "..final_score,                      20,106,7) end
  if end_timer>=3.0 and flr(restart_blink*2)%2==0 then
    print("press x to restart",20,118,7)
  end
end
-->8
--collisions
function tile_has_flag(tx,ty,flag)
  return fget(mget(tx,ty),flag)
end

function collide_map(obj,aim,flag)
  local x,y=obj.x,obj.y
  local w,h=obj.w,obj.h
  local x1,y1,x2,y2
  if aim=="left" then
    x1=x-1    y1=y+1
    x2=x-1    y2=y+h-2
  elseif aim=="right" then
    x1=x+w    y1=y+1
    x2=x+w    y2=y+h-2
  elseif aim=="up" then
    x1=x+1    y1=y-1
    x2=x+w-2  y2=y-1
  elseif aim=="down" then
    x1=x+1    y1=y+h
    x2=x+w-2  y2=y+h
  end
  x1=flr(x1/8) y1=flr(y1/8)
  x2=flr(x2/8) y2=flr(y2/8)
  return tile_has_flag(x1,y1,flag)
      or tile_has_flag(x2,y1,flag)
      or tile_has_flag(x1,y2,flag)
      or tile_has_flag(x2,y2,flag)
end

function collide_oneway_platform(obj,prev_y)
  if obj.drop_timer and obj.drop_timer>0 then
    return false
  end

  local foot_y=obj.y+obj.h
  local prev_foot_y=prev_y+obj.h
  local left_tx=flr((obj.x+1)/8)
  local right_tx=flr((obj.x+obj.w-2)/8)
  local tile_y=flr(foot_y/8)
  local top_y=tile_y*8

  if prev_foot_y>top_y then
    return false
  end

  return tile_has_flag(left_tx,tile_y,3)
    or tile_has_flag(right_tx,tile_y,3)
end

function oneway_platform_below(obj)
  local left_tx=flr((obj.x+1)/8)
  local right_tx=flr((obj.x+obj.w-2)/8)
  local tile_y=flr((obj.y+obj.h)/8)
  return tile_has_flag(left_tx,tile_y,3)
    or tile_has_flag(right_tx,tile_y,3)
end

-->8
--player update/controls
function player_update()
  if player.dead then return end

  if player.hurt_flash>0 then
    player.hurt_flash=max(0,player.hurt_flash-(1/60))
  end
  if player.coyote_timer>0 and not player.landed then
    player.coyote_timer=max(0,player.coyote_timer-(1/60))
  end
  if player.jump_buffer_timer>0 then
    player.jump_buffer_timer=max(0,player.jump_buffer_timer-(1/60))
  end
  if player.drop_timer>0 then
    player.drop_timer=max(0,player.drop_timer-(1/60))
  end
  if player.invincible then
    player.inv_timer-=1/60
    if player.inv_timer<=0 then
      player.invincible=false
      player.inv_timer=0
    end
  end
  if player.dash_cooldown>0 then player.dash_cooldown-=1/60 end
  if player.attack_cooldown>0 then player.attack_cooldown-=1/60 end
  if player.stun_timer>0 then
    player.stun_timer-=1/30
    player.dx=0
    player.dy=0
    return
  end

  -- apply knockback
  if player.knockback_x!=0 or player.knockback_y!=0 then
    player.dx=player.knockback_x
    player.dy=player.knockback_y
    player.knockback_x=0
    player.knockback_y=0
    player.dashing=false
    player.attacking=false
    player.landed=false
    land_count=0
  end

  -- form change
  if btnp(4) then
    sfx(player.form+9)
    player.form=player.form%3+1
    player.form_timer=player.form_dur
    player.dx*=0.5
    player.dashing=false
    player.attacking=false
    player.landed=false
    player.anim=0
    player.jump_buffer_timer=0
    land_count=0
  end

  if player.form_timer>0 then
    player.form_timer-=1/60
    player.dx=0
    player.dy=0
    player.anim=0
    return
  end

  -- drop through platform
  if btnp(3) and player.landed and oneway_platform_below(player) then
    player.drop_timer=player.drop_dur
    player.landed=false
    player.falling=true
    player.jumping=false
    player.coyote_timer=0
    player.y+=2
  end

  -- buffer jump input
  if player.form==2 and btnp(5) then
    sfx(13)
    player.jump_buffer_timer=player.jump_buffer_dur
  end

  -- attack trigger (form 1 only)
  if player.form==1 and btnp(5) and not player.attacking and player.attack_cooldown<=0 then
    sfx(15)
    player.attacking=true
    player.attack_timer=player.attack_dur
    player.dx=(player.flip and -1 or 1)*player.attack_lunge
  end

  -- dash trigger (form 3 only)
  if player.form==3 and btnp(5) and not player.dashing and player.dash_cooldown<=0 then
    sfx(14)
    player.dashing=true
    player.dash_timer=player.dash_dur
    player.dash_dir=player.flip and -1 or 1
    player.dy=0
  end

  if player.attacking then
    player.attack_timer-=1/60
    player.dx*=0.85
    player.dy+=gravity
    if player.attack_timer<=0 then
      player.attacking=false
      player.attack_cooldown=player.attack_cooldown_dur
    end
  elseif player.dashing then
    player.dash_timer-=1/60
    player.dx=player.dash_speed*player.dash_dir
    player.dy=0
    if player.dash_timer<=0 then
      player.dashing=false
      player.dash_cooldown=player.dash_cooldown_dur
      player.dx*=0.5
    end
  else
    player.dy+=gravity
    player.dx*=friction
    if btn(0) then
      player.dx-=player.acc
      player.flip=true
      player.running=true
    elseif btn(1) then
      player.dx+=player.acc
      player.flip=false
      player.running=true
    else
      player.running=false
    end
    if player.form==2 and player.jump_buffer_timer>0
    and (player.landed or player.coyote_timer>0) then
      player.dy=-player.acc_y
      player.landed=false
      player.jumping=true
      player.falling=false
      player.coyote_timer=0
      player.jump_buffer_timer=0
      land_count=0
    end
  end

  if player.dy>0 then
    player.falling=true
    player.jumping=false
    player.landed=false
    land_count=0
    player.fall_y+=player.dy
  elseif player.dy<0 then
    player.jumping=true
    player.falling=false
    player.landed=false
    land_count=0
    player.fall_y=0
  end

  player.dy=mid(-8,player.dy,8)

  local steps_x=max(1,ceil(abs(player.dx)))
  local step_x=player.dx/steps_x
  for i=1,steps_x do
    player.x+=step_x
    if player.dx<0 and collide_map(player,"left",1) then
      player.dx=0
      if player.dashing then
        player.dashing=false
        player.dash_cooldown=player.dash_cooldown_dur
      end
      player.attacking=false
      player.x=flr(player.x/8)*8+1
      break
    elseif player.dx>0 and collide_map(player,"right",1) then
      player.dx=0
      if player.dashing then
        player.dashing=false
        player.dash_cooldown=player.dash_cooldown_dur
      end
      player.attacking=false
      player.x=flr((player.x+player.w)/8)*8-player.w
      break
    end
  end

  local steps_y=max(1,ceil(abs(player.dy)))
  local step_y=player.dy/steps_y
  for i=1,steps_y do
    local prev_y=player.y
    player.y+=step_y
    if player.dy>0
    and (collide_map(player,"down",0)
    or collide_oneway_platform(player,prev_y)) then
      if player.fall_y>48 then
        sfx(17)
        shake=mid(0,flr(player.fall_y/8),25)
        player.stun_timer=mid(0,player.fall_y/200,0.8)
      end
      player.dy=0
      player.falling=false
      if not player.landed then land_count=12 end
      player.landed=true
      player.coyote_timer=player.coyote_dur
      player.fall_y=0
      player.y=flr((player.y+player.h)/8)*8-player.h
      break
    elseif player.dy<0 and collide_map(player,"up",1) then
      player.dy=0
      player.jumping=false
      break
    end
  end
end
-->8
--animations
local form_off={0,5,10}
local air_off={0,5,10}
local t_base={56,58,60}
local land_count=0

function player_animate()
  local spd=0.15
  if player.form_timer>0 then
    local progress=1-(player.form_timer/player.form_dur)
    player.sp=t_base[player.form]+flr(progress*2)
    land_count=0
    return
  end
  if player.stun_timer>0 then
    player.sp=35+air_off[player.form]
    land_count=0
    return
  end
  if player.attacking then
    local progress=1-(player.attack_timer/player.attack_dur)
    if progress<0.15 then
      player.sp=5
    elseif progress<0.75 then
      player.sp=21
    else
      player.sp=37
    end
    land_count=0
    return
  end
  if player.dashing then
    local progress=1-(player.dash_timer/player.dash_dur)
    if progress<0.2 then
      player.sp=15
    elseif progress<0.8 then
      player.sp=31
    else
      player.sp=47
    end
    land_count=0
    return
  end
  if player.jumping then
    land_count=0
    player.sp=33+air_off[player.form]
  elseif player.falling then
    land_count=0
    player.sp=34+air_off[player.form]
  elseif player.landed and not player.running and land_count>0 then
    land_count-=1
    player.sp=35+air_off[player.form]
  elseif player.running then
    land_count=0
    player.anim+=spd
    if player.anim>=4 then player.anim=0 end
    player.sp=17+form_off[player.form]+flr(player.anim)
  else
    player.anim+=spd*0.5
    if player.anim>=4 then player.anim=0 end
    player.sp=1+form_off[player.form]+flr(player.anim)
  end
end
__gfx__
00000000000066600000666000006660000066600000000000006660000066600000666000006660000088000000666000006660000066600000666000000000
00000000006444660064446600644466006444660000999000644466006444660064446600644466000888800064446600644466006444660064446600007770
00700700000044600000446000004460000044600009666900004460000044600000446000004460038808080000446000004460000044600000446000076667
000770000008500000085000000850000008500009644466000a5000000a5000000a5000000a500030888888000c5000000c5000000c5000000c500007644466
00077000008848000088480000884800008848000098446900aa4a0000aa4a0000aa4a0000aa4a003008888000cc4c0000cc4c0000cc4c0000cc4c00007c4467
00700700008888000888880008888800088888000988589000aaaa000aaaaa000aaaaa000aaaaa000300880000cccc000ccccc000ccccc000ccccc0007cc5c70
0000000008888800088888008888880008888800988888900aaaaa000aaaaa00aaaaaa000aaaaa00003000000ccccc000ccccc00cccccc000ccccc007ccccc70
0000000008558550085585500855855088558550985585590a55a5500a55a5500a55a550aa55a550030300000c55c5500c55c5500c55c550cc55c5507c55c557
00000000000066600000000000000000000000000000999000006660000000000000000000000000000000000000666000000000000000000000000007700000
0000000000644466000066600000666000006660009966690064446600006660000066600000666000000000006444660000666000006660000066607cc77770
00000000000044600064446000644460006444600964446900004460006444600064446000644460028888800000446000644460006444600064446055ccc667
000000000008500000004460000044600000446009994469000a500000004460000044600000446000288880000c50000000446000004460000044607cc64446
00000000008848000885800000885800008858009885899000aa4a000aa5a00000aa5a0000aa5a000228888000cc4c000cc5c00000cc5c0000cc5c00cccc5446
00000000008888008888800000888800008888008888899900aaaa00aaaaa00000aaaa0000aaaa000888888000cccc00ccccc00000cccc0000cccc0055ccc777
0000000008888550858880000885880008855800858889900aaaa550a5aaa0000aa5aa000aa55a00000000000cccc550c5ccc0000cc5cc000cc55c0077777000
0000000008558000055805500858855008885500955895590a55a000055a05500a5aa5500aaa5500000000000c55c000055c05500c5cc5500ccc550000000000
00000000000066600060666600000000000000000900000000006660006066660000000000000000000000000000666000606666000000000000000007000000
00000000000444660004446000000000070000000000000900044466000444600000000000000000000000000004446600044460000000000000000000000007
00000000006044600000440000006660797700000006660000604460000044000000666000000000288888800060446000004400000066600000000000066600
00000000008858000008580000644466799970000644466000aa5a00000a5a0000644466000000000288888000cc5c00000c5c00006444660000000006444660
00000000008888000088880000084460077997700004460000aaaa0000aaaa00000a4460000000000288888000cccc0000cccc00000c44600000000000044600
0000000008888800088888500088580000079997908850090aaaaa000aaaaa5000aa5a0000000000002888800ccccc000ccccc5000cc5c000000000070cc5007
0000000008588500058885000888880000007797088888000a5aa50005aaa5000aaaaa0000000000000000000c5cc50005ccc5000ccccc00000000000ccccc00
0000000000508500005880000855855000000070085585500050a500005aa0000a55a55000000000000000000050c500005cc0000c55c550000000000c55c550
00000000022202220222022202220220077770000002200002220222000222000000000000000000000000000000000000000000000000000000000000000000
000000005222522252225222522252227999970000470220522252220047072008888880088888800aaaaaa00aaaaaa00cccccc00cccccc00000000000000000
000000005552555255525552555255520777797000407022555255520040707208000080080000800a0000a00a0000a00c0000c00c0000c00000000000000000
000000005550000005500000055005550000799000470702055005000047070708080080080080800a0a00a00a00a0a00c0c00c00c00c0c00000000000000000
000000005550055000000550000005550000799000422070000000000042222208008080080800800a00a0a00a0a00a00c00c0c00c0c00c00000000000000000
000000002555255525552555255525550777797000420222000000000042000008000080080000800a0000a00a0000a00c0000c00c0000c00000000000000000
000000002225222522252225222522257999970000420000000000000042000008888880088888800aaaaaa00aaaaaa00cccccc00cccccc00000000000000000
00000000022022202220222022202220077770000042000000000000004200000000000000000000000000000000000000000000000000000000000000000000
05555555555555555555555000000000000000000000000000000000007cc790097cc7095666677556666775000000000000000000000000000b300000000b30
555555555555555555555555000000000000000000000000000000009999c9a99a9cc79a5666667556666675000000000000000000000000000b30000000b330
55555555555500555555555500080000000000000033000000099000aaaa9aaaaaaa9aaa0566665005666650000000000000000000000000000b30000000b300
555550000500000005005555008680000000000003630000009a7900a9aaaaa9aaaaaaaa0055550000555500000000000000000000887700000b30000000b300
555500500005500000055555000840300033330003340030009aa90099a9aa9999aaaaa9007cc70000777700000000000088770008888770000b30000000b300
555555555555555555555555000004000033555000004300000990009999999aa999999a007cc7000077770000000000088887700888888000003000000b3300
555555555555555555555555000004000553555000304000000000009a9999999a999a99007cc70000777700000000c0088888800888888000000000000b3000
0555555555555555555555500000400005535550000400000000000099999a9999999a9a007cc7000077770000000000088888800888888000000000000b3000
055555500000000000000000055555555555555555555555000000000000000006000000007cc700007777000000000000000000000000000000000008000000
555555550220022001100110555555555555555555555555000000000000000066600000007cc70000777700000000c000000000000000800000000088800000
55555555288227721dd11771555555555555555555555555000990000000600006000000007cc700007777000000000000000000000000000000800008000000
55555555288eee721dd66671555505500550050000505555000990000006660000000000007cc700007777000000000000000000000000000008880000000000
555055552888eee21ddd6661555000000000000000000555000990000000600000000000007cc700007777000000000000000000000000000000800000000000
5550055502888e2001ddd610555500000000000000005555000990000000000000000000007cc700007777000000000000000000000000000000000000000000
5555055500288200001dd100555000000000000000005555000000000000000000000000007cc700007777000c00000000000080080000000000000000000000
555005550002200000011000555000000000000000000555000000000000000000000000007cc700007777000000000000000000000000000000000000000000
5550055500000000000000005550000005555550000005559999999900000000007cc700007cc70000777700007777000000000000000000000000000a000000
5550555500577000005bb0005550000055555555000055559999999904465420007cc700007cc700007777000077770000000000000000a000000000aaa00000
5550055500577770005bbbb05555000055555555000055559999999904465420007cc700007cc700007777000077770000000000000000000000a0000a000000
5555055500577770005bbbb05550000055550555000005559999999904666520007cc700007cc70000777700007777000000000000000000000aaa0000000000
555500550056077700560bbb5550000055500555000005559999999904465420007cc700007cc700007777000077770000000000000000000000a00000000000
5550005500560000005600005555000055555555000055559999999900042000007cc700c07cc70c707777070077770000000000000000000000000000000000
5550055500560000005600005555000055555555000005559999999900042000c07cc70c007cc7000077770070777707000000a00a0000000000000000000000
555005550056000000560000555000000555555000000555999999990004200007cccc7007cccc70077777700777777000000000000000000000000000000000
55500555000000900900000955500000000000000000055500000000000000000000000000000000000000000c00000000555500005555000005555555555000
55505555999909a99a90009a5555000000000000000005550446542004445420044c44200444442000000000ccc0000000055000000550000000005555000000
55500555aaaa9aaaaaaa9aaa5555000000000000000055550466652005556520044c4420044444200000c0000c00000000005000000500000000005555000000
55550555a9aaaaa9aaaaaaaa55500000000000000000055504465420066666200444442004444420000ccc000000000000000000000000000000000550000000
5555555599a9aa9999aaaaa95555050000500550055055550446542004446420044c4420044444200000c0000000000000000000000000000000000000000000
555555559999999aa999999a55555555555555555555555500042000000420000004200000042000000000000000000000000000000000000000000000000000
555555559a9999999a999a9955555555555555555555555500042000000420000004200000042000000000000000000000000000000000000000000000000000
0555555099999a9999999a9a55555555555555555555555500042000000420000004200000042000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000e745454545454545454545454545f70000000000000000000000000000000000000000000000000000000000
d5000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000f600000000000000000000e60000d6000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000c6000000000000d600000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
0000000000000000000000000000000000000000c600000000000000e60000000000f60000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
000000000000000000000000000000000000000000000000c6000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000566436
0000000000000000000000000000000000000000000000000000000000000000d600000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000566436
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000004747474747474747474747474747470000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000560000009400000000000000009400003747474747470000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000560000009500000000000000009500000000000000533600000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000560000009500000000640000009500007700000064350000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000566436
0000000000000000000000000000000000000000000000000056006300950005c400000005009500003545454545000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000560000009500041414141424009500003600000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000560063009500000000000000009500003600000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000560000009500000000000000009500003600000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000560036
00000000000000000000000000000000000000000000000000566363009500132323233300639500673600000000000000000000000000000000000000004747
47474747474747470000000000000000000000004747474747474747470000000047474747474747474747474747474747474747474747474747474747570036
00000000000000000000000000000000000000000000000000560000009500000000000000009500633700000000000000000000000000000000000000570094
0000000000000000374747000000000000474757000000000000000000370000570000000000000000000000000000000007940700c70000d7000000e7f70036
0000000000000000000000000000000000000000000000000056000000950000000000000000950000a036000000000047474747474747474747474757000095
00000000000000000000003747474747570000000000000000000000000036560000640000000000006400000000000000009500000000000000000000000036
00000000000000000000000000000000000000000000000000560000009500132323232333009500003500000000005700000000000000000000000000000095
00000000000000000000000000000000000000000000000000000000000036566304142413232323334600000000000000009500000000000000000000001636
00000000000000000000000000000000000000000000000000560063009500000000000000009500003600000000570000000000000000000000000000000095
0000000000000000000000000000000000000064000000000000000000003656000000000000000000000063000000000000950000000000000005c400343500
00000000000000000000000000000000000000000000000000566700009500000000000000009500003747474757000000000000000000000000000000640095
00000000000004240000000000000000000000000000000000000000000037570000000000000000000000540000000000009500000000000000064545450000
00000000000000000000000000000000000000000000000000005500009500000000000000009500000000000000000000000000d4000000c404142400460095
00460000000000000000000000050000000000a00000000000050000000000000000440000000000000000460000000000009500008700440000060000000000
00000000000000000000000000000000000000000000000000000045454545454545454545454545454545454545454545454545454545454545552727171774
27171717271727172717354545454545454545454545454545454545454545454545454545550000000000000000355527178427173545454545450000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000566666666666
66666666666666666666360000000000000000000000000000000000000000000000000000560000000000000000365666666666663600000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000004545454545
454545454545454545450000000000000000000000000000000000000000000000000000000045550000c400000036e74545454545f700000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000454545454545000000000000000000000000000000000000
__gff__
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000008080800000800000000000000000003030300000000101004040000000000030000030303000000040400000000000300000303031000040404040000000003101003030300000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000004b000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000074747474747474747400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000065000000000000000000730000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000004b0000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000007475000000000000000000006300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000005b00000000000000000000004b0000000000000000000000000000000000
000074740000000000000000000000000000007474747474747500000000000000000000000073740000000000000000000000000000000000000000000000000000000000000000000000000000000000000000004b00000000000000000000000000007b000000005b00000000000000000000000000000000000000000000
0075007e7300000000000000000000007474750000000000000000000000007700000000000000006300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000005b0000007a0000000000000000000000000000000000000000000000000000000000000000000000
650000007e7374747400747400000075000000000000000000000000000000535454550000000000737474000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000004b0000000000000000000000000000000000000000000000000000000000000000
650000000000000000700000737475000000000000000000000000000000007374747500000000000000007374740000000000000000000000000000000000000000000000000000000000000000005b000000007a000000000000000000000000005b0000007a0000000000000000007a000000000000000000000000000000
6500000000000000007d0000000000000000000000000000000000000000000000000000000000000000000000007374740000000000000000000000000000000000000000000000000000000000000000000000007474747474747474747474747474747474747474747474004b000000000000000000000000000000000000
650000440045000000000000000000450000000000000000007800000000005354545500004600000000000000000000007300000000000000000000000000000000000000000000000000000000000000004b00757c0000004900007d0000000049000000007d00004900007374747474747474747474747474747474000000
00545454545454545454545454545454545454545454545454550000000000630000650000000000000000000000000000006300000000000000000000000000000000000000000000000000007a0000000000757f00000000590000000000000059000000000000005900007d00000000000000000000007d00000000730000
0000000000000000000000000000000000000000000000006e650000000000636d00005454545454550000000000000000006300000000000000000000000000000000000000000000000000000000000000657e00000000005900000046000000590000004600000059000000000000000000000000000000000000007d7300
000000000000000000000000000000000000000000006e00006500000000006300006f000000000065000000000000000000630000000000000000000000000000000000000000000000000000000000007a65000000000000590000000000000059000000000000005900000000000000000000000000000000000000007f63
0000000000000000000000000000000000000000000000000065000000000063000000000000000000545500000000000053000000000000000000000000000000000000000000000000000000000000000065000000000000690044000000000068000000000000456900000000000000000000000000000000000067000063
00000000000000000000000000000000000000000000000000650000000000630000000000000000000065000000000000630000000000000000000000000000000000000000000000000000005b0000000065313232335354545454545454545454545454545454545454545454545454545455717271725354545454550063
0000000000000000000000000000000000000000000000006f650000000000630000006c000000000000650000000000006300000000000000000000000000000000000000000000000000000000000000006500000000630000007b000000005b00007a000000000000000000004b0000000065666666666300000000650063
0000000000000000000000000000000000000000000000000065000000000063000000000000000000006500000000000063000000000000000000000000000000000000000000005f00000000000000004b6500000000635b00000000000000000000000000004b000000000000000000000065666666666300000000650063
0000000000000000000000000000000000000000006d00000065000000000063006f000000000000006c6500000000000063000000000000000000000000000000005e00000000000000000000007474747475363636366300000000000000000000000000000000000000007a0000000000007e545454547f00000000650063
0000000000000000000000000000000000000000000000006e65000000000063000000000000747474747500000000000063006f0000000000000000000000000000000000000000000000747475000000007e0000000063000000007a7b00000000000000000000000000000000000000000000000000000000000000650063
00000000000000000000000000000000000000006d00747474750000000000636d74747474757f0000007e0000000000007374747474747400000000005d000000000000005d00000000757d7f000000000000000000006300000000000000000000000000004b000000007b0000000000000000000000000000000000654663
0000000000000000000000000000006c00006f000075007d000000000000007375007c00000000000000000000000000007f0000000000007300000000000074747400000000747474757f00000000000000000000003663000000000000000000004b0000000000000000000000000000000000000000000000000000650063
0000000000000000000000000000000000006c00757f00000000000000000000000000000000000000000000000000000000000000000000007374747474750043007374747500000000000000000000000000000000006300000000000000000000000000000000000000000000000000000000000000000000000000650063
000000000000000000000000000000000000006500000000000000000000000000000000000000000000000000000000000000000000000077000000000000005000007d4c0000500000440000000000450000000076530000000000000000000000000000000000000000000000000000000000000000000000000000650063
0000000000000000000000000000000000000065000000000000000000000000000000000000000000000044000000000000535454545454545454545454545454545454545454545454545454545454545454545454000000000000000000000000000000000000000000000000000000000000000000000000000000650063
000000000000000000000000000000006f000065000000000000000000000000000000000000000053545454545454545454006c0000000000000000005f000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000650063
00000000000000000000000000006c0000006d650000000000000000000000000000535454545454006f0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000654663
0000000000000000000000000000000000000000550000000000000000000000000063006c0000000000000000000000000000000000000000000000000000000000000000005e000000005d00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000650063
__sfx__
5918002015032150321503215032150321503215030150301a0321a0321a0321a0351a0301a0351a0351a0351d0321d0321d0321d0321c0321c0321c0321c0321803018030180321803218032180311503115031
011800001503515035150351503515035150351503515035150351503515035150351503515035150351503515035150351503515035150351503515035150351503515035150351503515035150351503515035
a518000009032090320903209032090320903209032090320e0320e0320e0320e0320e0320e0320e0320e03209032090320903209032090320903209032090350903209032090320903209032090320903209032
7f1800002d0352d03530035300353403534035370353703532035320353503535035390353903532035320352d0352d035300353003534035340352d0352d0352d0352d035300353003534035340353903539035
011800001503521035240352403528035280352b0352b035260352603529035290352d0352d03526035260352103521035240352403528035280352103521035150351503518035180351c0351c0351503515035
011800001505215052150521505215052150521505015055150521505215052150521505215052150501505515052150521505215052150521505215052150521505015050150521505215052150511505115051
01180000150351503200002000021503515035150351503518035180321800518005180351803518035180351c0321c03218002180021c032180021c0321c0321503515032000020000215035150351503515035
091800002103521032180021800221035210352103521035240352403224005240052403524035240352403528032280322400224002280322400228032280322103521032180021800221035210352103521035
00040000036500365001650070500b050120501505000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000200002807022630270302503021030030700207002070020700000013600000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300000b6700b6700b6700b6700b6700d0700f070120701c0701e07020070000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300000b6700b6700b6700b6700b6700d4700f470114701b4701d47020470000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300000b6700b6700b6700b6700b67022170211701f1701d1701b1701a170191701877000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300000707007070080700a0700e07015070190701e070190701e00020000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300000847008470094700a4700b4700f470184701a4701e4700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
160300002e1702b170281702417022170201701d1701a170181700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300002567025670246702467024670246702167021670216700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
311000000c4430200002000020000200002000020001b600196003300017600000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
31030000004430045000450014500f65301450020001b600196003300017600000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
360400001967019670126500625005250042500425005300053000b30000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300000000030050300503305037050370500000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__music__
01 00014344
00 00010244
00 00030402
00 01030402
00 00010402
02 05060744

