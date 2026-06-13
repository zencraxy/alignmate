import cv2
import mediapipe as mp
import numpy as np
import math
import threading
import time
import urllib.request
import os
from flask import Flask, Response, jsonify, request
from flask_cors import CORS
from mediapipe.tasks import python
from mediapipe.tasks.python import vision

app = Flask(__name__)
CORS(app)

# Lock for frame and status sharing
data_lock = threading.Lock()

# Global state variables
camera_active = False
cap = None
latest_frame = None
latest_status = {
    "is_model_loaded": True,
    "is_tracking_active": False,
    "keypoints": [],
    "is_posture_good": True,
    "posture_status_message": "Not started",
    "current_neck_angle": 0.0,
    "current_shoulder_angle": 0.0,
    "current_slouch_ratio": 0.0,
}

# Settings and baseline configuration
settings = {
    "neck_threshold": 15.0,       # degrees
    "shoulder_threshold": 10.0,   # degrees
    "forward_head_sensitivity": 0.15,
    "baseline_slouch_ratio": None,
    "baseline_neck_angle": None,
}

# MoveNet connections for visualization
CONNECTIONS = [
    (0, 1), (0, 2), # nose to eyes
    (1, 3), (2, 4), # eyes to ears
    (5, 6),         # shoulder to shoulder
    (5, 7), (6, 8), # shoulder to elbow
    (7, 9), (8, 10),# elbow to wrist
    (11, 12),       # hip to hip
    (5, 11), (6, 12),# shoulder to hip
    (11, 13), (12, 14),# hip to knee
    (13, 15), (14, 16) # knee to ankle
]

def draw_pose(frame, movenet_kps, is_posture_good):
    h, w, _ = frame.shape
    color = (0, 255, 0) if is_posture_good else (0, 0, 255)
    
    # Draw connections
    for start_idx, end_idx in CONNECTIONS:
        start_kp = movenet_kps[start_idx]
        end_kp = movenet_kps[end_idx]
        if start_kp["confidence"] > 0.4 and end_kp["confidence"] > 0.4:
            x1 = int(start_kp["x"] * w)
            y1 = int(start_kp["y"] * h)
            x2 = int(end_kp["x"] * w)
            y2 = int(end_kp["y"] * h)
            cv2.line(frame, (x1, y1), (x2, y2), color, 2)
            
    # Draw keypoints
    for kp in movenet_kps:
        if kp["confidence"] > 0.4:
            cx = int(kp["x"] * w)
            cy = int(kp["y"] * h)
            cv2.circle(frame, (cx, cy), 5, (255, 255, 255), -1)
            cv2.circle(frame, (cx, cy), 3, color, -1)

# MoveNet compatible keypoint names mapping
MOVENET_NAMES = [
    'nose', 'leftEye', 'rightEye', 'leftEar', 'rightEar',
    'leftShoulder', 'rightShoulder', 'leftElbow', 'rightElbow',
    'leftWrist', 'rightWrist', 'leftHip', 'rightHip',
    'leftKnee', 'rightKnee', 'leftAnkle', 'rightAnkle'
]

# MediaPipe landmark to MoveNet index mapping
MP_TO_MOVENET_MAP = {
    0: (0, 'nose'),
    2: (1, 'leftEye'),
    5: (2, 'rightEye'),
    7: (3, 'leftEar'),
    8: (4, 'rightEar'),
    11: (5, 'leftShoulder'),
    12: (6, 'rightShoulder'),
    13: (7, 'leftElbow'),
    14: (8, 'rightElbow'),
    15: (9, 'leftWrist'),
    16: (10, 'rightWrist'),
    23: (11, 'leftHip'),
    24: (12, 'rightHip'),
    25: (13, 'leftKnee'),
    26: (14, 'rightKnee'),
    27: (15, 'leftAnkle'),
    28: (16, 'rightAnkle'),
}

def distance(x1, y1, x2, y2):
    return math.sqrt((x2 - x1)**2 + (y2 - y1)**2)

def calculate_neck_tilt(nose_x, nose_y, mid_shoulder_x, mid_shoulder_y):
    dx = nose_x - mid_shoulder_x
    dy = mid_shoulder_y - nose_y  # Y coordinate decreases upwards in image space
    if dy == 0:
        return 90.0
    radians = math.atan2(abs(dx), abs(dy))
    return math.degrees(radians)

def calculate_shoulder_asymmetry(left_x, left_y, right_x, right_y):
    dx = abs(right_x - left_x)
    dy = abs(right_y - left_y)
    if dx == 0:
        return 90.0
    radians = math.atan2(dy, dx)
    return math.degrees(radians)

def calculate_slouch_ratio(nose_y, mid_shoulder_y, shoulder_width):
    if shoulder_width == 0:
        return 0.0
    vertical_dist = abs(mid_shoulder_y - nose_y)
    return vertical_dist / shoulder_width

def capture_thread():
    global cap, camera_active, latest_frame, latest_status, settings
    
    # Ensure model is downloaded
    model_path = "pose_landmarker_full.task"
    if not os.path.exists(model_path):
        print("Downloading MediaPipe Pose Landmarker model...")
        url = "https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_full/float16/1/pose_landmarker_full.task"
        try:
            urllib.request.urlretrieve(url, model_path)
            print("Download completed successfully.")
        except Exception as e:
            print(f"Error downloading model: {e}")
            # Fall back to lite model
            model_path = "pose_landmarker_lite.task"
            if not os.path.exists(model_path):
                print("Downloading fallback Pose Landmarker lite model...")
                lite_url = "https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_lite/float16/1/pose_landmarker_lite.task"
                urllib.request.urlretrieve(lite_url, model_path)
                print("Fallback download complete.")
    
    # Initialize the detector using modern Tasks API
    base_options = python.BaseOptions(model_asset_path=model_path)
    options = vision.PoseLandmarkerOptions(
        base_options=base_options,
        running_mode=vision.RunningMode.IMAGE,
        num_poses=1,
        min_pose_detection_confidence=0.5,
        min_pose_presence_confidence=0.5,
        min_tracking_confidence=0.5
    )
    detector = vision.PoseLandmarker.create_from_options(options)
    print("MediaPipe Pose Landmarker model initialized in thread.")
    
    while True:
        with data_lock:
            active = camera_active
            
        if not active:
            time.sleep(0.1)
            continue
            
        if cap is None or not cap.isOpened():
            cap = cv2.VideoCapture(0)
            if not cap.isOpened():
                print("Error: Could not open webcam.")
                with data_lock:
                    camera_active = False
                time.sleep(1.0)
                continue
            # Set resolution for lower latency
            cap.set(cv2.CAP_PROP_FRAME_WIDTH, 640)
            cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 480)
            print("Webcam successfully opened.")
            
        ret, frame = cap.read()
        if not ret:
            print("Failed to read frame.")
            time.sleep(0.03)
            continue
            
        # Flip the frame horizontally for a mirror effect
        frame = cv2.flip(frame, 1)
        h, w, _ = frame.shape
        
        # Convert BGR to RGB for MediaPipe Tasks
        rgb_frame = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb_frame)
        results = detector.detect(mp_image)
        
        keypoints_list = []
        posture_good = True
        status_msg = "Good Posture"
        neck_tilt = 0.0
        shoulder_asymmetry = 0.0
        slouch_ratio = 0.0
        
        if results.pose_landmarks and len(results.pose_landmarks) > 0:
            landmarks = results.pose_landmarks[0]
            
            # Build the keypoints array in MoveNet shape
            # Initialize with default/empty values to guarantee a list of size 17
            movenet_kps = [{"index": i, "name": MOVENET_NAMES[i], "x": 0.0, "y": 0.0, "confidence": 0.0} for i in range(17)]
            
            for mp_idx, lm in enumerate(landmarks):
                if mp_idx in MP_TO_MOVENET_MAP:
                    mv_idx, name = MP_TO_MOVENET_MAP[mp_idx]
                    movenet_kps[mv_idx] = {
                        "index": mv_idx,
                        "name": name,
                        "x": lm.x,
                        "y": lm.y,
                        "confidence": lm.visibility
                    }
            
            keypoints_list = movenet_kps
            
            # Posture checks
            nose = movenet_kps[0]
            left_shoulder = movenet_kps[5]
            right_shoulder = movenet_kps[6]
            
            conf_threshold = 0.4
            if (nose["confidence"] >= conf_threshold and 
                left_shoulder["confidence"] >= conf_threshold and 
                right_shoulder["confidence"] >= conf_threshold):
                
                # Calculations
                mid_shoulder_x = (left_shoulder["x"] + right_shoulder["x"]) / 2
                mid_shoulder_y = (left_shoulder["y"] + right_shoulder["y"]) / 2
                
                neck_tilt = calculate_neck_tilt(nose["x"], nose["y"], mid_shoulder_x, mid_shoulder_y)
                shoulder_asymmetry = calculate_shoulder_asymmetry(left_shoulder["x"], left_shoulder["y"], right_shoulder["x"], right_shoulder["y"])
                
                shoulder_w = distance(left_shoulder["x"], left_shoulder["y"], right_shoulder["x"], right_shoulder["y"])
                slouch_ratio = calculate_slouch_ratio(nose["y"], mid_shoulder_y, shoulder_w)
                
                # Check thresholds
                is_neck_bad = neck_tilt > settings["neck_threshold"]
                is_shoulder_bad = shoulder_asymmetry > settings["shoulder_threshold"]
                
                is_forward_head_bad = False
                baseline_ratio = settings["baseline_slouch_ratio"]
                if baseline_ratio is not None:
                    limit = baseline_ratio * (1.0 - settings["forward_head_sensitivity"])
                    if slouch_ratio < limit:
                        is_forward_head_bad = True
                        
                posture_good = not is_neck_bad and not is_shoulder_bad and not is_forward_head_bad
                
                if is_neck_bad:
                    status_msg = "Neck Tilt Detected"
                elif is_shoulder_bad:
                    status_msg = "Shoulder Asymmetry"
                elif is_forward_head_bad:
                    status_msg = "Slouching / Leaning Forward"
            else:
                posture_good = False
                status_msg = "Slouched or face blocked"
                
            # Draw skeleton overlay
            draw_pose(frame, movenet_kps, posture_good)
        else:
            posture_good = False
            status_msg = "No keypoints detected"
            
        # Draw status text overlay in OpenCV frame
        color = (0, 255, 0) if posture_good else (0, 0, 255)
        cv2.putText(frame, f"Status: {status_msg}", (20, 40), cv2.FONT_HERSHEY_SIMPLEX, 0.8, color, 2)
        cv2.putText(frame, f"Neck Tilt: {int(neck_tilt)} deg", (20, 75), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 1)
        cv2.putText(frame, f"Shoulder Dev: {int(shoulder_asymmetry)} deg", (20, 105), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 1)
        if settings["baseline_slouch_ratio"] is not None:
            cv2.putText(frame, f"Slouch Ratio: {slouch_ratio:.2f} (Base: {settings['baseline_slouch_ratio']:.2f})", (20, 135), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 1)
            
        # Update latest frame and status
        _, buffer = cv2.imencode('.jpg', frame)
        frame_bytes = buffer.tobytes()
        
        with data_lock:
            latest_frame = frame_bytes
            latest_status = {
                "is_model_loaded": True,
                "is_tracking_active": camera_active,
                "keypoints": keypoints_list,
                "is_posture_good": posture_good,
                "posture_status_message": status_msg,
                "current_neck_angle": neck_tilt,
                "current_shoulder_angle": shoulder_asymmetry,
                "current_slouch_ratio": slouch_ratio,
            }
            
        time.sleep(0.01) # Small delay to save CPU cycles

# Start the camera capture thread as daemon
t = threading.Thread(target=capture_thread)
t.daemon = True
t.start()

@app.route('/start', methods=['GET', 'POST'])
def start_camera():
    global camera_active
    with data_lock:
        camera_active = True
    print("Camera active requested.")
    return jsonify({"status": "success", "message": "Camera activation triggered"})

@app.route('/stop', methods=['GET', 'POST'])
def stop_camera():
    global camera_active, cap
    with data_lock:
        camera_active = False
    time.sleep(0.2)
    with data_lock:
        if cap is not None:
            cap.release()
            cap = None
    print("Camera deactivation requested.")
    return jsonify({"status": "success", "message": "Camera deactivated"})

@app.route('/status', methods=['GET'])
def get_status():
    with data_lock:
        return jsonify(latest_status)

@app.route('/calibrate', methods=['GET', 'POST'])
def calibrate_posture():
    global latest_status, settings
    with data_lock:
        current_ratio = latest_status["current_slouch_ratio"]
        current_neck = latest_status["current_neck_angle"]
        
    if current_ratio == 0.0 or current_neck == 0.0:
        return jsonify({"status": "error", "message": "No valid keypoints to calibrate. Sit straight in camera frame."}), 400
        
    settings["baseline_slouch_ratio"] = current_ratio
    settings["baseline_neck_angle"] = current_neck
    print(f"Calibration successful: slouch_ratio={current_ratio:.3f}, neck_angle={current_neck:.1f}")
    return jsonify({
        "status": "success", 
        "message": "Baseline posture calibrated successfully",
        "baseline_slouch_ratio": current_ratio,
        "baseline_neck_angle": current_neck
    })

@app.route('/settings', methods=['POST'])
def update_settings():
    global settings
    req_data = request.json
    if not req_data:
        return jsonify({"status": "error", "message": "Invalid settings payload"}), 400
        
    if "neck_threshold" in req_data:
        settings["neck_threshold"] = float(req_data["neck_threshold"])
    if "shoulder_threshold" in req_data:
        settings["shoulder_threshold"] = float(req_data["shoulder_threshold"])
    if "forward_head_sensitivity" in req_data:
        settings["forward_head_sensitivity"] = float(req_data["forward_head_sensitivity"])
    if "baseline_slouch_ratio" in req_data:
        val = req_data["baseline_slouch_ratio"]
        settings["baseline_slouch_ratio"] = float(val) if val is not None else None
        
    return jsonify({"status": "success", "settings": settings})

def gen_frames():
    global latest_frame
    while True:
        with data_lock:
            frame = latest_frame
            
        if frame is None:
            # Send placeholder or black screen frame
            img = np.zeros((480, 640, 3), np.uint8)
            cv2.putText(img, "Initializing Camera Feed...", (80, 240), cv2.FONT_HERSHEY_SIMPLEX, 1.0, (255, 255, 255), 2)
            _, buffer = cv2.imencode('.jpg', img)
            frame = buffer.tobytes()
            
        yield (b'--frame\r\n'
               b'Content-Type: image/jpeg\r\n\r\n' + frame + b'\r\n')
        time.sleep(0.04) # Stream around 25 FPS

@app.route('/video_feed')
def video_feed():
    return Response(gen_frames(), mimetype='multipart/x-mixed-replace; boundary=frame')

@app.route('/frame')
def latest_frame_endpoint():
    global latest_frame
    with data_lock:
        frame = latest_frame
        
    if frame is None:
        # Generate a black placeholder frame
        img = np.zeros((480, 640, 3), np.uint8)
        cv2.putText(img, "Camera Initializing...", (80, 240), cv2.FONT_HERSHEY_SIMPLEX, 1.0, (255, 255, 255), 2)
        _, buffer = cv2.imencode('.jpg', img)
        frame = buffer.tobytes()
        
    return Response(frame, mimetype='image/jpeg')

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=False, threaded=True)
