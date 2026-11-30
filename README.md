# PaySim: ISO 8583 Payment Simulator

PaySim is a web-based ATM/POS simulator that shows how financial transactions are processed using the ISO 8583 messaging standard. It was built as a Third Year (TY) academic project at Kaveri College of Arts, Science & Commerce, Pune.

## Features
- Four transaction types: Purchase, Withdrawal, Balance Inquiry, Reversal
- Luhn algorithm card validation (client-side JavaScript and server-side Python)
- Live display of ISO 8583 fields: MTI, DE-2, DE-3, DE-4, DE-7, DE-11, DE-39, DE-41, DE-49
- PIN and balance verification with standard response codes (00, 05, 14, 51, 54, 55, 57, 91, 96)
- Dashboard with transaction statistics and ISO 8583 reference tables
- Searchable and filterable transaction history
- Card registration form (new cards are saved to PostgreSQL)

## Tech Stack
| Layer | Technology |
|---|---|
| Frontend | HTML5, CSS3, JavaScript |
| Backend | Python Flask (REST API) |
| Database | PostgreSQL |
| DB driver | psycopg2 |

## Project Structure
```
PaySim_Final/
├── app.py
├── database_setup.sql
├── templates/
│   ├── index.html
│   ├── dashboard.html
│   └── history.html
└── static/
    ├── style.css
    └── script.js
```

## Database
Database name: `paysim`, with 3 tables:
- `accounts`: card number, holder, balance, PIN, expiry, CVV, card type, status
- `transactions`: trace no, MTI, processing code, amount, terminal, response code, timestamp
- `terminals`: terminal ID, location, type (ATM/POS), status

## Setup
1. Install Python 3.11+ and PostgreSQL.
2. Create the database: `CREATE DATABASE paysim;`
3. Run `database_setup.sql` in pgAdmin or psql.
4. Install dependencies: `pip install flask psycopg2-binary`
5. Set `DB_PASSWORD` in `app.py` to your PostgreSQL password.
6. Run: `python app.py`
7. Open `http://localhost:5000` (or the port set in `app.py`).

## API Endpoints
| Endpoint | Method | Purpose |
|---|---|---|
| `/api/transaction` | POST | Process an ISO 8583 transaction |
| `/api/recent` | GET | Latest 5 transactions |
| `/api/stats` | GET | Dashboard statistics |
| `/api/add_card` | POST | Register a new card |

## Test Cards
| Card | PIN | Type |
|---|---|---|
| 4111 1111 1111 1111 | 1234 | VISA |
| 5500 0055 5555 5559 | 5678 | MASTERCARD |
| 4012 8888 8888 1881 | 9999 | VISA |

These are publicly known test numbers and are not connected to any real account.

## Limitations
- Simulation only: no real payment gateway or card reader
- PINs are stored as plain text for demonstration. Real systems encrypt PINs.
- No user authentication and no SSL/TLS
- Supports only a subset of the 128 ISO 8583 data elements

## Author
Vallabh Kelkar, TY, Kaveri College of Arts, Science & Commerce, Pune
