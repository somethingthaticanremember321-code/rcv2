import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Using F3 to find Set price button...')
send_key('f3')
time.sleep(0.5)
for _ in range(20):
    send_key('backspace')
time.sleep(0.1)

type_text('Set price')
time.sleep(1)

print('Pressing enter to go to second match (the button)...')
send_key('enter')
time.sleep(0.5)

print('Closing Find bar...')
send_key('esc')
time.sleep(0.5)

print('Pressing enter to click the button...')
send_key('enter')
time.sleep(3)
