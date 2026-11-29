import io
import time
import cv2
import numpy as np

class CaptureService:
    def __init__(self):
        self.dxcam = None
        try:
            import dxcam
            self.dxcam = dxcam.create(output_color='BGR')
        except Exception as e:
            print(f'DXGI Init Failed: {e}')

    def grab(self):
        # 1. DXGI Priority (Bypasses Session/Hybrid GPU restrictions)
        if self.dxcam:
            try:
                frame = self.dxcam.grab()
                if frame is None:
                    time.sleep(0.1)
                    frame = self.dxcam.grab()
                if frame is not None:
                    _, buffer = cv2.imencode('.jpg', frame, [int(cv2.IMWRITE_JPEG_QUALITY), 85])
                    return buffer.tobytes(), True
            except Exception as e:
                print(f'DXGI Grab Failed: {e}')
        
        # 2. PIL Fallback
        try:
            from PIL import ImageGrab
            img = ImageGrab.grab()
            img_byte_arr = io.BytesIO()
            img.save(img_byte_arr, format='JPEG', quality=85)
            return img_byte_arr.getvalue(), False
        except Exception as e:
            print(f'Fallback Grab Failed: {e}')
            return None, False
