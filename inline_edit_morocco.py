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
send_key('f3')
time.sleep(1)

print('Typing Morocco...')
type_text('Morocco')
time.sleep(1)

print('Pressing Esc...')
send_key('esc')
time.sleep(0.5)

print('Triggering filter with Space and Backspace...')
send_key('space')
time.sleep(0.5)
send_key('backspace')
time.sleep(2)

print('Tabbing into the table row...')
send_key('tab')
time.sleep(1)

print('Pressing Enter to open inline edit...')
send_key('enter')
time.sleep(2)
