// Boots the machine once, lets it settle, and saves its memory: visitors skip the 80-second boot.
import fs from 'node:fs';
import { start, sleep, work } from './vm.mjs';

const vm = await start(), prompt = /student@lab:.*\$ $/;
console.log('Booting');
await vm.until(() => prompt.test(vm.screen), 600, 'the first prompt');
await sleep(10000);

console.log('Preparing');
vm.screen = ''; vm.tell('X');
await vm.until(() => vm.host.includes('SNAP'), 600, 'the machine to be ready');
if (!prompt.test(vm.screen)) throw Error('no prompt after the restart:\n' + vm.screen);
await sleep(2500);

fs.writeFileSync(`${work}/state.bin`, Buffer.from(await vm.emulator.save_state()));
fs.writeFileSync(`${work}/greeting.txt`, '\r\n' + vm.screen.slice(vm.screen.indexOf('  Your user')));
console.log('Saved', (fs.statSync(`${work}/state.bin`).size / 1e6).toFixed(0), 'MB');
process.exit();
