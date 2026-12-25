// Checks a mission on a copy of the machine, so the attack never touches the visitor's own.
// The copy lives in its own thread: the page stays smooth, and ending the thread gives all its memory back.
importScripts('lib/libv86.js');
onunhandledrejection = () => postMessage('failed');      // most often: not enough memory for a second machine
onmessage = async ({ data }) => {
  const twin = new V86({ ...data.hardware, initial_state: { buffer: data.state } }); let answer = '';
  await new Promise((ok, no) => { twin.add_listener('emulator-ready', ok); setTimeout(() => no(Error('the copy did not start')), 30000); });
  twin.add_listener('serial1-output-byte', b => {
    answer += String.fromCharCode(b);
    const verdict = answer.match(/V (\w+)\n/); if (verdict) postMessage(verdict[1]);
  });
  await twin.run(); twin.serial_send_bytes(1, new TextEncoder().encode('V\n'));
};
