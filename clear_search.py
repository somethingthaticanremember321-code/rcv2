import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': int(x), 'y': int(y)}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def hotkey(keys):
    req = urllib.request.Request('http://127.0.0.1:8080/hotkey', data=json.dumps({'keys': keys}).encode(), headers={'Content-Type': 'application/json'})
    try:
        urllib.request.urlopen(req)
    except:
        pass # hotkey is not on server!

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking search box...')
click(1200, 664)
time.sleep(1)
print('Pressing backspace 20 times...')
for i in range(20):
    send_key('backspace')
    time.sleep(0.05)
time.sleep(2)
