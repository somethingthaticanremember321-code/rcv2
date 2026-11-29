import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Focusing search box...')
send_key('f3')
time.sleep(1)
type_text('Search country')
time.sleep(1)
send_key('esc')
time.sleep(0.5)
send_key('tab')
time.sleep(0.5)

print('Filtering for Morocco...')
type_text('Morocco')
time.sleep(2)

print('Tabbing to Morocco checkbox and checking it...')
send_key('tab')
time.sleep(0.5)
send_key('space')
time.sleep(2)

print('Focusing search box again...')
# Since search box now has 'Morocco' in it, F3 for 'Morocco' will find it
send_key('f3')
time.sleep(1)
type_text('Morocco')
time.sleep(1)
send_key('esc')
time.sleep(0.5)

print('Clearing search box...')
for i in range(15):
    send_key('backspace')
    time.sleep(0.1)
time.sleep(2)

print('Filtering for Egypt...')
type_text('Egypt')
time.sleep(2)

print('Tabbing to Egypt checkbox and checking it...')
send_key('tab')
time.sleep(0.5)
send_key('space')
time.sleep(2)
