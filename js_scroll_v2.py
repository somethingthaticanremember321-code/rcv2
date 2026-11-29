import urllib.request
import json
import time

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

js_code = "javascript:(async function(){const t=['Morocco','Egypt','Saudi Arabia','Turkey'];let rm=[...t];const w=ms=>new Promise(r=>setTimeout(r,ms));const fr=document.querySelector('tr, [role=\"row\"]');let s=document.scrollingElement;if(fr){let p=fr.parentElement;while(p&&p!==document.body){const st=window.getComputedStyle(p);if(st.overflowY==='auto'||st.overflowY==='scroll'||st.overflowY==='overlay'){s=p;break;}p=p.parentElement;}}s.scrollTop=0;await w(500);for(let i=0;i<50;i++){const rs=document.querySelectorAll('tr, [role=\"row\"]');for(let r of rs){const txt=r.textContent;for(let c of rm){if(txt.includes(c)){const cb=r.querySelector('input[type=\"checkbox\"], [role=\"checkbox\"], div[role=\"checkbox\"]');if(cb){if(cb.tagName==='INPUT'){if(!cb.checked)cb.click();}else{if(cb.getAttribute('aria-checked')!=='true')cb.click();}}rm=rm.filter(x=>x!==c);}}}if(rm.length===0)break;s.scrollTop+=600;await w(400);}const b=Array.from(document.querySelectorAll('button')).find(b=>b.textContent.trim()==='Set price');if(b)b.click();})();"

print('Pressing F6...')
send_key('f6')
time.sleep(1)
print('Typing JS...')
type_text(js_code)
time.sleep(1)
print('Pressing Enter...')
send_key('enter')
time.sleep(20)
