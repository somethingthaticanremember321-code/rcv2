import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Running JS to set 2.99 and click Update...')
js_code = "javascript:(function(){const inputs=document.querySelectorAll('input');let inp;for(let i of inputs){if(i.value==='14.99'){inp=i;break;}}if(inp){let setter=Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value').set;setter.call(inp, '2.99');inp.dispatchEvent(new Event('input', {bubbles: true}));const updateBtn=Array.from(document.querySelectorAll('button')).find(b=>b.textContent.trim()==='Update');if(updateBtn){updateBtn.click();}}})();"
send_key('f6')
time.sleep(1)
type_text(js_code)
time.sleep(1)
send_key('enter')
time.sleep(3)

print('Running JS to click Save changes...')
js_save = "javascript:(function(){const b=Array.from(document.querySelectorAll('button')).find(b=>b.textContent.trim()==='Save changes');if(b)b.click();})();"
send_key('f6')
time.sleep(1)
type_text(js_save)
time.sleep(1)
send_key('enter')
time.sleep(3)
