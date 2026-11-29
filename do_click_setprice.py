import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Executing JS to click Set price button on blue bar...')
js_code3 = "javascript:(function(){const b=Array.from(document.querySelectorAll('button')).find(b=>b.textContent.trim()==='Set price');if(b)b.click();})();"
send_key('f6')
time.sleep(1)
type_text(js_code3)
time.sleep(1)
send_key('enter')
time.sleep(3)

print('Typing 2.99 into the modal...')
type_text('2.99')
time.sleep(1)
send_key('tab')
time.sleep(1)
send_key('enter')
time.sleep(3)
