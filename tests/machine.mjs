// Starts from the finished snapshot, as a visitor does, and uses the machine like a person would.
import { start, read, sleep, work } from '../build/vm.mjs';

const TESTS = [
  ['starts with the right clock', 'date +%s', t => Math.abs(+t.match(/^\d{9,}$/m) - Date.now() / 1000) < 60],
  ['knows the size of the window', 'stty size', /30 100/],
  ['has no failed service', 'systemctl --failed --no-legend --no-pager | wc -l', /^0$/m],
  ['gives root with sudo', 'sudo id', /uid=0\(root\)/],
  ['creates and removes a user', 'sudo useradd -m bob && id bob && sudo userdel -r bob 2>/dev/null; getent passwd bob | wc -l', /\(bob\)[\s\S]*^0$/m],
  ['enforces permissions', 'cat /etc/shadow', /Permission denied/],
  ['stops and starts a service', 'sudo systemctl stop ssh; systemctl is-active ssh; sudo systemctl start ssh; systemctl is-active ssh', /inactive[\s\S]*^active/m],
  ['reaches the second host', 'ping -c 2 server', / 0% packet loss/],
  ['resolves its name over DNS', 'nslookup server', /10\.10\.0\.20/],
  ['reads its web page', 'curl -s http://server', /It works/],
  ['finds its open ports', 'nmap -p 20-100 server', /22\/tcp +open[\s\S]*80\/tcp +open/],
  ['captures packets', 'sudo timeout 8 tcpdump -c 2 -ni eth0 icmp 2>/dev/null & sleep 4; ping -c 2 -q server >/dev/null; wait', /echo request[\s\S]*echo reply/],
  ['blocks traffic with the firewall', 'sudo iptables -A OUTPUT -d 10.10.0.20 -p tcp --dport 80 -j REJECT; curl -sS server; sudo iptables -F; curl -s server', /Couldn't connect[\s\S]*It works/],
  ['has no way out to the internet', 'ping -c 1 -W 1 1.1.1.1', /unreachable/],
  ['shows manual pages', 'man ls | head -4', /list directory contents|LS\(1\)/],
  ['runs Python', 'python3 -c "print(2**100)"', /1267650600228229401496703205376/],
  ['makes a commit', 'cd $(mktemp -d) && git init -q && git -c user.name=a -c user.email=a@b commit -q --allow-empty -m first && git log --oneline; cd', /first/],
  ['has the sample files', "grep Failed ~/practice/auth.log | awk '{print $(NF-3)}' | sort | uniq -c | sort -rn | head -1", /203\.0\.113\.66/],
];

const vm = await start({ state: read(`${work}/state.zst`) });
vm.tell(`T ${Math.floor(Date.now() / 1000)} UTC`); vm.tell('S 100 30'); await sleep(2500);
let failed = 0;
for (const [name, command, expected] of TESTS) {
  const t = Date.now(); let ok = false, text = '';
  try { ({ text } = await vm.run(command)); ok = typeof expected === 'function' ? expected(text) : expected.test(text); }
  catch (e) { text = e.message; vm.type('\x03'); }
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name} (${((Date.now() - t) / 1000).toFixed(1)} s)`);
  if (!ok) { failed++; console.log(text.replace(/^/gm, '     ')); }
}
console.log(failed ? `${failed} of ${TESTS.length} failed` : `all ${TESTS.length} passed`);
process.exit(failed ? 1 : 0);
