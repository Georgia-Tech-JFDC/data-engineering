def top_ten_over_time(n):
    import pandas as pd
    from pprint import pprint
    
    import plotly.express as px
    # index column is the first column
    
    # n == 0 -> top ten requested amounts
    # n == 1 -> top ten approved amounts
    
    column = ""
    date = ""
    if n == 0:
        column = 'total_amount_requested'
        date = 'date_created'
        y_title = "Total Amount Requested"
        title = "Top 10 Requested Amounts Over Time"
    elif n == 1:
        column = 'reviewer_adjusted_total'
        date = 'date_approved'
        y_title = "Total Amount Approved"
        title = "Top 10 Approved Amounts Over Time"
    else:
        print("Invalid value for n. Use 0 for requested amounts or 1 for approved amounts.")
        return
    
    df = pd.read_csv('../../workflows/data/staging/stg_sga_docs_data.csv', index_col=0)
    
    g = df.groupby('org_id').agg(
        {
            'total_amount_requested': 'sum',
            'reviewer_adjusted_total': 'sum',
            'billing_number': 'count'
        }
    ).rename(columns={
        'billing_number': 'number_of_bills'
    }).sort_values(by=column, ascending=False).head(10).reset_index()
    
    top_ten_ids = g['org_id'].tolist()
    
    lis = []
    for i in top_ten_ids:
        lis.append(df[df['org_id'] == i].sort_values(by=date, ascending=True))
    
    combine = pd.concat(lis)
    
    org_csv = pd.read_csv('../../workflows/data/staging/stg_org_data.csv', index_col=0)
    
    combine['Org Name'] = combine['org_id'].apply(lambda x: org_csv.loc[org_csv['org_id'] == x, 'org_name'].values[0] if x in org_csv['org_id'].values else 'Unknown Org')
    combine[date] = pd.to_datetime(df[date], utc=True)
    
    combine = combine.sort_values(by=date, ascending=True)
    
    combine['Date'] = combine[date]
    combine[y_title] = combine[column]
    
    print(combine)
    
    fig = px.line(combine, x="Date", y=y_title, color='Org Name', title=title)
    fig.show()


if __name__ == "__main__":

    top_ten_over_time(1) # Change to 0 for requested amounts and 1 for approved amounts