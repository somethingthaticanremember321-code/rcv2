import urllib.request
import json
import time

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

js_code = "javascript:(async function(){const ns=Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype,'value').set;const si=document.querySelector('input[placeholder*=\"Search\"]');const w=ms=>new Promise(r=>setTimeout(r,ms));for(const c of ['Morocco','Egypt','Saudi Arabia','Turkey']){ns.call(si,c);si.dispatchEvent(new Event('input',{bubbles:true}));await w(1500);for(let cb of document.querySelectorAll('input[type=\"checkbox\"]')){if(!cb.checked&&cb.closest('tr, [role=\"row\"]'))cb.click();}await w(500);}const b=Array.from(document.querySelectorAll('button')).find(b=>b.textContent.trim()==='Set price');if(b)b.click();})();"

print('Pressing F6...')
send_key('f6')
time.sleep(1)
print('Typing JS...')
type_text(js_code)
time.sleep(1)
print('Pressing Enter...')
send_key('enter')
time.sleep(12)
