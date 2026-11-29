import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Pressing Esc to close dropdown...')
send_key('esc')
time.sleep(1)

print('Pressing Tab...')
send_key('tab')
time.sleep(1)
