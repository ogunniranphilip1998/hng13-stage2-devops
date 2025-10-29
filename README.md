# 🟢🔵 Blue-Green Deployment with Nginx (DevOps Stage 2 Task)

## 📘 Overview
This project implements a **Blue/Green Deployment** architecture using **Docker Compose** and **Nginx** as a reverse proxy with automatic failover and manual switching capability.

Two identical application instances (`app_blue` and `app_green`) run behind Nginx.  
Nginx routes requests to the active pool based on the environment configuration and seamlessly fails over to the backup if the primary becomes unhealthy.

---

## 🧩 Features
- Blue/Green deployment with Nginx upstreams  
- Zero-downtime failover  
- Health checks and retry logic  
- `.env`-based environment configuration  
- Manual traffic switch using `deploy.sh`  
- Compatible with CI/grader images that expose:
  - `/version`
  - `/chaos/start` and `/chaos/stop`
  - `/healthz`

---

## ⚙️ Environment Variables
All configuration is managed through `.env`.  
To create it from the example file:

```bash
cp .env.example .env

