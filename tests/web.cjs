// Run against the real release export on a disposable browser profile.
const {chromium} = require('playwright')
const assert = require('node:assert/strict')
const {mkdirSync} = require('node:fs')
const base = process.env.GAME_URL || 'http://127.0.0.1:8731/'
const folder = 'output/playwright'
mkdirSync(folder,{recursive:true})
;(async () => {
  const browser=await chromium.launch({channel:process.env.CHROME_CHANNEL || 'chrome',
    args:['--enable-unsafe-swiftshader'], headless:true})
  const page=await browser.newPage({viewport:{width:1152,height:648}})
  // Observe only this disposable page's master bus. No microphone or system audio.
  await page.addInitScript(()=>{
    window.levels=[]
    const connect=AudioNode.prototype.connect
    AudioNode.prototype.connect=function(to,...args){
      const result=connect.call(this,to,...args)
      if(to===this.context.destination && !this.measured){
        this.measured=true
        const meter=this.context.createAnalyser()
        connect.call(this,meter)
        const buffer=new Float32Array(meter.fftSize)
        setInterval(()=>{
          meter.getFloatTimeDomainData(buffer)
          window.levels.push(Math.max(...buffer))
        },50)
      }
      return result
    }
  })
  const errors=[], logs=[]
  page.on('console', m => {
    logs.push(m.text())
    if (m.type()==='error' || /SCRIPT ERROR|^ERROR:/.test(m.text())) {
      if (errors.length<10) console.error(m.text())
      errors.push(m.text())
    }
  })
  page.on('pageerror', e => errors.push(e.message))
  const state=()=>page.evaluate(()=>window.oliverState)
  async function wait(test,ms=9000) {
    await page.waitForFunction(test,null,{timeout:ms})
  }
  async function screen(name) {
    await page.waitForFunction(n=>window.oliverState?.screen===n,name,{timeout:15000})
    await page.waitForTimeout(140)
  }
  async function click(x,y) {
    const b=await page.locator('#canvas').boundingBox()
    await page.mouse.click(b.x+b.width*x/960,b.y+b.height*y/540)
    await page.waitForTimeout(120)
  }
  async function shot(name) {
    await page.screenshot({path:folder+'/'+name+'.png'})
  }
  const key=k=>page.keyboard.press(k,{delay:65})
  const down=k=>page.keyboard.down(k)
  const up=k=>page.keyboard.up(k)
  const storage=()=>page.evaluate(()=>JSON.parse(localStorage.getItem('oliver.dungeon.v1')))
  const load=async()=>{await page.reload();await screen('title')}
  try {
    await page.goto(base+'?inspect=1&seed=411')
    await screen('title')
    assert(logs.some(line=>line.includes('single-threaded')))
    assert(logs.some(line=>line.includes('WebGL 2')))
    assert.equal(await page.title(),'Capes & Catacombs')
    await shot('title')
    if (!process.argv.includes('--demo-only')) {
      await click(260,430);await screen('settings')
      await click(680,123);await wait(()=>oliverState.music===60)
      await wait(()=>window.levels.some(x=>x>0.003))
      await click(622,230);await wait(()=>oliverState.mute)
      await page.waitForTimeout(850)
      await page.evaluate(()=>window.levels=[])
      await page.waitForTimeout(320)
      assert(await page.evaluate(()=>window.levels.length>0 && Math.max(...window.levels)<0.001))
      console.log('PASS Web Audio output and mute')
      await shot('settings');await click(622,230);await key('Escape')
      await screen('title');await click(190,274);await screen('select');await shot('selection')
      await click(700,480);await screen('play');await shot('game')
      const first=await state()
      assert.equal(first.hero,'knight')
      assert(first.minimap && !first.debug && !first.hardRun)
      await down('w');await wait(()=>oliverState.y<=oliverState.chestY+16);await up('w')
      const toward=first.chestX>first.x?'ArrowRight':'ArrowLeft'
      await down(toward);await wait(()=>oliverState.target==='chest');await up(toward)
      await key('Tab');await screen('bag')
      await click(466,461);await wait(()=>!oliverState.auto)
      const frozen=(await state()).time
      await shot('bag')
      assert.equal((await state()).time,frozen)
      await key('Tab');await screen('play');await key('f')
      await wait(()=>oliverState.opened && oliverState.drops===1)
      await key('f');await wait(()=>oliverState.drops===0)
      const picked=await state()
      assert.notDeepEqual(picked.gear,first.gear)
      await page.mouse.move(870,335)
      await page.mouse.down();await wait(()=>oliverState.swing>0 && oliverState.mode===0)
      await down('e');await wait(()=>oliverState.mode===1);await up('e');await page.mouse.up()
      await down('q');await wait(()=>oliverState.charge===1);await shot('charge');await up('q')
      await wait(()=>oliverState.cooldown>0 && oliverState.mode===2)
      await page.mouse.click(618,331,{button:'right'})
      await wait(()=>oliverState.parry>0)
      await down('s');await down('Shift')
      await wait(()=>oliverState.stamina<97)
      await key('Space');await wait(()=>oliverState.dodge>0)
      await up('Shift');await up('s')
      await key('m');await screen('map');await shot('map');await key('m');await screen('play')
      await key('Escape');await screen('pause');await click(480,300);await screen('controls');await shot('guide')
      await load()
      assert.deepEqual((await state()).gear,picked.gear)
      assert.equal((await state()).auto,false)
      assert.equal((await state()).music,60)
      console.log('PASS live movement, both attacks, full Q, parry, stamina, dodge, chest and inventory reload')
      // A separate economy fixture avoids grinding. Exercise real UI deductions and persistence.
      const fixture=await storage()
      fixture.coins=140;fixture.keys=2
      fixture.heroes.knight.gear.weapon=[0,0,-1]
      fixture.heroes.knight.gear.armor=[0,-1,-1]
      fixture.heroes.knight.whetstone=2
      fixture.heroes.knight.rivet=5
      fixture.heroes.knight.potion=2
      // Simulate a six-hero save from the previous version.
      for (const h of ['rogue','bard','paladin','frost','alchemist','reaper']) delete fixture.heroes[h]
      delete fixture.prefs.hard
      await page.evaluate(data=>localStorage.setItem('oliver.dungeon.v1',JSON.stringify(data)),fixture)
      await load()
      await click(125,333);await screen('shop');await shot('shop')
      await click(822,220);await wait(()=>oliverState.coins===100)
      await click(355,484);await wait(()=>oliverState.coins===0 && oliverState.keys===3)
      await click(355,484);assert.equal((await state()).keys,3)
      await key('Escape');await screen('title');await click(191,383);await screen('unlock');await shot('unlock')
      await click(710,480);await wait(()=>oliverState.keys===0 && oliverState.gear.open)
      await click(710,480);await screen('play')
      assert.equal((await state()).hero,'berserker')
      await load()
      await page.setViewportSize({width:970,height:760})
      await click(191,274);await screen('select');await click(710,480);await screen('play')
      assert.equal((await state()).max,129)
      await key('Tab');await screen('bag');await click(170,166);await click(560,378);await click(795,325)
      await wait(()=>oliverState.gear.gear.weapon[1]===1)
      await shot('equipped')
      await load()
      const saved=await storage()
      assert.equal(saved.heroes.knight.worn.weapon,1)
      assert.equal(saved.heroes.knight.gear.weapon[1],1)
      assert.equal(saved.heroes.berserker.open,true)
      assert.equal(saved.heroes.archer.tiers.max_hp,0)
      assert.equal(saved.heroes.knight.tiers.max_hp,1)
      assert.equal(Object.keys(saved.heroes).length,12)
      assert.deepEqual(saved.heroes.knight.gear.weapon,[0,1,...Array(16).fill(-1)])
      await click(260,332);await screen('sell');await shot('supplies')
      await click(817,360);await wait(()=>oliverState.coins===30)
      await click(654,276);await wait(()=>oliverState.coins===38)
      await click(654,190);await wait(()=>oliverState.coins===43)
      await click(654,276);assert.equal((await state()).coins,43)
      // Buy two pieces, cancel a sale, then confirm each sale.
      await click(480,191);await wait(()=>oliverState.coins===25 && oliverState.gear.potion===2)
      const funded=await storage()
      funded.coins+=400
      await page.evaluate(data=>localStorage.setItem('oliver.dungeon.v1',JSON.stringify(data)),funded)
      await load()
      await click(260,332);await screen('sell')
      await click(480,111);await shot('catalog')
      await click(324,206);await shot('short-sword');await click(680,392)
      await wait(()=>oliverState.coins===285 && oliverState.gear.gear.weapon[13]===0)
      await click(420,402);await shot('new-armor');await click(680,392)
      await wait(()=>oliverState.coins===55 && oliverState.gear.gear.armor[17]===0)
      await click(680,392);assert.equal((await state()).coins,55)
      await load()
      await click(190,274);await screen('select');await click(700,480);await screen('play')
      await key('Tab');await screen('bag');await click(246,162);await click(560,378)
      await wait(()=>oliverState.gear.worn.weapon===13)
      await key('Tab');await screen('play')
      await page.mouse.move(730,370);await page.mouse.down()
      await wait(()=>oliverState.swing>0 && oliverState.mode===0)
      await down('e');await wait(()=>oliverState.mode===1);await shot('short-sword-alt')
      await up('e');await page.mouse.up()
      await load();await click(190,274);await screen('select');await shot('alternate-attacks')
      assert.equal((await state()).gear.worn.weapon,13)
      await click(700,480);await screen('play')
      await key('Tab');await screen('bag');await click(170,166);await click(560,378)
      await wait(()=>oliverState.gear.worn.weapon===1)
      await load();await click(260,332);await screen('sell')
      await click(754,115);await shot('sell-gear')
      await click(677,396);await screen('confirm_sale');await shot('sale')
      await key('Escape');await screen('sell')
      assert.equal((await state()).coins,55)
      await click(677,396);await screen('confirm_sale');await click(580,380)
      await wait(()=>oliverState.coins===73 && oliverState.gear.gear.weapon[13]===-1)
      await click(677,396);await screen('confirm_sale');await click(580,380)
      await wait(()=>oliverState.coins===105 && oliverState.gear.gear.armor[17]===-1)
      await key('Escape');await screen('title')
      await click(260,430);await screen('settings')
      await click(622,335);await wait(()=>oliverState.hard)
      await load()
      assert.equal((await state()).coins,105)
      assert.equal((await state()).gear.rivet,0)
      assert.equal((await state()).gear.potion,2)
      await click(190,274);await screen('select');await click(700,480);await screen('play')
      const hard=await state()
      assert(hard.hardRun && !hard.minimap)
      await down('s');await down('Shift');await wait(()=>oliverState.y>=1020,14500)
      await up('s');await up('Shift');await shot('hard')
      await key('m');await screen('play')
      assert(!(await state()).mapAllowed)
      await key('Escape');await screen('pause');await shot('hard-pause')
      await click(480,250);await screen('pause');await key('Escape');await screen('play')
      await key('Escape');await screen('pause');await click(480,354);await screen('settings')
      await click(622,335);await wait(()=>!oliverState.hard)
      assert.equal((await state()).hardRun,true)
      await load()
      console.log('PASS legacy save, shop sales, equipment, resizing, unlocks, hard map lock and reload')
      await page.setViewportSize({width:1152,height:648})
      await click(190,274);await screen('select');await click(700,480);await screen('play')
      await down('s')
      await page.evaluate(()=>window.dispatchEvent(new Event('blur')))
      await up('s')
      await screen('pause')
      await key('Escape');await screen('play')
      await down('ArrowDown');await key('Control')
      await wait(()=>oliverState.dodge>0)
      await down('Shift')
      await wait(()=>oliverState.y>=1065,14000)
      await up('ArrowDown');await up('Shift')
      await shot('halos')
      await wait(()=>oliverState.hp<110)
      await key('Tab');await screen('bag')
      await click(178,458);await wait(()=>oliverState.gear.potion===1)
      await key('Tab');await screen('play')
      await page.waitForFunction(()=>oliverState.result==='defeat',null,{timeout:48000})
      await screen('summary');await shot('defeat')
      await click(595,435);await screen('play')
      const replay=await state()
      assert.equal(replay.hp,129)
      assert.equal(replay.gear.potion,1)
      assert.equal(replay.gear.gear.weapon[1],1)
      await load()
      assert.equal((await state()).gear.potion,1)
      console.log('PASS focus, Ctrl dodge, potion, defeat, gear and replay')
      const beforeDebug=await storage()
      await page.goto(base+'?debug=true&inspect=1&seed=411');await screen('title')
      assert.equal((await state()).debug,true)
      await shot('debug')
      for(const level of [1,2,3,4,5]) {
        await click(191,274);await screen('select')
        const hero=['rogue','bard','paladin','alchemist','reaper'][level-1]
        const [x,y]=[[335,268],[454,268],[92,379],[335,379],[454,379]][level-1]
        await click(x,y);assert.equal((await state()).hero,hero)
        await click(710,480);await screen('levels')
        if(level===1)await shot('levels')
        await click(343,160+(level-1)*60);await screen('play')
        assert.equal((await state()).floor,level)
        await page.waitForTimeout(430)
        await shot('debug-floor'+level)
        await page.mouse.move(805,327)
        await down('q');await wait(()=>oliverState.charge===1);await up('q')
        await wait(()=>oliverState.cooldown>0)
        await shot('cast-'+hero)
        // Dodge north on a sprint in both binding families, with no release delay.
        const move=['w','ArrowUp','w','ArrowUp','w'][level-1]
        const roll=['Space','Control','Control','Space','x'][level-1]
        await down('Shift');await down(move)
        await wait(()=>oliverState.stamina<97)
        const startY=(await state()).y
        await page.keyboard.press(roll)
        await wait(()=>oliverState.dodge>0.45,1800)
        await page.waitForFunction(start=>oliverState.y<start-41,startY,{timeout:1500})
        await up(move);await up('Shift')
        if(level===5) {
          // Simulate a keyboard reporting the dodge before the direction.
          await wait(()=>oliverState.dodge===0)
          await down('Shift');await page.keyboard.press('Space');await down('s')
          await wait(()=>oliverState.dodge>0.45,1800)
          await up('s')
          await wait(()=>oliverState.dodge===0)
          await down('w')
          await page.mouse.click(560,392,{button:'middle'})
          await wait(()=>oliverState.dodge>0.45,1800)
          await up('w');await up('Shift')
        }
        if(level===1) {
          await down('a');await down('w');await down('Shift')
          await wait(()=>oliverState.target==='secret',8000)
          await up('a');await up('w');await up('Shift')
          await key('f');await screen('secret')
          const visit=await state()
          await down('w');await wait(()=>oliverState.walking && oliverState.secretY<390)
          await shot('secret-walk');await up('w')
          await down('a');await wait(()=>oliverState.facing<0);await up('a')
          await wait(()=>!oliverState.walking)
          await shot('hidden-room')
          assert.equal((await state()).time,visit.time)
          await key('f');await screen('play')
          await page.waitForTimeout(160)
          assert.equal((await state()).screen,'play','One F press must leave the secret room without re-entering')
          assert((await state()).time>visit.time)
        }
        await key('Escape');await screen('pause');await click(480,428);await screen('leave')
        await click(590,340);await screen('title')
      }
      console.log('PASS upward sprint dodges, late direction, middle mouse, secret room entry and exit')
      for (const level of [1,2,3,4,5]) {
        await click(191,274);await screen('select');await click(710,480);await screen('levels')
        await click(680,160+(level-1)*60);await screen('play')
        await wait(()=>oliverState.boss)
        assert.equal((await state()).floor,level)
        assert((await state()).bossOnly)
        if(level===1) {
          // Sprint with W held and never press a third simultaneous key.
          await down('w');await down('Shift')
          await wait(()=>oliverState.stamina<97)
          const startY=(await state()).y
          await up('Shift');await page.waitForTimeout(65);await down('Shift')
          await wait(()=>oliverState.dodge>0.45,1800)
          await page.waitForFunction(y=>oliverState.y<y-45,startY,{timeout:1500})
          await up('Shift');await up('w')
          console.log('PASS two-key dodge north with W held and Shift re-pressed')
        }
        await wait(()=>oliverState.warningCount>0 && oliverState.warningProgress>=0.3)
        await shot('practice-'+level)
        await key('Escape');await screen('pause');await click(480,428);await screen('leave')
        await click(590,340);await screen('title')
      }
      await click(260,332);await screen('sell');await click(654,190)
      await wait(()=>oliverState.coins===5)
      await page.goto(base+'?inspect=1&seed=411');await screen('title')
      assert.deepEqual(await storage(),beforeDebug)
      assert(!(await state()).debug && (await state()).coins===105)
      console.log('PASS isolated debug picker for all five floors and bosses')
    }
    if (!process.argv.includes('--quick')) {
      await page.setViewportSize({width:1152,height:648})
      const before=await storage()
      await click(124,428);await screen('controls');await click(603,460);await screen('play')
      await down('Shift')
      for (const level of [1,2,3,4,5]) {
        await page.waitForFunction(l=>oliverState.floor===l && oliverState.levelTime>12 && oliverState.kills>=1,level,{timeout:60000})
        await up('Shift');await page.waitForTimeout(350);await shot('floor'+level)
        await down('Shift')
        await page.waitForFunction(l=>oliverState.floor===l && oliverState.boss,level,{timeout:60000})
        await up('Shift');await page.waitForTimeout(575);await shot('boss'+level)
        assert.equal((await state()).gates,3)
        if(level===1) {
          assert((await state()).reward)
          assert.equal((await state()).gear.gear.weapon[3],0)
          assert.equal((await state()).gear.gear.armor[3],0)
        }
        await down('Shift')
        if(level===5) {
          await wait(()=>oliverState.escaping && oliverState.screen==='play',40000)
          await up('Shift')
          const flight=await state()
          assert(flight.bossHp===0 && flight.exitX===flight.startX && flight.exitY===flight.startY)
          assert(Math.hypot(flight.x-flight.exitX,flight.y-flight.exitY)>300)
          await wait(()=>oliverState.rifts>0,10000)
          await shot('escape')
          await wait(()=>oliverState.pursuers>0,8000)
          await shot('swarm')
          await down('Shift')
        }
        await page.waitForFunction(l=>oliverState.floor===l && oliverState.screen==='portal',level,{timeout:40000})
        await up('Shift')
        const report=await state()
        assert(report.hasKey && report.portal && report.report.boss_time>0)
        assert(report.report.kills>0 && report.report.damage>=0)
        if(level===5) {
          assert(report.report.escape_time>10)
          assert(Math.hypot(report.x-report.startX,report.y-report.startY)<=54)
        }
        await shot('report-'+level)
        console.log('Cleared floor',level,report.report.kills,'monsters,',report.report.damage,'damage')
        await down('Shift')
      }
      await screen('summary');await up('Shift')
      const end=await state()
      assert.equal(end.result,'victory')
      assert.equal(end.defeated,5);assert.equal(end.keys,5)
      await shot('victory')
      await key('Escape');await screen('title')
      assert.deepEqual(await storage(),before)
      console.log('PASS web demo, all boss gates, victory, isolated save')
    }
    assert.deepEqual(errors,[])
  } catch(e) {
    console.error(await state(),logs.slice(-6))
    await shot('failure')
    throw e
  } finally { await browser.close() }
})()
