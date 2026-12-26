const fs=require('node:fs'),path=require('node:path'),{createRequire}=require('node:module')
const [url,output,runtime,configPath]=process.argv.slice(2)
fs.mkdirSync(output,{recursive:true})
const requireLocal=createRequire(path.join(runtime,'node_modules/playwright/package.json'))
let chromium
try{({chromium}=requireLocal('playwright'))}catch(error){console.error(error);process.exit(75)}
const config=JSON.parse(fs.readFileSync(configPath,'utf8'))
let browser
async function transient(error){error.exitCode=75;throw error}
;(async()=>{try{
 browser=await chromium.launch({...config.browser.launchOptions,headless:true,timeout:30000}).catch(transient)
 for(const [name,width,height] of [['desktop',1440,900],['mobile',390,844]]){
  const page=await browser.newPage({viewport:{width,height},isMobile:name==='mobile'}).catch(transient)
  const defects=[]
  page.setDefaultTimeout(30000)
  page.on('pageerror',e=>{defects.push(e.stack||e.message);console.error(`Page error (${name}): ${e.stack||e.message}`)})
  page.on('console',m=>{if(m.type()==='error')console.error(`Console error (${name}): ${m.text()}`)})
  page.on('requestfailed',request=>console.error(`Request failed (${name}): ${request.url()} ${request.failure()?.errorText||''}`))
  page.on('response',response=>{if(response.status()>=400)console.error(`HTTP ${response.status()} (${name}): ${response.url()}`)})
  let response
  try{response=await page.goto(url,{waitUntil:'load',timeout:45000})}catch(error){await transient(error)}
  if(!response)await transient(new Error('Navigation returned no response'))
  const status=response.status()
  if(!response.ok()){const e=new Error(`HTTP ${status} loading preview`);e.exitCode=[408,429,500,502,503,504].includes(status)?75:1;throw e}
  await page.waitForFunction(()=>{const b=document.body;if(!b)return false;const s=getComputedStyle(b);return s.visibility!=='hidden'&&s.display!=='none'&&b.getBoundingClientRect().width>0&&b.getBoundingClientRect().height>0},null,{timeout:30000}).catch(e=>{e.exitCode=1;throw e})
  await page.waitForTimeout(1200)
  const start=page.locator('#startbtn')
  if(await start.isVisible().catch(()=>false)){await start.click({timeout:5000}).catch(e=>{e.exitCode=1;throw e});await page.waitForTimeout(5000)}
  await page.screenshot({path:path.join(output,`final-${name}.png`),timeout:30000}).catch(async e=>{if(e.name==='TimeoutError'||!browser.isConnected())await transient(e);throw e})
  if(defects.length)throw new Error(`Rendering defects (${name}): ${defects.join('; ')}`)
  await page.close()
 }
}catch(error){console.error(error);process.exitCode=error.exitCode||1}finally{if(browser)await browser.close().catch(error=>{console.error(error);process.exitCode||=75})}
})()
