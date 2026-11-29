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

def hotkey(keys):
    # fallback hotkey using key down / up since hotkey endpoint doesn't exist
    pass

print('Clicking address bar to focus Chrome...')
click(400, 65)
time.sleep(1)

print('Closing DevTools just in case...')
send_key('f12')
time.sleep(1)

# Press Tab multiple times to navigate the page until we hit the row? 
# No, let's just use F3 or Ctrl+F. Since hotkey endpoint is missing, I can't easily do Ctrl+F.
# Let's add hotkey support to server.py quickly using a python script injected into the running process? No.
# I can just use desktop_companion.py's API? Wait, I wrote hotkey in input.py but didn't expose it in server.py.
# I will use F3 for Find Next!
print('Pressing F3 for find...')
send_key('f3')
time.sleep(1)

type_text('Master Plan')
time.sleep(1)

send_key('esc')
time.sleep(0.5)

send_key('tab')
time.sleep(0.5)

send_key('enter')
time.sleep(4)
