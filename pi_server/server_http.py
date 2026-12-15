from flask import Flask, jsonify
import random

app = Flask(__name__)

# Replace `read_sensor()` with your actual thermometer-reading code
def read_sensor():
    # For testing, return a random temperature
    return round(36.0 + random.random() * 1.5, 1)

@app.route('/get_temp')
def get_temp():
    temp = read_sensor()
    return jsonify({'temperature': str(temp)})

if __name__ == '__main__':
    # Bind to 0.0.0.0 so the server is reachable from other devices on the LAN
    app.run(host='0.0.0.0', port=5000, debug=False)
