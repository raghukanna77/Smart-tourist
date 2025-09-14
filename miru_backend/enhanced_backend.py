"""
Enhanced Flask Backend for Smart Tourist Safety System
Supports both MySQL and SQLite databases
"""

import datetime
import qrcode
import uuid
import json
import os
import mysql.connector
import sqlite3
from flask import Flask, request, jsonify, render_template_string
from flask_cors import CORS
from datetime import date, timedelta
import random
import string
from pathlib import Path

app = Flask(__name__)
CORS(app)

# Configuration
YOUR_LOCAL_IP_ADDRESS = '10.94.109.213'  # Update with your IP
USE_MYSQL = False  # Set to False to use SQLite

# MySQL Configuration
MYSQL_CONFIG = {
    'host': 'localhost',
    'user': 'root',
    'password': 'miru@3435',  # Update with your password
    'database': 'tourist_id_db'
}

# SQLite Configuration
SQLITE_DB_PATH = Path('database') / 'tourist_id.db'

# --- Utility Functions ---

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

    import io
    from base64 import b64encode
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    img_b64 = b64encode(buf.getvalue()).decode("ascii")
    return f"data:image/png;base64,{img_b64}"

def get_db_connection():
    """Establishes and returns a connection to the database."""
    if USE_MYSQL:
        try:
            conn = mysql.connector.connect(**MYSQL_CONFIG)
            return conn
        except mysql.connector.Error as err:
            print(f"MySQL Error: {err}")
            return None
    else:
        try:
            SQLITE_DB_PATH.parent.mkdir(exist_ok=True)
            conn = sqlite3.connect(str(SQLITE_DB_PATH))
            conn.row_factory = sqlite3.Row  # This enables column access by name
            return conn
        except Exception as err:
            print(f"SQLite Error: {err}")
            return None

def update_blockchain_ledger(tourist_id, status):
    """Updates the blockchain ledger file with a new transaction."""
    folder = 'blockchain_data'
    os.makedirs(folder, exist_ok=True)
    ledger_file = os.path.join(folder, 'blockchain_ledger.json')

    transactions = []
    if os.path.exists(ledger_file):
        with open(ledger_file, 'r') as f:
            transactions = json.load(f)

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

# --- API Endpoints ---

@app.route('/register', methods=['POST'])
def register_tourist():
    """Handles tourist registration, saves data to the database, and returns a QR code."""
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
        valid_until = end_date + timedelta(days=1)
        
        sql = """
            INSERT INTO tourists 
            (id, name, age, dob, kyc_type, kyc_number, start_date, end_date, valid_until, 
             trip_itinerary, emergency_contact, status, qr_code_data) 
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """ if not USE_MYSQL else """
            INSERT INTO tourists 
            (id, name, age, dob, kyc_type, kyc_number, start_date, end_date, valid_until, 
             trip_itinerary, emergency_contact, status, qr_code_data) 
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        """
        
        cursor.execute(sql, (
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
        cursor.close()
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
    """Handles ending a tourist's trip by updating the database."""
    try:
        data = request.json
        tourist_id = data.get('tourist_id')

        if not tourist_id:
            return jsonify({"error": "Tourist ID is required."}), 400

        conn = get_db_connection()
        if conn is None:
            return jsonify({"error": "Database connection failed."}), 500

        cursor = conn.cursor()
        
        # Update tourist status to 'ended'
        sql = "UPDATE tourists SET status = ? WHERE id = ?" if not USE_MYSQL else "UPDATE tourists SET status = %s WHERE id = %s"
        cursor.execute(sql, ('ended', tourist_id))

        if cursor.rowcount == 0:
            cursor.close()
            conn.close()
            return jsonify({"error": "Tourist ID not found."}), 404

        conn.commit()
        cursor.close()
        conn.close()

        # Update blockchain ledger
        update_blockchain_ledger(tourist_id, "trip_ended")

        return jsonify({"message": "Trip ended successfully!", "tourist_id": tourist_id}), 200

    except Exception as err:
        print(f"End trip error: {err}")
        return jsonify({"error": f"Failed to end trip: {err}"}), 500

@app.route('/verify/<tourist_id>', methods=['GET'])
def verify_tourist(tourist_id):
    """Verify a tourist ID and return their information."""
    try:
        conn = get_db_connection()
        if conn is None:
            return "<h1>Database connection failed.</h1>", 500

        cursor = conn.cursor()
        sql = "SELECT * FROM tourists WHERE id = ?" if not USE_MYSQL else "SELECT * FROM tourists WHERE id = %s"
        cursor.execute(sql, (tourist_id,))
        
        tourist = cursor.fetchone()
        cursor.close()
        conn.close()

        if tourist is None:
            return "<h1>Invalid Tourist ID</h1><p>The provided tourist ID does not exist in our system.</p>", 404

        # Convert row to dict for easier access
        if USE_MYSQL:
            columns = ['id', 'name', 'age', 'dob', 'kyc_type', 'kyc_number', 'start_date', 'end_date', 'valid_until', 'trip_itinerary', 'emergency_contact', 'status', 'qr_code_data', 'created_at', 'updated_at']
            tourist_dict = dict(zip(columns, tourist))
        else:
            tourist_dict = dict(tourist)

        # Check if tourist ID is still valid
        valid_until = datetime.datetime.strptime(str(tourist_dict['valid_until']).split()[0], '%Y-%m-%d').date()
        current_date = date.today()
        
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
    """Get all tourists (for admin/police use)."""
    try:
        conn = get_db_connection()
        if conn is None:
            return jsonify({"error": "Database connection failed."}), 500

        cursor = conn.cursor()
        sql = "SELECT id, name, age, kyc_type, kyc_number, start_date, end_date, status, emergency_contact FROM tourists ORDER BY created_at DESC"
        cursor.execute(sql)
        
        tourists = cursor.fetchall()
        cursor.close()
        conn.close()

        if USE_MYSQL:
            columns = ['id', 'name', 'age', 'kyc_type', 'kyc_number', 'start_date', 'end_date', 'status', 'emergency_contact']
            tourist_list = [dict(zip(columns, tourist)) for tourist in tourists]
        else:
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
    """Get all blockchain transactions from the ledger."""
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

@app.route('/', methods=['GET'])
def home():
    """Home page with registration form."""
    return render_template_string(open('index6.html').read())

@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint."""
    db_status = "connected" if get_db_connection() is not None else "disconnected"
    return jsonify({
        "status": "healthy",
        "database": db_status,
        "database_type": "MySQL" if USE_MYSQL else "SQLite",
        "timestamp": datetime.datetime.now().isoformat()
    }), 200

if __name__ == '__main__':
    print("🚀 Starting Smart Tourist Safety System Backend")
    print(f"📊 Database: {'MySQL' if USE_MYSQL else 'SQLite'}")
    print(f"🌐 Server: http://{YOUR_LOCAL_IP_ADDRESS}:5000")
    print("=" * 50)
    
    # Test database connection on startup
    if get_db_connection() is not None:
        print("✅ Database connection successful")
    else:
        print("❌ Database connection failed - please run setup_database.py first")
    
    app.run(host='0.0.0.0', port=5000, debug=True)