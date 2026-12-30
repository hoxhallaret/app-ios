import json,os
from playwright.sync_api import sync_playwright
os.makedirs('out',exist_ok=True)
INIT="""const OA=window.Audio;window.Audio=function(){const a=new OA(...arguments);a.crossOrigin='anonymous';window._au=a;return a};window.Audio.prototype=OA.prototype;
localStorage.setItem('hx-onb','true');localStorage.setItem('hx-pal','"qielli"');"""
TAP="""()=>{const cx=window._cx=new AudioContext();cx.resume();const b=document.createElement('button');document.body.append(b);window._L=[];window._B=[];window._on=0;return cx.sampleRate}"""
HOOK="""()=>{if(window._src)return 1;const cx=_cx,s=window._src=cx.createMediaElementSource(_au),p=window._p=cx.createScriptProcessor(1024,1,1);s.connect(p);s.connect(cx.destination);p.connect(cx.destination);p.onaudioprocess=e=>{if(!_on)return;const w=document.querySelector('.rz-c');let k='';if(w){const l=w.closest('[data-k]');k=l?l.dataset.k:'';const W=l&&l.classList.contains('ay')?[...l.querySelectorAll('.rw')]:[...document.querySelectorAll('#mPage [data-k="'+k+'"]')];k+=':'+W.indexOf(w)}
_L.push([performance.now(),_au.currentTime,k]);_B.push(new Float32Array(e.inputBuffer.getChannelData(0)))};return 0}"""
GET="""()=>{_on=0;const f=new Int16Array(_B.length*1024);_B.forEach((x,i)=>{for(let j=0;j<1024;j++)f[i*1024+j]=Math.max(-1,Math.min(1,x[j]))*32767});const u=new Uint8Array(f.buffer);let s='';for(let i=0;i<u.length;i+=8192)s+=String.fromCharCode(...u.subarray(i,i+8192));const r=[_L,btoa(s),_cx.state,_cx.sampleRate];_L=[];_B=[];return r}"""
J=[('mishary-alafasy',2,900),('yasser-dosari',36,100),('maher-muaiqly',18,0),('idrees-abkar',112,0),('abdulrahman-sudais',36,200)]
with sync_playwright() as p:
    b=p.webkit.launch(headless=False); c=b.new_context(viewport={'width':390,'height':844},bypass_csp=True); c.add_init_script(INIT); g=c.new_page(); g.on('pageerror',lambda e:print('ERR',e))
    g.goto('https://hoxhallaret.github.io/#kuran'); g.wait_for_function("window.HX&&HX.rz&&window.QM",timeout=40000); g.wait_for_timeout(2500)
    g.evaluate("document.addEventListener('click',()=>{if(!window._cx){"+TAP[5:-1]+"}},{once:true,capture:true})"); g.mouse.click(5,300); g.wait_for_timeout(500); print(g.evaluate("[!!window._cx,window._cx&&_cx.state]"))
    for r,n,t in J:
        try:
            g.evaluate(f"HX.rz.play({n},'{r}',{t});HX.rz.show()"); g.wait_for_timeout(600); g.evaluate(HOOK); g.evaluate("_on=1"); g.wait_for_timeout(24000); L,B,st,sr=g.evaluate(GET); json.dump([L,B,sr],open(f'out/{r}_{n}_{t}.json','w')); print(r,n,t,st,sr,len(L),L[:1],L[-1:],g.evaluate("[_au.paused,_au.error&&_au.error.code,HX.rz.state()]"))
        except Exception as e: print('FAIL',r,n,str(e)[:300])
    g.screenshot(path='out/s.png'); b.close()
