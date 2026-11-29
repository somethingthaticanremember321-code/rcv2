import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Refreshing page...')
send_key('f5')
time.sleep(5)

print('Opening modal via JS...')
js_code1 = "javascript:(function(){const els=Array.from(document.querySelectorAll('*'));const sp=els.find(e=>e.textContent==='Set prices' || e.textContent==='Update exchange rates');if(sp)sp.click();})();"
send_key('f6')
time.sleep(1)
type_text(js_code1)
time.sleep(1)
send_key('enter')
time.sleep(4)

print('Clicking search box...')
click(1500, 1050)
time.sleep(1)

print('Typing Morocco...')
type_text('Morocco')
time.sleep(2)

print('Pressing Page Down...')
send_key('pagedown')
time.sleep(2)
