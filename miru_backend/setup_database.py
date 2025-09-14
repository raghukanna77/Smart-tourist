"""
Database setup script for Smart Tourist Safety System
Creates the necessary database and tables for tourist ID management
"""

import mysql.connector
import sqlite3
import os
from pathlib import Path

# MySQL Configuration
MYSQL_CONFIG = {
    'host': 'localhost',
    'user': 'root',
    'password': 'miru@3435',  # Update this with your MySQL password
    'database': 'tourist_id_db'
}

def setup_mysql_database():
    """Set up MySQL database and tables"""
    try:
        # First connect without specifying database to create it
        conn = mysql.connector.connect(
            host=MYSQL_CONFIG['host'],
            user=MYSQL_CONFIG['user'],
            password=MYSQL_CONFIG['password']
        )
        cursor = conn.cursor()
        
        # Create database if it doesn't exist
        cursor.execute(f"CREATE DATABASE IF NOT EXISTS {MYSQL_CONFIG['database']}")
        print(f"✅ Database '{MYSQL_CONFIG['database']}' created/verified")
        
        cursor.close()
        conn.close()
        
        # Now connect to the specific database
        conn = mysql.connector.connect(**MYSQL_CONFIG)
        cursor = conn.cursor()
        
        # Create tourists table
        create_tourists_table = """
        CREATE TABLE IF NOT EXISTS tourists (
            id VARCHAR(255) PRIMARY KEY,
            name VARCHAR(255) NOT NULL,
            age INT NOT NULL,
            dob DATE NOT NULL,
            kyc_type VARCHAR(50) NOT NULL,
            kyc_number VARCHAR(100) NOT NULL,
            start_date DATE NOT NULL,
            end_date DATE NOT NULL,
            valid_until DATE NOT NULL,
            trip_itinerary TEXT,
            emergency_contact VARCHAR(255) NOT NULL,
            status ENUM('active', 'expired', 'ended') DEFAULT 'active',
            qr_code_data TEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        )
        """
        
        cursor.execute(create_tourists_table)
        print("✅ Tourists table created/verified")
        
        # Create verification_logs table for tracking QR code scans
        create_verification_table = """
        CREATE TABLE IF NOT EXISTS verification_logs (
            id INT AUTO_INCREMENT PRIMARY KEY,
            tourist_id VARCHAR(255) NOT NULL,
            verified_by VARCHAR(255),
            verification_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            verification_location VARCHAR(255),
            verification_purpose VARCHAR(255),
            FOREIGN KEY (tourist_id) REFERENCES tourists(id) ON DELETE CASCADE
        )
        """
        
        cursor.execute(create_verification_table)
        print("✅ Verification logs table created/verified")
        
        # Create emergency_contacts table
        create_emergency_contacts_table = """
        CREATE TABLE IF NOT EXISTS emergency_contacts (
            id INT AUTO_INCREMENT PRIMARY KEY,
            tourist_id VARCHAR(255) NOT NULL,
            contact_name VARCHAR(255) NOT NULL,
            contact_phone VARCHAR(50) NOT NULL,
            relationship VARCHAR(100) NOT NULL,
            is_primary BOOLEAN DEFAULT FALSE,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (tourist_id) REFERENCES tourists(id) ON DELETE CASCADE
        )
        """
        
        cursor.execute(create_emergency_contacts_table)
        print("✅ Emergency contacts table created/verified")
        
        conn.commit()
        cursor.close()
        conn.close()
        
        print("🎉 MySQL database setup completed successfully!")
        return True
        
    except mysql.connector.Error as err:
        print(f"❌ MySQL Error: {err}")
        return False
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def setup_sqlite_database():
    """Set up SQLite database as an alternative (easier setup)"""
    try:
        # Create database directory
        db_dir = Path('database')
        db_dir.mkdir(exist_ok=True)
        
        db_path = db_dir / 'tourist_id.db'
        
        conn = sqlite3.connect(str(db_path))
        cursor = conn.cursor()
        
        # Create tourists table
        create_tourists_table = """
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
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
        """
        
        cursor.execute(create_tourists_table)
        print("✅ Tourists table created/verified")
        
        # Create verification_logs table
        create_verification_table = """
        CREATE TABLE IF NOT EXISTS verification_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            tourist_id TEXT NOT NULL,
            verified_by TEXT,
            verification_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            verification_location TEXT,
            verification_purpose TEXT,
            FOREIGN KEY (tourist_id) REFERENCES tourists(id) ON DELETE CASCADE
        )
        """
        
        cursor.execute(create_verification_table)
        print("✅ Verification logs table created/verified")
        
        # Create emergency_contacts table
        create_emergency_contacts_table = """
        CREATE TABLE IF NOT EXISTS emergency_contacts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            tourist_id TEXT NOT NULL,
            contact_name TEXT NOT NULL,
            contact_phone TEXT NOT NULL,
            relationship TEXT NOT NULL,
            is_primary BOOLEAN DEFAULT 0,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (tourist_id) REFERENCES tourists(id) ON DELETE CASCADE
        )
        """
        
        cursor.execute(create_emergency_contacts_table)
        print("✅ Emergency contacts table created/verified")
        
        conn.commit()
        conn.close()
        
        print(f"🎉 SQLite database setup completed successfully at {db_path}!")
        return True
        
    except Exception as e:
        print(f"❌ SQLite Error: {e}")
        return False

def test_database_connection(use_mysql=True):
    """Test database connection and show sample data"""
    if use_mysql:
        try:
            conn = mysql.connector.connect(**MYSQL_CONFIG)
            cursor = conn.cursor()
            cursor.execute("SELECT COUNT(*) FROM tourists")
            count = cursor.fetchone()[0]
            print(f"✅ MySQL connection successful. Current tourists count: {count}")
            cursor.close()
            conn.close()
            return True
        except Exception as e:
            print(f"❌ MySQL connection failed: {e}")
            return False
    else:
        try:
            db_path = Path('database') / 'tourist_id.db'
            conn = sqlite3.connect(str(db_path))
            cursor = conn.cursor()
            cursor.execute("SELECT COUNT(*) FROM tourists")
            count = cursor.fetchone()[0]
            print(f"✅ SQLite connection successful. Current tourists count: {count}")
            conn.close()
            return True
        except Exception as e:
            print(f"❌ SQLite connection failed: {e}")
            return False

def main():
    """Main setup function"""
    print("🏗️  Smart Tourist Database Setup")
    print("=" * 40)
    
    choice = input("Choose database type:\n1. MySQL (recommended for production)\n2. SQLite (easier setup for development)\nEnter choice (1/2): ").strip()
    
    if choice == "1":
        print("\n📊 Setting up MySQL database...")
        if setup_mysql_database():
            test_database_connection(use_mysql=True)
        else:
            print("❌ MySQL setup failed. Consider using SQLite option.")
    elif choice == "2":
        print("\n📊 Setting up SQLite database...")
        if setup_sqlite_database():
            test_database_connection(use_mysql=False)
    else:
        print("❌ Invalid choice. Please run again and select 1 or 2.")
        return
    
    print("\n🔧 Database setup complete!")
    print("\n📝 Next steps:")
    print("1. Update your backend configuration if needed")
    print("2. Start the Flask backend server")
    print("3. Test the tourist registration API")

if __name__ == "__main__":
    main()