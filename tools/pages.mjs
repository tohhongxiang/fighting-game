import puppeteer from 'puppeteer-core'
import fs from 'node:fs'

const folder = process.argv[2]
const browser = await puppeteer.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true })
for (const file of fs.readdirSync(folder).filter((f) => f.endsWith('.html'))) {
  const page = await browser.newPage()
  await page.setViewport({ width: 1800, height: 100 })
  await page.goto(`file:///${folder}/${file}`)
  await page.screenshot({ path: `${folder}/${file.replace('html', 'png')}`, fullPage: true })
}
await browser.close()
