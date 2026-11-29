import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Tabbing 3 more times to Master Plan View Subscription...')
for _ in range(3):
    send_key('tab')
    time.sleep(0.5)

print('Pressing enter...')
send_key('enter')
time.sleep(4)
