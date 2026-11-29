import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Refreshing page...')
send_key('f5')
time.sleep(6)

print('Opening bulk edit modal via JS...')
js_open = "javascript:(function(){const els=Array.from(document.querySelectorAll('*'));const sp=els.find(e=>e.textContent==='Set prices' || e.textContent==='Update exchange rates');if(sp)sp.click();})();"
send_key('f6')
time.sleep(1)
type_text(js_open)
time.sleep(1)
send_key('enter')
time.sleep(4)

print('Looping Page Down and checking checkboxes...')
js_check = "javascript:(function(){const t=['Morocco','Egypt','Saudi Arabia','Turkey'];const rs=document.querySelectorAll('tr, [role=\"row\"]');for(let r of rs){const txt=r.textContent;for(let c of t){if(txt.includes(c)){const cb=r.querySelector('input[type=\"checkbox\"], [role=\"checkbox\"], div[role=\"checkbox\"]');if(cb){if(cb.tagName==='INPUT'){if(!cb.checked)cb.click();}else{if(cb.getAttribute('aria-checked')!=='true')cb.click();}}}}}})();"

for i in range(15):
    print(f'Page Down {i+1}/15...')
    send_key('pagedown')
    time.sleep(1)
    send_key('f6')
    time.sleep(1)
    type_text(js_check)
    time.sleep(1)
    send_key('enter')
    time.sleep(1)

print('Done looping! Fetching screenshot.')
