# Zippto Night Owl 🦉
### A 10-minute grocery app stays open past midnight. Is it buying a habit or burning cash?

A night order **earns ₹48.71** before store costs and **loses ₹21.52** after them. Both numbers are true. This repo shows what happens in between.

[![Zippto dashboard](dashboard/dashboard.png)](https://YOUR-USERNAME.github.io/zippto-night-owl/)

**[Open the interactive dashboard](https://YOUR-USERNAME.github.io/zippto-night-owl/)**

## Three things worth a look
- **The city gap:** a night order loses ₹52.14 in Hyderabad but only ₹1.77 in Bengaluru.
- **The fading lift:** free delivery raised night orders per user by 14.85%, yet the weekly lift fell from 36.6% to about 0% by week 8.
- **The hidden duplicates:** of 3,702 duplicate rows, only 1,133 were exact copies.

## Answer
**Night orders lose money once night store costs are included.** Figures are for delivered orders since the 28 Sep 2026 launch.

| Metric | Night | Day |
|---|---|---|
| Contribution margin per order | -₹21.52 | ₹97.17 |
| Average order value | ₹475.08 | ₹575.30 |
| On-time delivery | 80.31% | 66.58% |
| Refund rate | 2.72% | 1.81% |

- Before store costs, a night order earns ₹48.71.
- Free delivery raised night orders per user by 14.85%, but the weekly lift faded to about 0% by week 8.

## What I did
1. Cleaned 340,249 raw rows (duplicates, city spellings, UTC to IST, test orders), leaving 316,981 delivered orders.
2. Answered the 12 business questions in MySQL and cross-checked them in Python.
3. Built unit economics by hour band and city, and tested free delivery against control.
4. Built a Data Studio dashboard.

## Folders
| Folder | Contents |
|---|---|
| `sql/` | Table setup, 12 queries and their outputs |
| `notebook/` | Python cleaning and analysis, and MySQL cross-check |
| `er_diagram/` | Database design |
| `dashboard/` | Dashboard image and Excel version |
| `docs/` | Interactive dashboard page |
| `data/` | Cost sheet and dataset link |

![ER diagram](er_diagram/ER_diagram.png)

## Run it (WSL / Ubuntu)
1. `sudo apt update && sudo apt install -y mysql-server python3-venv`
2. Download the dataset (see `data/README.md`) and copy the CSVs into `data/`
3. `bash run.sh`

This drops and recreates the `zippto_night_owl` database, then reruns the SQL and the Python notebook. The MySQL notebook needs a connection string in the `ZIPPTO_DB` environment variable.

Cleaned 340k raw grocery orders, answered the 12 questions in MySQL, cross-checked in Python, built a Data Studio dashboard and added all 3 bonuses.
Finding: a night order earns ₹48.71 before store costs but loses ₹21.52 after; free delivery's night-order lift faded by week 8.
Next: end free night delivery, and test fewer night stores in Hyderabad and Gurugram for four weeks.
