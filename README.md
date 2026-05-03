# Telco Project

## How to Set Up Your Repository

**WARNING**: This is a template project. Do not fork this repository.

Please follow the visual steps below to create and set up the project repository on your own GitHub profile.

1. Click the **"Use this template"** button at the top right of this page.

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/547179ce-f2ac-4394-ad63-11e35a7daa74" />

<br><br>

2. Select **"Create a new repository"** to generate your own public repository for this task.

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/a1893fef-731f-4c9a-bf68-79db6a39bea9" />

<br><br>

3. Name your repository as **"telco-project"** and click the **"Create repository"** button.

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/7fe03880-8d77-4fcd-a076-827aab2328e5" />

<br><br>

Upload all of your solutions to `github.com/yourusername/telco-project`.

---

## Overview

In this project, you will take on the role of a developer at **i2i Systems**, where you are tasked with fulfilling various team requests through database operations. 

You will receive `.csv` files containing telecom-related data to use for answering the provided questions. Please organize your work as follows:
* Save your SQL query solutions in a separate file (e.g., `SOLUTIONS.sql`).
* Include your database table creation scripts, along with their respective indexes and constraints, in another separate file (e.g., `TABLE_CREATION_SCRIPTS.sql`).

You must **create your own repository using this template** and upload your work there. 
Do **not** attempt to push changes directly to this repository or any of its original branches.

---

## Operational Requirements

1. **Oracle XE Setup**
  * Create a [Docker](https://www.docker.com/products/docker-desktop/) container running **Oracle XE**.  
  * Ensure that the database is properly configured and accessible from your local machine.

2. **DBeaver Installation**
  * Download and install [DBeaver](https://dbeaver.io/).  
  * Establish a connection to your local Oracle XE instance using the DBeaver client.

3. **Data Import**
  * Using the provided `.csv` files containing telecom data, design and **create the necessary tables** in Oracle XE. 
  * **Import the data** from the `.csv` files into your newly created tables, ensuring the schema accurately reflects the provided dataset.

4. **Bonus Tasks (Optional for Extra Points)**
  * **Docker Compose & Reproducibility:** Provide a `docker-compose.yml` file to spin up the Oracle XE database environment easily. Include clear documentation in your repository (with screenshots) explaining the step-by-step process to reproduce your setup.
  * **Automated Database Seeding:** Configure your Docker Compose setup to automatically run your database scripts (table creation) upon container initialization.

---

## Functional Requirements

You must write SQL queries to address the scenarios listed below. For each query, include comments explaining your approach in **at least three sentences**. Submissions with missing answers or explanations shorter than the required length will **not be evaluated** and will receive **0 points**.

---

### 1. Tariff-Based Customer Queries

**1.1** List the customers who are subscribed to the 'Kobiye Destek' tariff.  
**1.2** Find the newest customer who subscribed to this tariff.

---

### 2. Tariff Distribution

**2.1** Find the distribution of tariffs among the customers.

---

### 3. Customer Signup Analysis

**3.1** Identify the earliest customers to sign up.  
*(Hint: The earliest customers might not necessarily have the lowest IDs.)*

**3.2** Find the distribution of these earliest customers across different cities, including the total count for each city.

---

### 4. Missing Monthly Records

**4.1** Every customer has a monthly fee, and the dataset contains this month's usage values. However, an insertion error occurred, and some customers' monthly records are missing. Identify the IDs of these missing customers.

**4.2** Find the distribution of these missing customers across different cities.

---

### 5. Usage Analysis

**5.1** Find the customers who have used at least 75% of their data limit.  
**5.2** Identify the customers who have completely exhausted all of their package limits (data, minutes, and SMS).

---

### 6. Payment Analysis

**6.1** Find the customers who have unpaid fees.  
**6.2** Find the distribution of all payment statuses across the different tariffs.

---

## Notes

* You have the creative freedom to design the database schema as you see fit, based on the provided dataset.
* Pay close attention to applying the appropriate data types and constraints when creating your tables.
* You may use DBeaver or SQL*Plus to handle the `.csv` data imports into Oracle XE.
* Thoroughly test each query and document both the SQL statement and its resulting output in your submission.

---

## 🐳 Docker Setup — Oracle XE 21c

This section covers the **Docker Compose & Reproducibility** and **Automated Database Seeding** bonus tasks.

### Prerequisites

| Tool | Version | Download |
|------|---------|----------|
| Docker Desktop | ≥ 4.x | https://www.docker.com/products/docker-desktop/ |
| Docker Compose | ≥ 2.x (bundled with Desktop) | — |
| DBeaver Community | ≥ 23.x | https://dbeaver.io/ |
| Oracle Container Registry Account | free | https://container-registry.oracle.com |

---

### Step 1 — Authenticate with Oracle Container Registry

Oracle's official images require a (free) login before the first pull.

```bash
docker login container-registry.oracle.com
```

Enter your Oracle account credentials when prompted.
You only need to do this **once** per machine.

---

### Step 2 — Clone / open the project

```bash
git clone https://github.com/<your-username>/telco-project.git
cd telco-project
```

Expected directory structure:

```
telco-project/
├── docker-compose.yml
├── init-scripts/
│   └── 00_example_seed.sql   ← rename / replace with your scripts
├── CUSTOMERS.csv
├── MONTHLY_STATS.csv
├── TARIFFS.csv
└── README.md
```

---

### Step 3 — Add your SQL scripts to `init-scripts/`

Place your `TABLE_CREATION_SCRIPTS.sql` (and any seed files) inside the `init-scripts/` folder.
Files are executed **in alphabetical order**, so use a numeric prefix to control the sequence:

```
init-scripts/
├── 00_table_creation.sql   ← DDL (CREATE TABLE …)
├── 01_seed_tariffs.sql     ← DML (INSERT INTO …)
└── 02_seed_customers.sql
```

> **Important:** scripts run as the `SYSTEM` user in the `XE` database (CDB root).
> Connect to the `XEPDB1` pluggable database inside your scripts if you want data in the PDB:
> ```sql
> ALTER SESSION SET CONTAINER = XEPDB1;
> ```

---

### Step 4 — Start the container

```bash
docker compose up -d
```

The **first boot** takes approximately **3–5 minutes** while Oracle initialises the database files.
Track progress with:

```bash
docker compose logs -f oracle-xe
```

You will see the message below when the database is ready:

```
DATABASE IS READY TO USE!
```

---

### Step 5 — Verify the seed scripts ran

```bash
docker exec -it oracle-xe-21c sqlplus system/OracleXE_2024!@//localhost:1521/XE
```

Inside SQL*Plus:

```sql
SELECT * FROM seed_test;
-- Expected: 1 row — "Seed executed successfully"
EXIT;
```

---

### Step 6 — Stop / remove the container

```bash
# Stop (data is preserved in the named volume)
docker compose down

# Stop AND delete all data (full reset)
docker compose down -v
```

---

## 🔌 Connecting via DBeaver

### Step 1 — Create a new connection

1. Open **DBeaver**.
2. Click **Database → New Database Connection** (or press `Ctrl/Cmd + Shift + N`).
3. Select **Oracle** from the driver list and click **Next**.

---

### Step 2 — Fill in the connection details

| Field | Value |
|-------|-------|
| **Connection Type** | Basic |
| **Host** | `localhost` |
| **Port** | `1521` |
| **Database / SID** | `XE` |
| **Authentication** | Database Native |
| **Username** | `system` |
| **Password** | `OracleXE_2024!` |

> **Tip — SID vs Service Name:**
> In the *Connection Type* dropdown, choose **SID** and enter `XE`.
> Alternatively, use **Service Name** = `XEPDB1` to connect directly to the pluggable database.

---

### Step 3 — Download / install the Oracle JDBC driver

If DBeaver prompts you to install the driver:

1. Click **Download** in the driver-installation dialog.
2. DBeaver downloads the `ojdbc11.jar` automatically — no manual steps needed.

---

### Step 4 — Test the connection

Click **Test Connection …**

A green ✅ *"Connected"* badge confirms everything is working.
Click **Finish** to save the connection.

---

### Step 5 — Browse your schemas

In the **Database Navigator** panel (left sidebar):

```
localhost (Oracle XE)
 └── XE
      └── System Schemas
           └── SYSTEM
                └── Tables
                     └── SEED_TEST   ← confirms auto-seeding worked
```

You can now run SQL scripts, import CSVs, and explore data through DBeaver's GUI.

---

### Connection Credentials Reference

```
Host     : localhost
Port     : 1521
SID      : XE
Service  : XEPDB1   (pluggable database — preferred for new objects)
Username : system
Password : OracleXE_2024!
```

> **Security note:** The password above is for local development only.
> Never use default credentials in a production or shared environment.

---

### Useful Docker Commands Cheat-Sheet

| Action | Command |
|--------|---------|
| Start in background | `docker compose up -d` |
| View live logs | `docker compose logs -f oracle-xe` |
| Open SQL*Plus shell | `docker exec -it oracle-xe-21c sqlplus system/OracleXE_2024!@//localhost:1521/XE` |
| Stop container | `docker compose down` |
| Full reset (delete data) | `docker compose down -v` |
| Check health status | `docker inspect --format='{{.State.Health.Status}}' oracle-xe-21c` |
