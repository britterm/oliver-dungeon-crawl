// Click the actual canvas buttons using the centers from the opt-in read-only
// snapshot. This requires a real export, in a new disposable Chrome context.
const {chromium}=require('playwright')
const assert=require('node:assert/strict')
const {mkdirSync}=require('node:fs')
const folder='output/playwright'
const base=process.env.GAME_URL || 'http://127.0.0.1:8731/'
mkdirSync(folder,{recursive:true})
;(async()=>{
  const browser=await chromium.launch({channel:process.env.CHROME_CHANNEL || 'chrome',
    args:['--enable-unsafe-swiftshader'],headless:true})
  const page=await browser.newPage({viewport:{width:960,height:540}})
  const errors=[]
  page.on('pageerror',e=>errors.push(e.message))
  page.on('console',m=>{
    if (m.type()==='error' || /SCRIPT ERROR|^ERROR:/.test(m.text())) errors.push(m.text())
  })
  const read=()=>page.evaluate(()=>window.oliverState)
  const wait=fn=>page.waitForFunction(fn,null,{timeout:9000})
  const shot=name=>page.screenshot({path:folder+'/'+name+'.png'})
  const key=k=>page.keyboard.press(k,{delay:55})
  async function screen(name) {
    await page.waitForFunction(n=>window.oliverState?.screen===n &&
      (!['rooms','levels'].includes(n) || Object.keys(oliverState.picks).length>1),name,{timeout:22000})
    await page.waitForTimeout(95)
  }
  async function pick(id,destination='play') {
    const state=await read()
    assert(state.picks?.[id],id+' missing on '+state.screen)
    await page.mouse.click(...state.picks[id])
    await screen(destination)
    if(id.startsWith('jump/')) assert.equal((await read()).jump,id)
  }
  async function menu() {await key('j');await screen('levels')}
  async function openMenu(seed) {
    await page.goto(base+'?debug=true&inspect=1&seed='+seed)
    await screen('title')
    await page.mouse.click(191,274);await screen('select')
    await page.mouse.click(710,480);await screen('levels')
    assert.equal((await read()).practiceSeed,seed)
  }
  try {
    await openMenu(411)
    await shot('picker')
    await pick('jump/escape/5')
    const start=await read()
    assert(start.escaping && start.hasKey && start.rifts>0 && start.gates===3 && start.floor===5)
    await shot('enemy-run')
    await wait(()=>oliverState.pursuers>0)
    await key('t');await wait(()=>oliverState.rifts>0 && oliverState.pursuers===0)
    const retry=await read()
    assert(retry.time<1 && retry.hero===start.hero && retry.x===start.x && retry.y===start.y)
    await menu()
    await pick('jump/secret/1','secret')
    await page.keyboard.down('d')
    await wait(()=>oliverState.walking && oliverState.secretX>505)
    await page.keyboard.up('d')
    // Keep the secret room footstep trail active through several fades.
    for(const dir of ['w','a','s','d']) {
      await page.keyboard.down(dir);await page.waitForTimeout(620);await page.keyboard.up(dir)
    }
    await key('f');await screen('play')
    assert.equal((await read()).target,'secret')
    await menu()
    console.log('PASS enemy run, live swarm, same-seed retry and walkable secret')
    for(let i=1;i<=5;i++){
      await pick('rooms/'+i,'rooms')
      const rooms=Object.keys((await read()).picks).filter(k=>k.startsWith('jump/room/'))
      assert.equal(rooms.length,14+i)
      if(i===5)await shot('room-board')
      await pick('jump/room/'+i+'/'+(rooms.length-2))
      assert.equal((await read()).room,rooms.length-2)
      await menu()
      await pick('rooms/'+i,'rooms')
      const gate=(i-1)%3
      await pick('jump/gate/'+i+'/'+gate)
      const state=await read()
      assert.equal(state.target,'gate')
      assert.equal(state.gates,gate)
      await key('f')
      await page.waitForFunction(n=>oliverState.gates===n,gate+1,{timeout:2000})
      await menu()
      await pick('jump/fierce/'+i)
      const boss=await read()
      assert(boss.boss && boss.bossOnly && boss.bossHp===boss.bossMax/2)
      await wait(()=>oliverState.warningCount>0 && oliverState.warningProgress>0.32)
      const warning=await read()
      await shot('phase-two-'+i)
      console.log('Floor',i,rooms.length,'rooms, phase two',warning.warningKind,warning.warningCount,warning.warningElement)
      await menu()
    }
    await pick('rooms/5','rooms')
    await pick('swarm','rooms')
    await wait(()=>!!oliverState.picks?.['jump/swarm/5/0'])
    await shot('swarm-board')
    await pick('jump/swarm/5/7')
    assert((await read()).escaping && (await read()).room===7 && (await read()).rifts>0)
    await menu()
    await pick('rooms/3','rooms')
    await pick('jump/relic/3')
    assert((await read()).reward && (await read()).target==='chest')
    await key('f')
    await wait(()=>oliverState.gear.gear.armor[3]>=0 && oliverState.gear.gear.weapon[3]>=0)
    await menu()
    await pick('jump/portal/4','portal')
    await page.mouse.click(390,447);await screen('sell')
    await key('Escape');await screen('portal')
    await page.mouse.click(526,447);await screen('shop')
    await key('Escape');await screen('portal')
    await page.mouse.click(720,447);await screen('play')
    assert.equal((await read()).floor,5)
    await menu()
    await pick('jump/portal/5','portal')
    await page.mouse.click(218,447);await screen('play')
    assert.equal((await read()).target,'exit')
    await key('f');await screen('portal')
    await page.mouse.click(721,447);await screen('summary')
    assert.equal((await read()).result,'victory')
    for(const [kind,level] of [['defeat',1],['victory',5]]) {
      await menu();await pick('jump/'+kind+'/'+level,'summary')
      assert.equal((await read()).result,kind)
    }
    await menu()
    await pick('fund','levels')
    await wait(()=>oliverState.coins===1000)
    for(const service of ['sell','shop']){
      await pick('service/'+service,service)
      await key('Escape');await screen('levels')
    }
    await pick('reroll','levels')
    await wait(()=>oliverState.practiceSeed!==411)
    await page.reload();await screen('title')
    assert.equal((await read()).coins,0)
    assert.equal(await page.evaluate(()=>localStorage.getItem('oliver.dungeon.v1')),null)
    if(process.argv.includes('--elements')) {
      // These layouts lead with an elemental attack at half health.
      await openMenu(10)
      for (const [i,element] of [[2,'spore'],[3,'fire'],[4,'tide'],[5,'star']]) {
        if (i===3) await openMenu(1)
        await pick('jump/fierce/'+i)
        await wait(()=>oliverState.warningCount>0 && oliverState.warningProgress>0.3)
        const mark=await read()
        assert.equal(mark.warningElement,element)
        if(i===2) assert.equal(mark.warningCount,15)
        await shot('element-'+i)
        await menu()
      }
      console.log('PASS elemental forecasts and fifteen-way volleys')
    }
    assert.deepEqual(errors,[])
    console.log('PASS room jumps, gates, boss phases, relic pair, portals, endings, services and temporary profile')
  } catch(e) {
    console.error(await read(),errors.slice(0,4))
    await shot('practice-failed')
    throw e
  } finally {
    await page.close()
    await browser.close()
  }
})()
