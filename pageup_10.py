import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Pressing Page Up 10 times...')
for i in range(10):
    send_key('pageup')
    time.sleep(0.1)
time.sleep(2)
