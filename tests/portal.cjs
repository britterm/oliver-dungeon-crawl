// Real-time boss practice using the same read-only snapshot as web.cjs.
// The Berserker follows King Ribbit, attacks, heals and visits both services.
const {chromium} = require('playwright')
const assert = require('node:assert/strict')
const {mkdirSync} = require('node:fs')
const folder = 'output/playwright'
mkdirSync(folder,{recursive:true})
;(async()=>{
  const browser=await chromium.launch({channel:process.env.CHROME_CHANNEL || 'chrome',
    args:['--enable-unsafe-swiftshader'],headless:true})
  const page=await browser.newPage({viewport:{width:960,height:540}})
  const {keyboard,mouse}=page
  const read=()=>page.evaluate(()=>window.oliverState)
  const shot=name=>page.screenshot({path:folder+'/'+name+'.png'})
  async function screen(name) {
    await page.waitForFunction(x=>window.oliverState?.screen===x,name,{timeout:16000})
    await page.waitForTimeout(200)
  }
  async function click(x,y) {
    await mouse.click(x,y)
    await page.waitForTimeout(170)
  }
  const held=new Set()
  async function toggle(code,on) {
    if (on && !held.has(code)) {
      await keyboard.down(code)
      held.add(code)
    } else if (!on && held.has(code)) {
      await keyboard.up(code)
      held.delete(code)
    }
  }
  try {
    const base=process.env.GAME_URL||'http://127.0.0.1:8731/'
    await page.goto(base+'?debug=true&seed=411&inspect=1')
    await screen('title');await click(190,274);await screen('select')
    await click(454,153);await click(710,480);await screen('levels')
    await click(678,161);await screen('play')
    assert.equal((await read()).hero,'berserker')
    await mouse.move(480,90);await mouse.down()
    let attacking=true,nextCharge=0
    for(let step=0;step<1250;step++) {
      const s=await read()
      assert.equal(s.screen,'play')
      const x=(s.hasKey?s.exitX:s.bossX)-s.x,y=(s.hasKey?s.exitY:s.bossY)-s.y
      const dist=Math.hypot(x,y)||1
      const reach=s.bossHp>0?27:12
      await toggle('w',y < -reach);await toggle('s',y > reach)
      await toggle('a',x < -reach);await toggle('d',x>reach)
      if(s.bossHp>0) {
        await mouse.move(480+x*165/dist,270+y*165/dist)
        if(s.hp<88 && s.gear.potion>0)await keyboard.press('h')
        if(s.cooldown<=0 && s.time>nextCharge)await toggle('q',true)
        if(s.charge>=1 && dist<90) {
          await toggle('q',false)
          nextCharge=s.time+1
        }
        if(s.parry<=0 && dist<70)await keyboard.press('r',{delay:20})
      } else if(attacking) {
        attacking=false
        await mouse.up()
        await toggle('q',false)
      }
      if(s.hasKey && s.target==='exit') {
        for(const c of held)await toggle(c,false)
        await shot('duel-exit')
        await keyboard.press('f',{delay:55})
        break
      }
      await page.waitForTimeout(45)
    }
    await screen('portal')
    await shot('duel-portal')
    const report=await read()
    assert(report.hasKey && report.portal && report.bossOnly && report.report.boss_time>0)
    assert.equal(report.report.kills,1)
    await click(390,444);await screen('sell')
    if(report.gear.potion>0) {
      await click(657,194)
      assert.equal((await read()).coins,5)
    }
    await click(760,466);await screen('shop')
    await click(100,484);await screen('portal')
    assert.deepEqual((await read()).report,report.report)
    await click(220,447);await screen('play')
    const room=await read()
    assert.equal(room.bossHp,0)
    assert.equal(room.keys,1)
    assert.equal(room.target,'exit')
    await keyboard.press('f',{delay:55});await screen('portal')
    await click(726,450);await screen('summary')
    assert.equal((await read()).result,'victory')
    console.log('PASS browser duel, key, report, shop, upgrades, room return, portal and completion')
  } catch(error) {
    await shot('duel-failed')
    console.error(await read())
    throw error
  } finally {await browser.close()}
})()
