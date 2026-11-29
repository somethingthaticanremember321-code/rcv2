import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Pressing Shift+Tab to go back to the row...')
req = urllib.request.Request('http://127.0.0.1:8080/hotkey', data=json.dumps({'keys': ['shift', 'tab']}).encode(), headers={'Content-Type': 'application/json'})
urllib.request.urlopen(req)
time.sleep(1)

print('Pressing Enter to edit...')
send_key('enter')
time.sleep(2)
