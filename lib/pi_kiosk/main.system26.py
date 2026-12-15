"""
Combined Pi kiosk server for QR → K3 Pro (USB-serial) → /get_system_data
Place on Raspberry Pi and run with Python 3.
Dependencies: flask, opencv-python, pyzbar, pyserial
Example run:
  python3 main.system26.py --serial /dev/ttyUSB0 --baud 9600 --camera 0
"""

from flask import Flask, jsonify
import threading
import time
import re
import argparse
import os
import sys
import logging

# Optional hardware libs
try:
    import cv2
    from pyzbar import pyzbar
except Exception:
    cv2 = None
    pyzbar = None

try:
    import serial
except Exception:
    serial = None

# Basic logger
logging.basicConfig(level=logging.INFO, format='[%(asctime)s] %(message)s')

# Shared state
state = {
    "student_id": "Waiting for Scan...",
    "temperature": "0.0",
    "awaiting_temp": False,
    "last_qr_time": 0.0
}

# Configurable constants
QR_DEBOUNCE_SECONDS = 3.0   # ignore QR repeats within this window
TEMP_OUTPUT_FILE = "/home/pi/temp/temp.txt"   # change if you use a different path
QR_OUTPUT_FILE = "/home/pi/temp/qr.txt"

app = Flask(__name__)

@app.route('/get_system_data')
def get_system_data():
    return jsonify(student_id=state["student_id"], temperature=state["temperature"]) 

# Helper to safely write small files for compatibility with existing flow
def safe_write(path, text):
    try:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w') as f:
            f.write(str(text))
    except Exception as e:
        logging.debug("safe_write error: %s", e)

# Camera / QR scanning loop
def camera_loop(device_index=0):
    if cv2 is None or pyzbar is None:
        logging.error("OpenCV/pyzbar not available. Install opencv-python and pyzbar.")
        return
    cap = cv2.VideoCapture(device_index)
    if not cap.isOpened():
        logging.error("Camera device %s could not be opened", device_index)
        return

    logging.info("Camera loop started on device %s", device_index)
    while True:
        ret, frame = cap.read()
        if not ret:
            time.sleep(0.1)
            continue
        barcodes = pyzbar.decode(frame)
        for b in barcodes:
            try:
                text = b.data.decode('utf-8').strip()
            except Exception:
                text = None
            if not text:
                continue
            now = time.time()
            # Debounce: only accept new scan if enough time passed
            if now - state['last_qr_time'] < QR_DEBOUNCE_SECONDS:
                continue
            # Only accept new QR when kiosk idle or explicit reset
            if state['student_id'] == 'Waiting for Scan...' or state.get('force_accept', False):
                state['student_id'] = text
                state['temperature'] = '0.0'
                state['awaiting_temp'] = True
                state['last_qr_time'] = now
                state['force_accept'] = False
                logging.info('QR detected: %s', text)
                # keep backwards compatibility with file-based flow
                safe_write(QR_OUTPUT_FILE, text)
        time.sleep(0.05)

# Serial reader for K3 Pro (USB-serial)
def k3_serial_loop(port='/dev/ttyUSB0', baud=9600):
    if serial is None:
        logging.error('pyserial not installed; install pyserial to read K3 Pro via USB-serial')
        return
    try:
        ser = serial.Serial(port, baud, timeout=1)
    except Exception as e:
        logging.error('Could not open serial port %s: %s', port, e)
        return
    logging.info('K3 serial reader started on %s @ %s', port, baud)

    number_re = re.compile(r"(\d+\.\d+)")

    while True:
        try:
            raw = ser.readline().decode(errors='ignore').strip()
        except Exception as e:
            logging.debug('Serial read error: %s', e)
            time.sleep(0.2)
            continue
        if not raw:
            time.sleep(0.05)
            continue
        # Try parse float from the line
        m = number_re.search(raw)
        temp = None
        try:
            if m:
                temp = float(m.group(1))
            else:
                # sometimes device sends plain float
                temp = float(raw)
        except Exception:
            temp = None
        if temp is not None:
            # Only accept temperature when we are awaiting it
            if state['awaiting_temp']:
                state['temperature'] = f"{temp:.1f}"
                state['awaiting_temp'] = False
                logging.info('Temperature recorded: %s', state['temperature'])
                # write to file for legacy consumers
                safe_write(TEMP_OUTPUT_FILE, state['temperature'])
            else:
                logging.debug('Temperature received but kiosk not awaiting: %s', temp)
        else:
            logging.debug('Unparsed serial line: %s', raw)
        time.sleep(0.05)

# Small function to reset state after a timeout (optional)
def auto_reset_loop(timeout_seconds=12):
    while True:
        if state['student_id'] != 'Waiting for Scan...' and not state['awaiting_temp']:
            # if temperature recorded, clear after timeout
            last = state.get('last_qr_time', 0)
            if time.time() - last > timeout_seconds:
                logging.info('Resetting kiosk to idle')
                state['student_id'] = 'Waiting for Scan...'
                state['temperature'] = '0.0'
                state['awaiting_temp'] = False
        time.sleep(1.0)

# Entrypoint
def main():
    parser = argparse.ArgumentParser(description='Pi kiosk combined server')
    parser.add_argument('--camera', type=int, default=0, help='Camera device index')
    parser.add_argument('--serial', type=str, default='/dev/ttyUSB0', help='K3 Pro serial port')
    parser.add_argument('--baud', type=int, default=9600, help='Serial baud rate')
    parser.add_argument('--port', type=int, default=5000, help='HTTP server port')
    args = parser.parse_args()

    # Ensure output dir exists
    try:
        os.makedirs(os.path.dirname(TEMP_OUTPUT_FILE), exist_ok=True)
    except Exception:
        pass

    # Start threads
    t_cam = threading.Thread(target=camera_loop, args=(args.camera,), daemon=True)
    t_cam.start()

    t_ser = threading.Thread(target=k3_serial_loop, args=(args.serial, args.baud), daemon=True)
    t_ser.start()

    t_reset = threading.Thread(target=auto_reset_loop, daemon=True)
    t_reset.start()

    logging.info('Starting Flask server on 0.0.0.0:%s', args.port)
    # Run Flask; keep simple for development
    app.run(host='0.0.0.0', port=args.port)

if __name__ == '__main__':
    try:
        main()
    except KeyboardInterrupt:
        logging.info('Shutting down')
        sys.exit(0)
