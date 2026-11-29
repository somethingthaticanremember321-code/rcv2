import urllib.request
import json
import time

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

js_code = "javascript:(async function(){const t=['Morocco','Egypt','Saudi Arabia','Turkey'];let rm=[...t];const w=ms=>new Promise(r=>setTimeout(r,ms));window.scrollTo(0,0);await w(500);for(let i=0;i<30;i++){const rs=document.querySelectorAll('tr, [role=\"row\"]');for(let r of rs){const txt=r.textContent;for(let c of rm){if(txt.includes(c)){const cb=r.querySelector('input[type=\"checkbox\"], [role=\"checkbox\"], div[role=\"checkbox\"]');if(cb&&!cb.checked&&cb.getAttribute('aria-checked')!=='true'){cb.click();}rm=rm.filter(x=>x!==c);}}}if(rm.length===0)break;window.scrollBy(0,400);await w(300);}const b=Array.from(document.querySelectorAll('button')).find(b=>b.textContent.trim()==='Set price');if(b)b.click();})();"

print('Pressing F6...')
send_key('f6')
time.sleep(1)
print('Typing JS...')
type_text(js_code)
time.sleep(1)
print('Pressing Enter...')
send_key('enter')
time.sleep(15)
