import urllib.request
import json
import time

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

js_code = "javascript:(function(){const inputs=document.querySelectorAll('input[type=\"text\"]');const si=inputs[inputs.length-1];const ns=Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype,'value').set;ns.call(si,'Morocco');si.dispatchEvent(new Event('input',{bubbles:true}));})();"

print('Pressing F6...')
send_key('f6')
time.sleep(1)
print('Typing JS...')
type_text(js_code)
time.sleep(1)
print('Pressing Enter...')
send_key('enter')
time.sleep(3)
