import pandas as pd
import psycopg2
from psycopg2.extras import execute_values
import plotly.express as px



cultural_orgs = pd.read_csv('/Users/sakethkoona/Documents/Coding Stuff/SGA Data Infra/sga-data/reports/Report1/cultural_club_names.csv')

cultural_orgs = cultural_orgs['Club Name'].tolist()

# Connect to postgres
conn = psycopg2.connect("dbname=sga_test_database user=sakethkoona host=localhost")


query = """
SELECT o.org_name, o.org_id, SUM(s.total_amount_requested) AS requested, SUM(s.reviewer_adjusted_total) AS reviewer_adjusted_total,
SUM(s.total_amount_requested) - SUM(s.reviewer_adjusted_total) AS diff 
FROM sga_document s JOIN organization o on s.org_id = o.org_id
WHERE o.org_name = ANY(%s)
GROUP BY o.org_id
ORDER BY (SUM(s.total_amount_requested) - SUM(s.reviewer_adjusted_total))
DESC
LIMIT 10;
"""

with conn.cursor() as cur:
    cur.execute(query, (cultural_orgs, ))
    results = cur.fetchall()

res = pd.DataFrame(results, columns=['org', 'org_id', 'total_requested', 'reviewer_adjusted', 'diff'])

res['total_requested'] = pd.to_numeric(res['total_requested'], errors='coerce')
res['reviewer_adjusted'] = pd.to_numeric(res['reviewer_adjusted'], errors='coerce')
res['diff'] = pd.to_numeric(res['diff'], errors='coerce')

print(res)

figure = px.bar(res, x="org", y=['total_requested', 'reviewer_adjusted', 'diff'], barmode='group')
figure.show()
