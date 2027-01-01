// Puts Mediabunny into page.html, so that the tool is one file that works offline.
import { readFileSync, writeFileSync } from 'node:fs';
const read = f => readFileSync(new URL(f, import.meta.url), 'utf8');
const { version } = JSON.parse(read('node_modules/mediabunny/package.json'));
const lib = read('src/mb.min.js').replaceAll('</script', '<\\/script');
const note = `/* Mediabunny ${version}, MPL-2.0, https://github.com/Vanilagy/mediabunny */\n`;
writeFileSync(new URL('AeroRush_Stick_Video.html', import.meta.url), read('src/page.html').replace('/*MB*/', () => note + lib));
