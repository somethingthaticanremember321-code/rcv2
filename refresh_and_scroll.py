import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Refreshing...')
send_key('f5')
time.sleep(5)

print('Pressing Page Down...')
send_key('pagedown')
time.sleep(2)
