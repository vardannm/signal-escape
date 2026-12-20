// Regenerate the short, original synth stings with node tool/sound.cjs.
const fs = require('node:fs');
function sound(name, notes, seconds) {
  const rate=24000, count=Math.floor(seconds*rate), size=notes.length*count*2;
  const buf=Buffer.alloc(size+44);
  buf.write('RIFF');
  buf.writeUInt32LE(size+36,4);
  buf.write('WAVEfmt ',8);
  [16,1,1,rate,rate*2,2,16].forEach((v,i)=> {
    const o=[16,20,22,24,28,32,34][i];
    if([0,3,4].includes(i))buf.writeUInt32LE(v,o);
    else buf.writeUInt16LE(v,o);
  });
  buf.write('data',36);
  buf.writeUInt32LE(size,40);
  notes.forEach((hz,n)=>{
    for(let i=0;i<count;i++){
      const t=i/rate,phase=2*Math.PI*t*hz;
      const env=Math.min(1,t*500)*Math.pow(1-i/count,2);
      buf.writeInt16LE(8500*env*(Math.sin(phase)+.21*Math.sin(phase*2)),44+(n*count+i)*2);
    }
  });
  fs.writeFileSync('assets/'+name+'.wav',buf);
}
sound('switch',[880,1320],.045);
sound('go',[330,660],.12);
sound('escape',[523,659,784,1047],.17);
sound('busted',[294,220,147],.18);
