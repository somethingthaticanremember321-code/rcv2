import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Opening Find...')
send_key('f3') # F3 opens search, or I can use Ctrl+F. Let's use F3!
time.sleep(1)

print('Typing "Set prices"...')
type_text('Set prices')
time.sleep(1)

print('Pressing Esc to focus the link, then Enter...')
send_key('esc')
time.sleep(0.5)
send_key('enter')
time.sleep(3)
