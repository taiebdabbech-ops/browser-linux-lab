// Runs the machine in Node, for the snapshot and the tests.
import { V86 } from 'v86';
import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';

const MB = 1 << 20;
export const work = process.env.W || path.join(import.meta.dirname, '../work');
export const sleep = ms => new Promise(r => setTimeout(r, ms));
export const read = f => { const b = fs.readFileSync(f); return b.buffer.slice(b.byteOffset, b.byteOffset + b.length); };

// The page must use the same memory sizes and serial ports, or the snapshot does not fit.
const HARDWARE = { memory_size: 384 * MB, vga_memory_size: 2 * MB, uart1: true, disable_speaker: true };
const CMDLINE = 'console=ttyS0,115200 quiet loglevel=3 panic=-1 noapic nolapic acpi=off pci=nomsi tsc=reliable mitigations=off ' +
  'random.trust_cpu=on systemd.show_status=0 systemd.getty_auto=no net.ifnames=0 fb_tunnels=none dummy.numdummies=0';

const cold = () => ({
  bios: { buffer: read(`${work}/seabios.bin`) }, vga_bios: { buffer: read(`${work}/vgabios.bin`) },
  bzimage: { buffer: read(`${work}/bzImage`) }, initrd: { buffer: read(`${work}/initramfs.cpio`) }, cmdline: CMDLINE,
});

/** Starts from a saved state if given, otherwise boots the kernel. */
export async function start({ state } = {}) {
  const wasm_path = path.join(path.dirname(createRequire(import.meta.url).resolve('v86')), 'v86.wasm');
  const emulator = new V86({ wasm_path, ...HARDWARE, autostart: false, ...(state ? { initial_state: { buffer: state } } : cold()) });
  const vm = { emulator, screen: '', host: '' }, utf8 = new TextDecoder(), enc = new TextEncoder();
  emulator.add_listener('serial0-output-byte', b => { vm.screen += utf8.decode(new Uint8Array([b]), { stream: true }); });
  emulator.add_listener('serial1-output-byte', b => { vm.host += String.fromCharCode(b); });
  vm.type = t => emulator.serial_send_bytes(0, enc.encode(t));
  vm.tell = t => emulator.serial_send_bytes(1, enc.encode(t + '\n'));
  vm.until = async (test, seconds, what) => {
    const end = Date.now() + seconds * 1000;
    while (!test()) { if (Date.now() > end) throw Error(`timed out waiting for ${what}\n${vm.screen.slice(-1500)}`); await sleep(50); }
  };
  let n = 0;
  // Types a command, waits for it to finish, and returns its exit code and output.
  vm.run = async (cmd, seconds = 90) => {
    const id = `done${++n}`; vm.screen = ''; vm.type(`${cmd}; echo "<${id}":$?">"\n`);
    let m; await vm.until(() => (m = vm.screen.match(new RegExp(`<${id}:(\\d+)>`))), seconds, cmd);
    const text = vm.screen.slice(0, m.index).replace(/\x1b\[[0-9;?]*[a-zA-Z]|\x1b\][^\x07]*\x07/g, '').replace(/\r/g, '');
    return { code: +m[1], text };
  };
  await new Promise(ok => emulator.add_listener('emulator-ready', ok));
  await emulator.run();
  return vm;
}
