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

print('Typing "Search country"...')
type_text('Search country')
time.sleep(1)

print('Pressing Esc to close Find...')
send_key('esc')
time.sleep(0.5)

print('Tabbing into the input field...')
# When we escape from finding "Search country", focus is on the placeholder text or wrapper.
# One tab should enter the actual input field!
send_key('tab')
time.sleep(0.5)

print('Typing Morocco...')
type_text('Morocco')
time.sleep(1)

