import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Focusing Chrome...')
click(500, 500)
time.sleep(1)

print('Clicking input box...')
click(950, 560)
time.sleep(1)

print('Selecting all and deleting...')
send_key('ctrl+a')
time.sleep(0.5)
send_key('backspace')
time.sleep(0.5)

print('Typing 2.99...')
type_text('2.99')
time.sleep(1)

print('Pressing Enter to Update...')
send_key('enter')
time.sleep(4)

print('Clicking Save changes button (1850, 930)...')
# Let's use JS to click Save changes so we don't guess coordinates
js_save = "javascript:(function(){const b=Array.from(document.querySelectorAll('button')).find(b=>b.textContent.trim()==='Save changes');if(b)b.click();})();"
send_key('f6')
time.sleep(1)
type_text(js_save)
time.sleep(1)
send_key('enter')
time.sleep(4)
