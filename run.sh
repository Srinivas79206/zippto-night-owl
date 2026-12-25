#!/usr/bin/env bash
# Run from anywhere in WSL (Ubuntu). Re-runs the SQL and the notebook and saves the outputs.
set -euo pipefail
cd "$(dirname "$0")"

for f in orders customers stores riders experiment_assignment cost_rider_by_hour; do
  if [ ! -f "data/$f.csv" ]; then
    echo "Missing data/$f.csv. See data/README.md for the dataset link."
    exit 1
  fi
done

sudo service mysql start
sudo cp data/*.csv /var/lib/mysql-files/
sudo chmod 644 /var/lib/mysql-files/*.csv
sudo mysql -vv -t --comments < sql/01_tables.sql  > sql/output/01_tables_output.txt
sudo mysql -vv -t --comments < sql/02_queries.sql > sql/output/02_queries_output.txt

[ -d .venv ] || python3 -m venv .venv
.venv/bin/pip install -q -r requirements.txt
.venv/bin/jupyter nbconvert --to notebook --execute --inplace notebook/zippto_night_owl_etl_cleaning.ipynb

echo "Done. See sql/output/ and notebook/zippto_night_owl_etl_cleaning.ipynb"
