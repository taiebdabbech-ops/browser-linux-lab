// Starts from the finished snapshot, as a visitor does, and uses the machine like a person would.
import { start, read, sleep, work } from '../build/vm.mjs';

// The mission, asked for the way the page does: over the second serial port
const verdict = async () => {
  vm.host = ''; vm.tell('V'); await vm.until(() => /V \w+\n/.test(vm.host), 90, 'a verdict');
  return { text: vm.host };
};
const SSH_LOG = 'journalctl -u ssh --no-pager', ATTACKER = `$(${SSH_LOG} | grep -oE "from 10[.0-9]+" | tail -1 | cut -c6-)`;

// Name, command (or function), what the output must look like
const TESTS = [
  ['starts with the right clock', 'date +%s', t => Math.abs(+t.match(/^\d{9,}$/m) - Date.now() / 1000) < 60],
  ['knows the size of the window', 'stty size', /30 100/],
  ['has no failed service', 'systemctl --failed --no-legend --no-pager | wc -l', /^0$/m],
  ['gives root with sudo', 'sudo id', /uid=0\(root\)/],
  ['creates and removes a user', 'sudo useradd -m bob && id bob && sudo userdel -r bob 2>/dev/null; getent passwd bob | wc -l', /\(bob\)[\s\S]*^0$/m],
  ['enforces permissions', 'cat /etc/shadow', /Permission denied/],
  ['stops and starts a service', 'sudo systemctl stop ssh; systemctl is-active ssh; sudo systemctl start ssh; systemctl is-active ssh', /inactive[\s\S]*^active/m],
  ['keeps ssh on the second host when ours stops', 'sudo systemctl stop ssh; nc -d -w 5 server 22 | head -c 7; sudo systemctl start ssh', /SSH-2\.0/],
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
  ['runs nothing sent by the page', async () => {
    for (const t of ['touch /tmp/free', 'M; touch /tmp/free', 'V $(touch /tmp/free)', 'S $(touch /tmp/free) 30']) vm.tell(t);
    await sleep(3000); vm.tell('S 100 30'); await sleep(500); return vm.run('ls /tmp/free');
  }, /No such file/],
  ['mission: has no attacker before it starts', verdict, /V none/],
  ['mission: shows the attack in the journal', () => { vm.tell('M'); return vm.run(`until ${SSH_LOG} | grep "Failed password"; do sleep 1; done`); }, /from 10\.10\.0\.1\d\d /],
  ['mission: sees that the attacker gets in', verdict, /V attacker/],
  ['mission: refuses a rule for the wrong port', async () => { await vm.run(`sudo iptables -A INPUT -s ${ATTACKER} -p tcp --dport 80 -j DROP`); return verdict(); }, /V attacker/],
  ['mission: refuses a rule that blocks everyone', async () => { await vm.run('sudo iptables -F; sudo iptables -A INPUT -p tcp --dport 22 -j DROP'); return verdict(); }, /V visitors/],
  ['mission: refuses a stopped service', async () => { await vm.run('sudo iptables -F; sudo systemctl stop ssh'); return verdict(); }, /V visitors/],
  ['mission: accepts the attacker blocked', async () => { await vm.run(`sudo systemctl start ssh; sudo iptables -A INPUT -s ${ATTACKER} -j DROP`); return verdict(); }, /V done/],
];

const vm = await start({ state: read(`${work}/state.zst`) });
vm.tell(`T ${Math.floor(Date.now() / 1000)} UTC`); vm.tell('S 100 30'); await sleep(2500);
let failed = 0;
for (const [name, command, expected] of TESTS) {
  const t = Date.now(); let ok = false, text = '';
  try { ({ text } = await (typeof command === 'function' ? command() : vm.run(command))); ok = typeof expected === 'function' ? expected(text) : expected.test(text); }
  catch (e) { text = e.message; vm.type('\x03'); }
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name} (${((Date.now() - t) / 1000).toFixed(1)} s)`);
  if (!ok) { failed++; console.log(text.replace(/^/gm, '     ')); }
}
console.log(failed ? `${failed} of ${TESTS.length} failed` : `all ${TESTS.length} passed`);
process.exit(failed ? 1 : 0);
