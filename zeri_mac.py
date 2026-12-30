# how exact is a jump inside a recitation in Safari: the address itself / jumping twice / the whole file in memory / the same without its ID3 head
import json,os
from playwright.sync_api import sync_playwright
from concurrent.futures import ThreadPoolExecutor
os.makedirs('out',exist_ok=True)
JS="""async([u,mode,ts])=>{const W=ms=>new Promise(r=>setTimeout(r,ms));const a=new Audio();a.crossOrigin='anonymous';a.preload='auto';let s=u;
if(mode==='blob'||mode==='strip'){let b=await (window._bl=window._bl&&window._bu===u?window._bl:(window._bu=u,await (await fetch(u)).blob()));window._bl=b;if(mode==='strip'){const h=new Uint8Array(await b.slice(0,10).arrayBuffer());const n=10+(h[6]<<21|h[7]<<14|h[8]<<7|h[9]);b=b.slice(n,b.size,'audio/mpeg')}s=URL.createObjectURL(b)}
a.src=s;const cx=window._cx;await cx.resume();await new Promise((r,j)=>{a.onloadedmetadata=r;a.onerror=()=>j('err '+(a.error&&a.error.code));setTimeout(()=>j('no metadata'),20000)});
const src=cx.createMediaElementSource(a),p=cx.createScriptProcessor(1024,1,1);let on=0,B=[],T=[];src.connect(p);p.connect(cx.destination);p.onaudioprocess=e=>{if(!on)return;B.push(new Float32Array(e.inputBuffer.getChannelData(0)));T.push(a.currentTime)};
const out=[];for(const t of ts){a.pause();a.muted=false;const sk=()=>new Promise(r=>{a.onseeked=r;a.currentTime=t;setTimeout(r,8000)});if(mode==='first'){a.play();await W(400);await sk()}else if(mode==='again'){await sk();const pl=new Promise(r=>{a.onplaying=r;setTimeout(r,4000)});await a.play();await pl;a.onplaying=null;const x=a.currentTime;await new Promise(r=>{a.onseeked=r;a.currentTime=x;setTimeout(r,5000)})}else if(mode==='mute'){a.muted=true;const pl=new Promise(r=>{a.onplaying=r;setTimeout(r,4000)});await a.play();await pl;a.onplaying=null;await sk();a.muted=false}else{await sk();await a.play()}await W(700);B=[];T=[];on=1;await W(3600);on=0;
const f=new Int16Array(B.length*1024);B.forEach((x,i)=>{for(let j=0;j<1024;j++)f[i*1024+j]=Math.max(-1,Math.min(1,x[j]))*32767});const u8=new Uint8Array(f.buffer);let st='';for(let i=0;i<u8.length;i+=8192)st+=String.fromCharCode(...u8.subarray(i,i+8192));out.push([t,T,btoa(st)])}
a.pause();a.src='';return [a.duration,cx.sampleRate,out]}"""
F=[('yasser-dosari',36,[20,100,400,800]),('abdulrahman-sudais',36,[20,200,600]),('idrees-abkar',36,[20,300,900]),('maher-muaiqly',18,[20,300,1200]),('saad-ghamdi',36,[20,300,700]),('mishary-alafasy',2,[60,900,5000])]
def run(j):
    r,n,ts=j; o={}
    with sync_playwright() as p:
        b=p.webkit.launch(headless=False); g=b.new_context(bypass_csp=True).new_page(); g.goto('https://hoxhallaret.github.io/robots.txt'); g.evaluate("document.addEventListener('click',()=>{window._cx=window._cx||new AudioContext();_cx.resume()},true)"); g.mouse.click(5,5); g.wait_for_timeout(400)
        for m in ('url','first','again','mute'):
            try: o[m]=g.evaluate(JS,[f'https://cdn.mp3quran.net/audio/{r}/r1/{n:03d}.mp3',m,ts])
            except Exception as e: o[m]=str(e)[:200]; print('FAIL',r,n,m,o[m],flush=True)
        b.close()
    json.dump(o,open(f'out/{r}_{n}.json','w')); print(r,n,'done',flush=True)
with ThreadPoolExecutor(3) as e: list(e.map(run,F))
