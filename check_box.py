import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Shift+Tab to checkbox...')
req = urllib.request.Request('http://127.0.0.1:8080/hotkey', data=json.dumps({'keys': ['shift', 'tab']}).encode(), headers={'Content-Type': 'application/json'})
try:
    urllib.request.urlopen(req)
except Exception:
    # Fallback to Tab if hotkey fails (we know hotkey endpoint is missing!)
    send_key('tab') # this will go FORWARD. Let's just try space directly if focus is on the row?
    time.sleep(0.5)
    send_key('space')
