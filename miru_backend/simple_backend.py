"""
Simple SQLite-only backend for Smart Tourist Safety System
No external dependencies required except Flask
"""

import datetime
import qrcode
import uuid
import json
import os
import sqlite3
from flask import Flask, request, jsonify
import random
import string
import io
from base64 import b64encode

app = Flask(__name__)

# Configuration
YOUR_LOCAL_IP_ADDRESS = '10.94.109.213'  # Update with your IP
DB_PATH = 'tourist_database.db'

def init_database():
    """Initialize SQLite database with required tables"""
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    
    # Create tourists table
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS tourists (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            age INTEGER NOT NULL,
            dob DATE NOT NULL,
            kyc_type TEXT NOT NULL,
            kyc_number TEXT NOT NULL,
            start_date DATE NOT NULL,
            end_date DATE NOT NULL,
            valid_until DATE NOT NULL,
            trip_itinerary TEXT,
            emergency_contact TEXT NOT NULL,
            status TEXT DEFAULT 'active' CHECK(status IN ('active', 'expired', 'ended')),
            qr_code_data TEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    """)

    # Create tourist_locations table for real-time location tracking
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS tourist_locations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            tourist_id TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            accuracy REAL,
            altitude REAL,
            speed REAL,
            heading REAL,
            timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (tourist_id) REFERENCES tourists(id) ON DELETE CASCADE
        )
    """)

    # Create emergency_locations table for emergency situations
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS emergency_locations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            tourist_id TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            emergency_type TEXT NOT NULL,
            timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            status TEXT DEFAULT 'active' CHECK(status IN ('active', 'resolved', 'false_alarm')),
            FOREIGN KEY (tourist_id) REFERENCES tourists(id) ON DELETE CASCADE
        )
    """)
    
    conn.commit()
    conn.close()
    print("✅ Database initialized successfully!")

def generate_tourist_id():
    """Generates a unique tourist ID using a UUID."""
    return str(uuid.uuid4())

def generate_qr_code(tourist_id):
    """Generates a QR code image as a base64 string with verify URL."""
    qr = qrcode.QRCode(
        version=1,
        error_correction=qrcode.constants.ERROR_CORRECT_L,
        box_size=10,
        border=4,
    )
    # Store verify URL inside QR
    verify_url = f"http://{YOUR_LOCAL_IP_ADDRESS}:5000/verify/{tourist_id}"
    qr.add_data(verify_url)
    qr.make(fit=True)
    img = qr.make_image(fill_color="black", back_color="white")

    buf = io.BytesIO()
    img.save(buf, format="PNG")
    img_b64 = b64encode(buf.getvalue()).decode("ascii")
    return f"data:image/png;base64,{img_b64}"

def get_db_connection():
    """Get database connection"""
    try:
        conn = sqlite3.connect(DB_PATH)
        conn.row_factory = sqlite3.Row
        return conn
    except Exception as e:
        print(f"Database error: {e}")
        return None

def update_blockchain_ledger(tourist_id, status):
    """Updates the blockchain ledger file with a new transaction."""
    folder = 'blockchain_data'
    os.makedirs(folder, exist_ok=True)
    ledger_file = os.path.join(folder, 'blockchain_ledger.json')

    transactions = []
    if os.path.exists(ledger_file):
        try:
            with open(ledger_file, 'r') as f:
                transactions = json.load(f)
        except:
            transactions = []

    # Generate a dummy blockchain transaction ID
    blockchain_id = ''.join(random.choices(string.hexdigits, k=64))

    new_transaction = {
        "tourist_id": tourist_id,
        "blockchainTransactionId": f"0x{blockchain_id}",
        "status": status,
        "created_at": datetime.datetime.now().isoformat()
    }

    transactions.append(new_transaction)

    with open(ledger_file, 'w') as f:
        json.dump(transactions, f, indent=2)

# API Endpoints

@app.route('/register', methods=['POST'])
def register_tourist():
    """Register a new tourist"""
    try:
        data = request.json
        tourist_id = generate_tourist_id()
        qr_code_data = generate_qr_code(tourist_id)

        conn = get_db_connection()
        if conn is None:
            return jsonify({"error": "Database connection failed."}), 500

        cursor = conn.cursor()
        
        # Calculate valid_until date (end_date + 1 day for grace period)
        end_date = datetime.datetime.strptime(data['end_date'], '%Y-%m-%d').date()
        valid_until = end_date + datetime.timedelta(days=1)
        
        cursor.execute("""
            INSERT INTO tourists 
            (id, name, age, dob, kyc_type, kyc_number, start_date, end_date, valid_until, 
             trip_itinerary, emergency_contact, status, qr_code_data) 
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """, (
            tourist_id,
            data['name'],
            data['age'],
            data['dob'],
            data['kyc_type'],
            data['kyc_number'],
            data['start_date'],
            data['end_date'],
            valid_until.isoformat(),
            data['trip_itinerary'],
            data['emergency_contact'],
            'active',
            qr_code_data
        ))

        conn.commit()
        conn.close()

        # Update blockchain ledger
        update_blockchain_ledger(tourist_id, "registered")

        response = {
            "message": "Tourist registered successfully!",
            "tourist_id": tourist_id,
            "name": data['name'],
            "age": data['age'],
            "start_date": data['start_date'],
            "end_date": data['end_date'],
            "emergency_contact": data['emergency_contact'],
            "trip_itinerary": data['trip_itinerary'],
            "status": "active",
            "qr_code": qr_code_data,
            "valid_until": valid_until.isoformat()
        }

        return jsonify(response), 200

    except Exception as err:
        print(f"Registration error: {err}")
        return jsonify({"error": f"Registration failed: {err}"}), 500

@app.route('/end_trip', methods=['POST'])
def end_trip():
    """End a tourist's trip"""
    try:
        data = request.json
        tourist_id = data.get('tourist_id')

        if not tourist_id:
            return jsonify({"error": "Tourist ID is required."}), 400

        conn = get_db_connection()
        if conn is None:
            return jsonify({"error": "Database connection failed."}), 500

        cursor = conn.cursor()
        cursor.execute("UPDATE tourists SET status = ? WHERE id = ?", ('ended', tourist_id))

        if cursor.rowcount == 0:
            conn.close()
            return jsonify({"error": "Tourist ID not found."}), 404

        conn.commit()
        conn.close()

        # Update blockchain ledger
        update_blockchain_ledger(tourist_id, "trip_ended")

        return jsonify({"message": "Trip ended successfully!", "tourist_id": tourist_id}), 200

    except Exception as err:
        print(f"End trip error: {err}")
        return jsonify({"error": f"Failed to end trip: {err}"}), 500

@app.route('/verify/<tourist_id>', methods=['GET'])
def verify_tourist(tourist_id):
    """Verify a tourist ID and return their information"""
    try:
        conn = get_db_connection()
        if conn is None:
            return "<h1>Database connection failed.</h1>", 500

        cursor = conn.cursor()
        cursor.execute("SELECT * FROM tourists WHERE id = ?", (tourist_id,))
        
        tourist = cursor.fetchone()
        conn.close()

        if tourist is None:
            return "<h1>Invalid Tourist ID</h1><p>The provided tourist ID does not exist in our system.</p>", 404

        tourist_dict = dict(tourist)

        # Check if tourist ID is still valid
        valid_until = datetime.datetime.strptime(str(tourist_dict['valid_until']).split()[0], '%Y-%m-%d').date()
        current_date = datetime.date.today()
        
        is_valid = (tourist_dict['status'] == 'active' and current_date <= valid_until)
        status_color = "green" if is_valid else "red"
        status_text = "VALID" if is_valid else "EXPIRED/ENDED"

        html_template = f"""
        <!DOCTYPE html>
        <html>
        <head>
            <title>Tourist ID Verification</title>
            <style>
                body {{ font-family: Arial, sans-serif; margin: 40px; background-color: #f5f5f5; }}
                .container {{ background-color: white; padding: 30px; border-radius: 10px; box-shadow: 0 4px 6px rgba(0,0,0,0.1); max-width: 600px; margin: 0 auto; }}
                .header {{ text-align: center; margin-bottom: 30px; }}
                .status {{ font-size: 24px; font-weight: bold; color: {status_color}; text-align: center; margin: 20px 0; }}
                .details {{ background-color: #f8f9fa; padding: 20px; border-radius: 8px; margin: 20px 0; }}
                .detail-row {{ margin: 10px 0; display: flex; }}
                .label {{ font-weight: bold; width: 150px; }}
                .value {{ flex: 1; }}
                .emergency {{ background-color: #fff3cd; border: 1px solid #ffeaa7; padding: 15px; border-radius: 5px; margin: 20px 0; }}
            </style>
        </head>
        <body>
            <div class="container">
                <div class="header">
                    <h1>🛡️ Tourist ID Verification</h1>
                    <div class="status">{status_text}</div>
                </div>
                
                <div class="details">
                    <h3>Tourist Information</h3>
                    <div class="detail-row">
                        <span class="label">Tourist ID:</span>
                        <span class="value">{tourist_dict['id']}</span>
                    </div>
                    <div class="detail-row">
                        <span class="label">Name:</span>
                        <span class="value">{tourist_dict['name']}</span>
                    </div>
                    <div class="detail-row">
                        <span class="label">Age:</span>
                        <span class="value">{tourist_dict['age']}</span>
                    </div>
                    <div class="detail-row">
                        <span class="label">Date of Birth:</span>
                        <span class="value">{tourist_dict['dob']}</span>
                    </div>
                    <div class="detail-row">
                        <span class="label">KYC Type:</span>
                        <span class="value">{tourist_dict['kyc_type'].title()}</span>
                    </div>
                    <div class="detail-row">
                        <span class="label">KYC Number:</span>
                        <span class="value">{tourist_dict['kyc_number']}</span>
                    </div>
                </div>
                
                <div class="details">
                    <h3>Trip Information</h3>
                    <div class="detail-row">
                        <span class="label">Start Date:</span>
                        <span class="value">{tourist_dict['start_date']}</span>
                    </div>
                    <div class="detail-row">
                        <span class="label">End Date:</span>
                        <span class="value">{tourist_dict['end_date']}</span>
                    </div>
                    <div class="detail-row">
                        <span class="label">Valid Until:</span>
                        <span class="value">{tourist_dict['valid_until']}</span>
                    </div>
                    <div class="detail-row">
                        <span class="label">Status:</span>
                        <span class="value">{tourist_dict['status'].title()}</span>
                    </div>
                    <div class="detail-row">
                        <span class="label">Itinerary:</span>
                        <span class="value">{tourist_dict['trip_itinerary']}</span>
                    </div>
                </div>
                
                <div class="emergency">
                    <h3>🚨 Emergency Contact</h3>
                    <strong>{tourist_dict['emergency_contact']}</strong>
                </div>
                
                <div style="text-align: center; margin-top: 30px; color: #666; font-size: 12px;">
                    <p>Verified on {datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')}</p>
                    <p>Smart Tourist Safety System</p>
                </div>
            </div>
        </body>
        </html>
        """

        return html_template, 200

    except Exception as err:
        print(f"Verification error: {err}")
        return f"<h1>Verification Error</h1><p>Error: {err}</p>", 500

@app.route('/all_tourists', methods=['GET'])
def get_all_tourists():
    """Get all tourists (for admin/police use)"""
    try:
        conn = get_db_connection()
        if conn is None:
            return jsonify({"error": "Database connection failed."}), 500

        cursor = conn.cursor()
        cursor.execute("SELECT id, name, age, kyc_type, kyc_number, start_date, end_date, status, emergency_contact FROM tourists ORDER BY created_at DESC")
        
        tourists = cursor.fetchall()
        conn.close()

        tourist_list = [dict(tourist) for tourist in tourists]

        return jsonify({
            "tourists": tourist_list,
            "total_count": len(tourist_list)
        }), 200

    except Exception as err:
        print(f"Get all tourists error: {err}")
        return jsonify({"error": f"Failed to fetch tourists: {err}"}), 500

@app.route('/blockchain_transactions', methods=['GET'])
def get_blockchain_transactions():
    """Get all blockchain transactions from the ledger"""
    try:
        ledger_file = 'blockchain_data/blockchain_ledger.json'
        
        if not os.path.exists(ledger_file):
            return jsonify({"transactions": [], "total_count": 0}), 200
        
        with open(ledger_file, 'r') as f:
            transactions = json.load(f)
        
        return jsonify({
            "transactions": transactions,
            "total_count": len(transactions)
        }), 200
        
    except Exception as err:
        print(f"Blockchain transactions error: {err}")
        return jsonify({"error": f"Failed to fetch transactions: {err}"}), 500

@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    db_status = "connected" if get_db_connection() is not None else "disconnected"
    return jsonify({
        "status": "healthy",
        "database": db_status,
        "database_type": "SQLite",
        "timestamp": datetime.datetime.now().isoformat()
    }), 200

@app.route('/', methods=['GET'])
def home():
    """Simple registration form"""
    return """
    <!DOCTYPE html>
    <html>
    <head>
        <title>Tourist Registration</title>
        <style>
            body { font-family: Arial, sans-serif; margin: 40px; background-color: #f5f5f5; }
            .container { background-color: white; padding: 30px; border-radius: 10px; max-width: 600px; margin: 0 auto; }
            input, select, textarea { width: 100%; padding: 10px; margin: 10px 0; border: 1px solid #ddd; border-radius: 5px; }
            button { background-color: #007bff; color: white; padding: 15px 30px; border: none; border-radius: 5px; cursor: pointer; }
            button:hover { background-color: #0056b3; }
        </style>
    </head>
    <body>
        <div class="container">
            <h1>🎫 Tourist Registration</h1>
            <p>Register for your digital tourist ID</p>
            <form id="registrationForm">
                <input type="text" id="name" placeholder="Full Name" required>
                <input type="number" id="age" placeholder="Age" required>
                <input type="date" id="dob" placeholder="Date of Birth" required>
                <select id="kyc_type" required>
                    <option value="">Select KYC Type</option>
                    <option value="passport">Passport</option>
                    <option value="national_id">National ID</option>
                    <option value="driving_license">Driving License</option>
                </select>
                <input type="text" id="kyc_number" placeholder="KYC Document Number" required>
                <input type="date" id="start_date" placeholder="Trip Start Date" required>
                <input type="date" id="end_date" placeholder="Trip End Date" required>
                <textarea id="trip_itinerary" placeholder="Trip Itinerary" required></textarea>
                <input type="text" id="emergency_contact" placeholder="Emergency Contact" required>
                <button type="submit">Register Tourist ID</button>
            </form>
            <div id="result" style="margin-top: 20px;"></div>
        </div>
        
        <script>
        document.getElementById('registrationForm').addEventListener('submit', async function(e) {
            e.preventDefault();
            const formData = {
                name: document.getElementById('name').value,
                age: parseInt(document.getElementById('age').value),
                dob: document.getElementById('dob').value,
                kyc_type: document.getElementById('kyc_type').value,
                kyc_number: document.getElementById('kyc_number').value,
                start_date: document.getElementById('start_date').value,
                end_date: document.getElementById('end_date').value,
                trip_itinerary: document.getElementById('trip_itinerary').value,
                emergency_contact: document.getElementById('emergency_contact').value
            };
            
            try {
                const response = await fetch('/register', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify(formData)
                });
                
                const result = await response.json();
                
                if (response.ok) {
                    document.getElementById('result').innerHTML = `
                        <div style="background-color: #d4edda; padding: 15px; border-radius: 5px; color: #155724;">
                            <h3>✅ Registration Successful!</h3>
                            <p><strong>Tourist ID:</strong> ${result.tourist_id}</p>
                            <p><strong>QR Code:</strong></p>
                            <img src="${result.qr_code}" style="max-width: 200px;">
                        </div>
                    `;
                } else {
                    document.getElementById('result').innerHTML = `
                        <div style="background-color: #f8d7da; padding: 15px; border-radius: 5px; color: #721c24;">
                            <h3>❌ Registration Failed</h3>
                            <p>${result.error}</p>
                        </div>
                    `;
                }
            } catch (error) {
                document.getElementById('result').innerHTML = `
                    <div style="background-color: #f8d7da; padding: 15px; border-radius: 5px; color: #721c24;">
                        <h3>❌ Error</h3>
                        <p>${error.message}</p>
                    </div>
                `;
            }
        });
        </script>
    </body>
    </html>
    """

# Location tracking endpoints
@app.route('/api/update-location', methods=['POST'])
def update_location():
    """Update tourist location for real-time tracking"""
    try:
        data = request.get_json()
        tourist_id = data.get('tourist_id')
        latitude = data.get('latitude')
        longitude = data.get('longitude')
        accuracy = data.get('accuracy')
        altitude = data.get('altitude') 
        speed = data.get('speed')
        heading = data.get('heading')
        
        # Validate required fields
        if not all([tourist_id, latitude, longitude]):
            return jsonify({'success': False, 'error': 'Tourist ID, latitude, and longitude are required'}), 400
        
        # Verify tourist exists
        conn = get_db_connection()
        if conn is None:
            return jsonify({'success': False, 'error': 'Database connection failed'}), 500
        
        cursor = conn.cursor()
        cursor.execute('SELECT id FROM tourists WHERE id = ? AND status = "active"', (tourist_id,))
        if not cursor.fetchone():
            conn.close()
            return jsonify({'success': False, 'error': 'Tourist not found or inactive'}), 404
        
        # Insert location data
        cursor.execute("""
            INSERT INTO tourist_locations 
            (tourist_id, latitude, longitude, accuracy, altitude, speed, heading)
            VALUES (?, ?, ?, ?, ?, ?, ?)
        """, (tourist_id, latitude, longitude, accuracy, altitude, speed, heading))
        
        conn.commit()
        conn.close()
        
        return jsonify({
            'success': True,
            'message': 'Location updated successfully',
            'timestamp': datetime.datetime.now().isoformat()
        })
        
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route('/api/get-location/<tourist_id>', methods=['GET'])
def get_location(tourist_id):
    """Get latest location of a specific tourist"""
    try:
        conn = get_db_connection()
        if conn is None:
            return jsonify({'success': False, 'error': 'Database connection failed'}), 500
        
        cursor = conn.cursor()
        
        # Get latest location with tourist info
        cursor.execute("""
            SELECT t.id, t.name, t.status, tl.latitude, tl.longitude, 
                   tl.accuracy, tl.altitude, tl.speed, tl.heading, tl.timestamp
            FROM tourists t
            LEFT JOIN tourist_locations tl ON t.id = tl.tourist_id
            WHERE t.id = ?
            ORDER BY tl.timestamp DESC
            LIMIT 1
        """, (tourist_id,))
        
        result = cursor.fetchone()
        conn.close()
        
        if not result:
            return jsonify({'success': False, 'error': 'Tourist not found'}), 404
        
        tourist_data = {
            'tourist_id': result[0],
            'name': result[1],
            'status': result[2],
            'location': {
                'latitude': result[3],
                'longitude': result[4],
                'accuracy': result[5],
                'altitude': result[6],
                'speed': result[7],
                'heading': result[8],
                'timestamp': result[9]
            } if result[3] is not None else None
        }
        
        return jsonify({'success': True, 'data': tourist_data})
        
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route('/api/get-all-locations', methods=['GET'])
def get_all_locations():
    """Get latest locations of all active tourists for police dashboard"""
    try:
        conn = get_db_connection()
        if conn is None:
            return jsonify({'success': False, 'error': 'Database connection failed'}), 500
        
        cursor = conn.cursor()
        
        # Get latest location for each active tourist
        cursor.execute("""
            SELECT t.id, t.name, t.status, t.emergency_contact,
                   tl.latitude, tl.longitude, tl.accuracy, tl.timestamp
            FROM tourists t
            LEFT JOIN (
                SELECT tourist_id, latitude, longitude, accuracy, timestamp,
                       ROW_NUMBER() OVER (PARTITION BY tourist_id ORDER BY timestamp DESC) as rn
                FROM tourist_locations
            ) tl ON t.id = tl.tourist_id AND tl.rn = 1
            WHERE t.status = 'active'
            ORDER BY t.name
        """)
        
        results = cursor.fetchall()
        conn.close()
        
        tourists = []
        for row in results:
            tourist = {
                'tourist_id': row[0],
                'name': row[1],
                'status': row[2],
                'emergency_contact': row[3],
                'location': {
                    'latitude': row[4],
                    'longitude': row[5],
                    'accuracy': row[6],
                    'timestamp': row[7]
                } if row[4] is not None else None
            }
            tourists.append(tourist)
        
        return jsonify({'success': True, 'data': tourists})
        
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route('/api/search-nearby', methods=['GET'])
def search_nearby():
    """Search for tourists near a specific location"""
    try:
        latitude = float(request.args.get('latitude'))
        longitude = float(request.args.get('longitude'))
        radius_km = float(request.args.get('radius', 5.0))  # Default 5km radius
        
        conn = get_db_connection()
        if conn is None:
            return jsonify({'success': False, 'error': 'Database connection failed'}), 500
        
        cursor = conn.cursor()
        
        # Get all active tourists with their latest locations
        cursor.execute("""
            SELECT t.id, t.name, t.emergency_contact,
                   tl.latitude, tl.longitude, tl.timestamp
            FROM tourists t
            JOIN (
                SELECT tourist_id, latitude, longitude, timestamp,
                       ROW_NUMBER() OVER (PARTITION BY tourist_id ORDER BY timestamp DESC) as rn
                FROM tourist_locations
            ) tl ON t.id = tl.tourist_id AND tl.rn = 1
            WHERE t.status = 'active'
        """)
        
        results = cursor.fetchall()
        conn.close()
        
        nearby_tourists = []
        for row in results:
            # Calculate distance using Haversine formula
            from math import radians, cos, sin, asin, sqrt
            
            lat1, lon1 = radians(latitude), radians(longitude)
            lat2, lon2 = radians(row[3]), radians(row[4])
            
            dlat = lat2 - lat1
            dlon = lon2 - lon1
            a = sin(dlat/2)**2 + cos(lat1) * cos(lat2) * sin(dlon/2)**2
            distance_km = 2 * asin(sqrt(a)) * 6371  # Earth radius in km
            
            if distance_km <= radius_km:
                tourist = {
                    'tourist_id': row[0],
                    'name': row[1],
                    'emergency_contact': row[2],
                    'location': {
                        'latitude': row[3],
                        'longitude': row[4],
                        'timestamp': row[5]
                    },
                    'distance_km': round(distance_km, 2)
                }
                nearby_tourists.append(tourist)
        
        # Sort by distance
        nearby_tourists.sort(key=lambda x: x['distance_km'])
        
        return jsonify({
            'success': True,
            'data': nearby_tourists,
            'search_center': {'latitude': latitude, 'longitude': longitude},
            'radius_km': radius_km
        })
        
    except (ValueError, TypeError) as e:
        return jsonify({'success': False, 'error': 'Invalid coordinates or radius'}), 400
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route('/api/emergency-location', methods=['POST'])
def share_emergency_location():
    """Share emergency location for a tourist"""
    try:
        data = request.get_json()
        tourist_id = data.get('tourist_id')
        latitude = data.get('latitude')
        longitude = data.get('longitude')
        emergency_type = data.get('emergency_type', 'general')
        
        if not all([tourist_id, latitude, longitude]):
            return jsonify({'success': False, 'error': 'Tourist ID, latitude, and longitude are required'}), 400
        
        conn = get_db_connection()
        if conn is None:
            return jsonify({'success': False, 'error': 'Database connection failed'}), 500
        
        cursor = conn.cursor()
        
        # Verify tourist exists
        cursor.execute('SELECT id, name FROM tourists WHERE id = ? AND status = "active"', (tourist_id,))
        tourist = cursor.fetchone()
        if not tourist:
            conn.close()
            return jsonify({'success': False, 'error': 'Tourist not found or inactive'}), 404
        
        # Insert emergency location
        cursor.execute("""
            INSERT INTO emergency_locations 
            (tourist_id, latitude, longitude, emergency_type)
            VALUES (?, ?, ?, ?)
        """, (tourist_id, latitude, longitude, emergency_type))
        
        emergency_id = cursor.lastrowid
        conn.commit()
        conn.close()
        
        return jsonify({
            'success': True,
            'message': 'Emergency location shared successfully',
            'emergency_id': emergency_id,
            'tourist_name': tourist[1],
            'timestamp': datetime.datetime.now().isoformat()
        })
        
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route('/api/get-emergencies', methods=['GET'])
def get_emergencies():
    """Get all active emergency locations for police dashboard"""
    try:
        conn = get_db_connection()
        if conn is None:
            return jsonify({'success': False, 'error': 'Database connection failed'}), 500
        
        cursor = conn.cursor()
        
        cursor.execute("""
            SELECT e.id, e.tourist_id, t.name, t.emergency_contact,
                   e.latitude, e.longitude, e.emergency_type, e.timestamp, e.status
            FROM emergency_locations e
            JOIN tourists t ON e.tourist_id = t.id
            WHERE e.status = 'active'
            ORDER BY e.timestamp DESC
        """)
        
        results = cursor.fetchall()
        conn.close()
        
        emergencies = []
        for row in results:
            emergency = {
                'emergency_id': row[0],
                'tourist_id': row[1],
                'name': row[2],
                'emergency_contact': row[3],
                'location': {
                    'latitude': row[4],
                    'longitude': row[5]
                },
                'emergency_type': row[6],
                'timestamp': row[7],
                'status': row[8]
            }
            emergencies.append(emergency)
        
        return jsonify({'success': True, 'data': emergencies})
        
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

if __name__ == '__main__':
    print("🚀 Starting Smart Tourist Safety System Backend")
    print(f"📊 Database: SQLite")
    print(f"🌐 Server: http://{YOUR_LOCAL_IP_ADDRESS}:5000")
    print("=" * 50)
    
    # Initialize database
    init_database()
    
    app.run(host='0.0.0.0', port=5000, debug=True)