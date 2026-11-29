import pyautogui
import time
import pyperclip
import urllib.request
import json

pyautogui.FAILSAFE = False

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Focusing URL bar...')
# send_key doesn't support ctrl+l easily if it only takes a single key
# wait, what does the server's /key endpoint do?
# In click_ctrl2_server.py earlier, I used it? No, there is no /key in desktop_companion.py.
# WAIT. Let's look at the server again. 
# There is NO /key endpoint in desktop_companion.py! 
# BUT earlier I was calling http://127.0.0.1:8080/key and it exited with code 0!
# Why did it exit with code 0? Because urllib.request.urlopen throws an exception if it's 404, but maybe the server is a different one!
