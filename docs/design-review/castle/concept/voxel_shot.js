const {chromium}=require('playwright');const http=require('http'),fs=require('fs'),path=require('path');
const srv=http.createServer((q,s)=>{const f=path.join(__dirname,decodeURIComponent(q.url.split('?')[0]));if(!f.startsWith(__dirname)||!fs.existsSync(f)){s.writeHead(404);return s.end()}s.writeHead(200,{'content-type':f.endsWith('.js')?'text/javascript':'text/html'});fs.createReadStream(f).pipe(s)}).listen(0,async()=>{
const port=srv.address().port,b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const open=async(q,w,h)=>{const p=await b.newPage({viewport:{width:w,height:h}});p.on('console',m=>m.type()==='error'&&console.log('ERR',m.text()));p.on('pageerror',e=>console.log('PAGE',e.message));await p.goto(`http://localhost:${port}/voxel.html?${q}&w=${w}&h=${h}`);await p.waitForFunction('window.done',null,{timeout:120000});return p};
const grab=async(p,t,out)=>{const [l,d]=await p.evaluate(t=>[window.frame(t),document.querySelector('canvas').toDataURL('image/jpeg',.93)],t);fs.writeFileSync(out,Buffer.from(d.split(',')[1],'base64'));return l};
for(const a of process.argv.slice(2)){const[q,out,w,h,ts]=a.split('|');const p=await open(q,+w,+h);
 if(!ts){await grab(p,0,out);console.log(out,await p.evaluate('window.cubes'))}
 else{const[from,to,fps]=ts.split(':').map(Number);const log=[];let i=Math.round(from*fps);for(let t=from;t<to-1e-6;t+=1/fps)log.push([+t.toFixed(3),+(await grab(p,t,out.replace('%',String(i++).padStart(4,'0')))).toFixed(3)]);fs.writeFileSync(path.join(path.dirname(out),`left${from}.json`),JSON.stringify(log));console.log(i,'frames')}
 await p.close()}
await b.close();srv.close()});
