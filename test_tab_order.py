import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Pressing F5 to refresh and reset...')
send_key('f5')
time.sleep(5)

print('Focusing Manage country...')
send_key('f3')
time.sleep(1)
type_text('Manage country')
time.sleep(1)
send_key('esc')
time.sleep(0.5)

print('Pressing Tab 3 times...')
send_key('tab')
time.sleep(0.2)
send_key('tab')
time.sleep(0.2)
send_key('tab')
time.sleep(0.5)

print('Typing TEST...')
type_text('TEST')
time.sleep(2)
