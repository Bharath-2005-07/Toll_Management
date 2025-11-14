# Toll Plaza Management System

A comprehensive web-based toll plaza management system built with Flask and MySQL. This system implements a **pre-paid, point-to-point** toll collection model where fare is calculated and collected at entry based on the destination plaza.

## 🚀 Features

### Core Functionality
- **Live Toll Entry**: Real-time transaction logging with automatic fare calculation
- **Dynamic Fare Lookup**: AJAX-based fare preview based on vehicle type and route
- **Vehicle Management**: Automatic vehicle registration and type tracking
- **Transaction History**: Comprehensive filtering and search capabilities
- **Fare Rules Management**: CRUD operations for route-based pricing
- **Plaza & Booth Management**: Manage toll plazas and associated booths
- **Staff Management**: Track toll plaza staff and booth assignments

### Technical Features
- Server-side validation (plate format, payment modes)
- Parameterized SQL queries (SQL injection protection)
- RESTful API endpoints for AJAX operations
- Responsive Bootstrap UI
- Environment-based configuration
- Real-time booth filtering by plaza

## 📋 Prerequisites

- Python 3.8+
- MySQL 8.0+
- pip (Python package manager)

## 🛠️ Installation

### 1. Clone the Repository
```bash
git clone https://github.com/TejaatExploring/Toll_Managment.git
cd Toll_Managment
```

### 2. Create Virtual Environment
```bash
python -m venv venv

# Windows
venv\Scripts\activate

# Linux/Mac
source venv/bin/activate
```

### 3. Install Dependencies
```bash
pip install flask mysql-connector-python python-dotenv
```

### 4. Database Setup

#### Create Database
```sql
CREATE DATABASE toll_plaza_db;
USE toll_plaza_db;
```

#### Create Tables
```sql
-- Vehicle Types
CREATE TABLE VEHICLE_TYPE (
    type_id INT PRIMARY KEY AUTO_INCREMENT,
    type_name VARCHAR(50) NOT NULL UNIQUE
);

-- Vehicles
CREATE TABLE VEHICLE (
    plate_no VARCHAR(20) PRIMARY KEY,
    type_id INT NOT NULL,
    FOREIGN KEY (type_id) REFERENCES VEHICLE_TYPE(type_id)
);

-- Toll Plazas
CREATE TABLE TOLL_PLAZA (
    plaza_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    location VARCHAR(200) NOT NULL
);

-- Toll Booths
CREATE TABLE TOLL_BOOTH (
    booth_id INT PRIMARY KEY AUTO_INCREMENT,
    booth_no VARCHAR(20) NOT NULL,
    plaza_id INT NOT NULL,
    FOREIGN KEY (plaza_id) REFERENCES TOLL_PLAZA(plaza_id) ON DELETE CASCADE
);

-- Fare Rules (Point-to-Point)
CREATE TABLE FARE_RULES (
    rule_id INT PRIMARY KEY AUTO_INCREMENT,
    start_plaza_id INT NOT NULL,
    destination_plaza_id INT NOT NULL,
    type_id INT NOT NULL,
    fare DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (start_plaza_id) REFERENCES TOLL_PLAZA(plaza_id),
    FOREIGN KEY (destination_plaza_id) REFERENCES TOLL_PLAZA(plaza_id),
    FOREIGN KEY (type_id) REFERENCES VEHICLE_TYPE(type_id),
    UNIQUE KEY unique_route_type (start_plaza_id, destination_plaza_id, type_id)
);

-- Toll Transactions
CREATE TABLE TOLL_TRANSACTION (
    ticket_id INT PRIMARY KEY AUTO_INCREMENT,
    plate_no VARCHAR(20) NOT NULL,
    entry_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    start_booth_id INT NOT NULL,
    destination_plaza_id INT NOT NULL,
    payment_mode VARCHAR(20) NOT NULL,
    fare_amount DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (plate_no) REFERENCES VEHICLE(plate_no),
    FOREIGN KEY (start_booth_id) REFERENCES TOLL_BOOTH(booth_id),
    FOREIGN KEY (destination_plaza_id) REFERENCES TOLL_PLAZA(plaza_id)
);

-- Staff
CREATE TABLE STAFF (
    staff_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    role VARCHAR(50) NOT NULL,
    phone VARCHAR(15),
    booth_id INT,
    FOREIGN KEY (booth_id) REFERENCES TOLL_BOOTH(booth_id) ON DELETE SET NULL
);
```

#### Sample Data
```sql
-- Insert Vehicle Types
INSERT INTO VEHICLE_TYPE (type_name) VALUES 
('Car'), ('Bus'), ('Truck'), ('Motorcycle');

-- Insert Plazas
INSERT INTO TOLL_PLAZA (name, location) VALUES 
('Plaza A', 'Highway 1 Km 10'),
('Plaza B', 'Highway 1 Km 50'),
('Plaza C', 'Highway 1 Km 100');

-- Insert Booths
INSERT INTO TOLL_BOOTH (booth_no, plaza_id) VALUES 
('A1', 1), ('A2', 1),
('B1', 2), ('B2', 2),
('C1', 3), ('C2', 3);

-- Insert Fare Rules (examples)
INSERT INTO FARE_RULES (start_plaza_id, destination_plaza_id, type_id, fare) VALUES
(1, 2, 1, 50.00),  -- Plaza A to B, Car
(1, 2, 2, 100.00), -- Plaza A to B, Bus
(1, 3, 1, 100.00), -- Plaza A to C, Car
(2, 3, 1, 50.00);  -- Plaza B to C, Car
```

### 5. Environment Configuration

Create a `.env` file in the project root:

```env
# Flask Configuration
FLASK_RUN_HOST=127.0.0.1
FLASK_RUN_PORT=5000
FLASK_DEBUG=1

# Secret Key (change in production)
SECRET_KEY=your-secret-key-here

# MySQL Configuration
DB_HOST=localhost
DB_PORT=3306
DB_USER=your_mysql_user
DB_PASSWORD=your_mysql_password
DB_NAME=toll_plaza_db
```

**Important**: Add `.env` to `.gitignore` to protect sensitive credentials.

### 6. Create .gitignore

```gitignore
# Python
__pycache__/
*.py[cod]
*$py.class
*.so
.Python
venv/
env/
ENV/

# Flask
instance/
.webassets-cache

# Environment
.env

# IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db
```

## 🚦 Running the Application

```bash
python app.py
```

The application will be available at `http://127.0.0.1:5000`

## 📁 Project Structure

```
Toll_Managment-main/
├── app.py                      # Main Flask application
├── .env                        # Environment variables (not in git)
├── .gitignore                 # Git ignore rules
├── README.md                  # This file
├── static/
│   ├── style.css              # Global styles
│   └── js/
│       └── fare_display.js    # Dynamic fare lookup
└── templates/
    ├── layout.html            # Base template
    ├── index.html             # Live toll entry form
    ├── transactions.html      # Transaction history
    ├── fares.html             # Fare rules management
    ├── plazas.html            # Plaza & booth management
    ├── staff.html             # Staff management
    ├── vehicles.html          # Deprecated (auto-managed)
    └── exit.html              # Deprecated (pre-paid model)
```

## 🔌 API Endpoints

### Public Endpoints
- `GET /` - Live toll entry form
- `POST /` - Submit new transaction
- `GET /transactions` - View transaction history with filters
- `GET /fares` - Manage fare rules
- `GET /plazas` - Manage plazas and booths
- `GET /staff` - Manage staff

### AJAX Endpoints
- `POST /fare_lookup` - Get fare for route (JSON)
  ```json
  Request: {
    "type_id": 1,
    "start_booth_id": 1,
    "destination_plaza_id": 2
  }
  Response: {
    "found": true,
    "amount": 50.00,
    "rule_id": 1,
    "message": "Fare rule matched."
  }
  ```

- `GET /api/booths?plaza_id=1` - Get booths for plaza
- `GET /api/fare_preview` - Test fare lookup via query params

## 🎨 Key Features Explained

### 1. Live Fare Display
The system provides real-time fare calculation as users select:
- Vehicle Type
- Start Booth (automatically determines start plaza)
- Destination Plaza

The fare is fetched via AJAX and displayed instantly without page reload.

### 2. Plate Format Validation
- Format: `XX-00-XX-0000` (e.g., `KA-01-AB-1234`)
- Server-side validation using regex
- Automatic uppercase conversion

### 3. Vehicle Auto-Management
Vehicles are automatically registered on first toll entry with upsert logic:
```sql
INSERT INTO VEHICLE (plate_no, type_id)
VALUES (%s, %s)
ON DUPLICATE KEY UPDATE type_id = VALUES(type_id)
```

### 4. Pre-Paid Model
- Fare is calculated at entry based on declared destination
- Full payment collected upfront
- No exit booth scanning required

## 🔒 Security Features

- ✅ Parameterized SQL queries (prevents SQL injection)
- ✅ Server-side input validation
- ✅ Payment mode whitelist
- ✅ Plate format regex validation
- ✅ Environment-based secrets management
- ✅ `.env` excluded from version control

## 🐛 Troubleshooting

### Database Connection Issues
```python
# Check DB_CONFIG in app.py matches your MySQL setup
# Verify MySQL service is running
# Test connection: mysql -u username -p
```

### Fare Not Displaying
1. Check browser console for JavaScript errors
2. Verify `/fare_lookup` endpoint returns data:
   ```
   curl -X POST http://127.0.0.1:5000/fare_lookup \
     -H "Content-Type: application/json" \
     -d '{"type_id":1,"start_booth_id":1,"destination_plaza_id":2}'
   ```
3. Ensure `FARE_RULES` table has matching entries

### Missing Form Fields
Ensure `index.html` has these element IDs:
- `type_id` - Vehicle type select
- `start_booth_id` - Start booth select
- `destination_plaza_id` - Destination plaza select
- `live_price_value` - Price display span
- `live_price_message` - Status message div

## 📊 Database Relationships

```
VEHICLE_TYPE (1) ──< (∞) VEHICLE
VEHICLE_TYPE (1) ──< (∞) FARE_RULES
TOLL_PLAZA (1) ──< (∞) TOLL_BOOTH
TOLL_PLAZA (1) ──< (∞) FARE_RULES (start_plaza_id)
TOLL_PLAZA (1) ──< (∞) FARE_RULES (destination_plaza_id)
TOLL_PLAZA (1) ──< (∞) TOLL_TRANSACTION (destination_plaza_id)
TOLL_BOOTH (1) ──< (∞) TOLL_TRANSACTION (start_booth_id)
TOLL_BOOTH (1) ──< (∞) STAFF (booth_id, optional)
VEHICLE (1) ──< (∞) TOLL_TRANSACTION
```

## 🎯 Future Enhancements

- [ ] User authentication and role-based access
- [ ] Transaction receipts (PDF generation)
- [ ] Dashboard with analytics and charts
- [ ] FASTag integration simulation
- [ ] Multi-language support
- [ ] Mobile app integration
- [ ] Real-time traffic monitoring

## 👥 Contributors

- Bharath - Developer
- Bhanuteja Manchal -Developer
## 📄 License

This project is created for academic purposes (SEM-5 DBMS Project).



**Note**: This is a pre-paid, point-to-point toll collection model. The `/exit` route and post-paid calculations are deprecated in this version.

## 📞 Support

For issues or questions:
- GitHub Issues: https://github.com/TejaatExploring/Toll_Managment/issues
- Email: [your-email@example.com]

---

**Repository**: [https://github.com/TejaatExploring/Toll_Managment](https://github.com/TejaatExploring/Toll_Managment)
