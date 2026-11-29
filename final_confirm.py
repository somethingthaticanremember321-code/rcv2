import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Running JS to click all Save changes buttons to confirm...')
js_code = "javascript:(function(){const btns=Array.from(document.querySelectorAll('button')).filter(b=>b.textContent.trim()==='Save changes');for(let b of btns){b.click();}})();"
send_key('f6')
time.sleep(1)
type_text(js_code)
time.sleep(1)
send_key('enter')
time.sleep(4)
