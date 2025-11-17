import pandas as pd
import numpy as np
import os
import requests
import re
import string
from itertools import product
import json
from airflow import DAG
from datetime import datetime, timedelta
from tempfile import NamedTemporaryFile
from airflow.decorators import dag, task
from airflow.providers.postgres.hooks.postgres import PostgresHook
from rapidfuzz import fuzz, process


# ENGAGE_API_KEY = os.environ['ENGAGE_API_KEY']
# WORKDAY_API_KEY = os.environ['WORKDAY_API_KEY']
SAMPLE_DATA_DIR = "../data/sample_sga_request.json"

DAG_DEFAULT_ARGS = {
    "retries": 0,
    "retry_delay": timedelta(minutes=1.5),
    "owner": "Saketh"
}


@task(multiple_outputs=True)
def get_engage_api_data(params, sample=False): # Blocked -> Need engage api access to see actual structure beyond general sample

    # Important param will be submittedOn (A date we can specify and get all requests past that point) and submittedOnModifier which we set to after or before
    
    if not sample:
        sga_funding_requests_endpoint = 'https://engage-api.campuslabs.com/api/v3.0/finance/request/funding'

        engage_response = requests.get(base_url=sga_funding_requests_endpoint, params=params)
        if not engage_response.ok:
            raise Exception("Failed to get Engage API Data")

        data = engage_response.json()
    else: # Otherwise, we read in the json data from our sample directory
        with open(SAMPLE_DATA_DIR) as f:
            sample_json = json.load(f)

        data_items = sample_json['items']

        # First we want to gather the relevant information, and stage them
        unique_orgs = unique_transactions = unique_sga_docs ={}

        for item in data_items:
            # Finding and inserting unique organizations
            org_data = item['organization']
            if unique_orgs.get(org_data['id'], -1) < 0:
                unique_orgs[org_data['id']] = [org_data['id'], org_data['name'], np.nan, True]


            # Finding and inserting unique sga documents (bills or budget requests)
            
                
            billing_number = item['id']
            org_id = item['organization']['id']
            
            date_approved = item['approvedOn']
            date_created = item['submittedOn']
            
            total_amount_requested = item['submittedAmount']
            reviewer_adjusted_total = item['approvedAmount']
            
            document_type = 'A' if item['requestType'] == 'Funding' else 'B'

            unique_sga_docs[(billing_number, org_id)] = [billing_number, org_id, date_approved, date_created, total_amount_requested, reviewer_adjusted_total, document_type]
            """
            TODO: The flow here is going to go something like this.

            1. Get the unique organizations from the json data (already done above) and save it in a dictionary (to be turned into a temporary csv)
            2. Get the unique transactions from the json data (very similar to what we did with organization)
            3. Use the transactions table we created earlier to get information for the bills, so basically getting the unique billing numbers from the transaction tables, the total approved, etc. and more
            """


@task()
def get_workday_api_data(params): # Blocked -> Need workday api access
    raise NotImplementedError



# FINALIZED
@task()
def get_and_preprocess_excel_data(filepath): # Takes the filepath of unclean data and returns the filepath of the clean data
    # First load in the dataframe
    df = pd.read_csv(filepath)

    # Then, we want to create an org_id column
    unique_organizations = df['SubmittedOnBehalfOf'].unique()
    mapping = {unique_organizations[i]: f"{i+1:04}" for i in range(len(unique_organizations))}
    df.loc[:, 'organization_id'] = df.loc[:, 'SubmittedOnBehalfOf'].apply(lambda x: mapping[x])

    # The next step is to do the same for the section and the line items
    na_line_items_and_sections = df[df['SectionName'].isna() | df['LineItemName'].isna()].index
    df.drop(na_line_items_and_sections, axis=0, inplace=True)

    # There are a lot of duplicate sections which are typed differently, so we need to merge some of those
    def clean_text(text): # Helper function
        text = text.lower()
        text = re.sub(r'[^a-z0-9\s]', '', text)
        text = re.sub(r'\s+', ' ', text)
        return text.strip()
    
    SECTIONS = [
        'Food & Drink',
        'Consumable Goods',
        'Durable Goods',
        'Materials & Equipment',
        'Events & Activities',
        # 'Miscellaneous' Miscellaneous is for anything that doesn't fit in the above categories, so we don't really need to have a seperate mapping for it
    ]

    df.loc[:, 'CleanedSectionName'] = df['SectionName'].apply(clean_text)

    unique_section_nanes = df.loc[:, 'CleanedSectionName'].unique()
    section_mapping = map_to_predefined_sections(unique_section_nanes, SECTIONS, threshold=10)

    df.loc[:, 'Section'] = df.loc[:, 'CleanedSectionName'].map(section_mapping)

    # Next, we map each section to a letter
    unique_sections = df['Section'].unique()
    section_letters = generate_section_letters(len(unique_sections))
    sec_letter_map = dict(zip(unique_sections, section_letters))
    df.loc[:, 'SectionLetter'] = df.loc[:, 'Section'].map(sec_letter_map)


    # The next step is to create number id's for the line items, and this has to be partitioned by section and id
    df['LineItemNum'] = df.groupby(['SectionLetter', 'Id']).cumcount() + 1
    df['LineItemNum'] = df.loc[:, 'LineItemNum'].apply(lambda x: f"{x:02d}")

    dir = "/opt/airflow/data/initial_excel_data/"

    os.makedirs(dir, exist_ok=True)
    path = dir + "cleaned_excel.csv"

    df.to_csv(path)

    return path

def generate_section_letters(n):
    letters = list(string.ascii_uppercase)

    if n <= 26:
        return letters[:n]
    
    extra = n - 26
    combos = (''.join(p) for p in product(letters, repeat=2))
    extended = list(letters) + [next(combos) for _ in range(extra)]
    return extended



def map_to_predefined_sections(sections, categories, threshold=85): #TODO:  Need to make this way more robust
    mapping = {}
    for section in sections:
        match = process.extractOne(section, categories, scorer=fuzz.token_sort_ratio)

        if match and match[1] >= threshold:
            mapping[section] = match[0]
        else:
            mapping[section] = 'Miscellaneous'

    return mapping




@task() # FINALIZED
def get_organizations_from_df(cleaned_excel_dataset):
    # Drop duplicates to get unique org_id + org_name pairs
    df = pd.read_csv(cleaned_excel_dataset)
    unique_organizations = df[['organization_id', 'SubmittedOnBehalfOf']].drop_duplicates()

    org_descriptions = np.full(len(unique_organizations), np.nan)
    actives = np.ones(len(unique_organizations), dtype=bool)

    org_df = pd.DataFrame({
        'org_id': unique_organizations['organization_id'].values,
        'org_name': unique_organizations['SubmittedOnBehalfOf'].values,
        'org_description': org_descriptions,
        'active': actives
    }).reset_index(drop=True)

    dir = "/opt/airflow/data/staging/"

    os.makedirs(dir, exist_ok=True)
    path = dir + "stg_org_data.csv"

    org_df.to_csv(path, index=False)
    return path

def get_document_type(budget_name):
    """
    This function will return the document type based on the budget name.
    'Funding' is type A, and everything else is type B.
    """
    if 'bill' in budget_name.lower():
        return 'A'
    elif 'budget' in budget_name.lower():
        return 'B'
    else:
        return 'B'
    
    
@task()
def get_sga_docs_from_df(cleaned_excel_dataset):
    df = pd.read_csv(cleaned_excel_dataset)
    id_groups = df.groupby('Id')

    approved_totals = id_groups['AdjustedAmount'].sum()
    requested_totals = id_groups['RequestedAmount'].sum()
    
    sga_doc_types = pd.concat([ df['Id'], df['BudgetName']], axis=1 ).drop_duplicates().set_index('Id')

    sga_doc_types = sga_doc_types['BudgetName'].apply(lambda x : get_document_type(x)) #! The data has sga bill and a whole lot of other categories, so which ones are budget requets, and which ones are bills
    
    assert id_groups['SubmittedOnBehalfOf'].nunique().max() == 1, "Some IDs have multiple orgs!"
    orgs = id_groups.agg({ 'organization_id': 'first' })['organization_id']


    assert id_groups['FirstSubmitted'].nunique().max() == 1, "Duplicate dates for bills"
    assert id_groups['LastSubmitted'].nunique().max() == 1, "Duplicate dates for bills"

    dates_created = id_groups.agg({ 'FirstSubmitted': 'first' })['FirstSubmitted']
    dates_approved = id_groups.agg({ 'LastSubmitted': 'first' })['LastSubmitted'] #! The data has first and last submitted but they are minutes away, so im not sure what the approval dates are

    sga_docs_df = pd.DataFrame({
        'billing_number': orgs.index,
        'org_id': orgs,
        'date_created': dates_created,
        'date_approved': dates_approved,
        'total_amount_requested': requested_totals,
        'reviewer_adjusted_total': approved_totals,
        'document_type': sga_doc_types
    }).reset_index(drop=True)

    dir = "/opt/airflow/data/staging/"

    os.makedirs(dir, exist_ok=True)
    path = dir + "stg_sga_docs_data.csv"

    sga_docs_df.to_csv(path, index=False)
    return path

def get_transactions_from_df(cleaned_purchase_req_df):
    # EXCEL DATA
    # Transaction columns are: billing_number, transaction_id, org_id, pr_id, section_letter, line_item_number, item_description, amount_requested, requestee
    # We have without a doubt the: item_description, billing_number (for about half the data), line_item (for about half the data), amount_requested, pr_id, transaction_id (for pr_id and transaction_id its ambigious)
    # We don't have at all: any vendor information, section_letter* (there's a category but i dont think that's the same as the section), requestee
    transaction_id = cleaned_purchase_req_df['transaction_id']
    org_id = cleaned_purchase_req_df['organization_id']
    pr_id = cleaned_purchase_req_df['pr_id']
    item_description = cleaned_purchase_req_df['item_description']
    amount_requested = cleaned_purchase_req_df['amount_requested']

    if 'billing_number' in cleaned_purchase_req_df.columns:
        billing_number = cleaned_purchase_req_df['billing_number']
    else:
        billing_number = pd.Series([None] * len(cleaned_purchase_req_df), index=cleaned_purchase_req_df.index)

    if 'line_item_number' in cleaned_purchase_req_df.columns:
        line_item_number = cleaned_purchase_req_df['line_item_number']
    else:
        line_item_number = cleaned_purchase_req_df.groupby(['section_letter', 'pr_id']).cumcount() + 1

    if 'section_letter' in cleaned_purchase_req_df.columns:
        section_letter = cleaned_purchase_req_df['section_letter']
    else:
        section_letter = None

    if 'line_item_number' in cleaned_purchase_req_df.columns:
        line_item_number = cleaned_purchase_req_df['line_item_number']
    else:
        line_item_number = cleaned_purchase_req_df.groupby(['section_letter', 'pr_id']).cumcount() + 1

    if 'requestee' in cleaned_purchase_req_df.columns:
        requestee = cleaned_purchase_req_df['requestee']
    else:
        requestee = pd.Series([None] * len(cleaned_purchase_req_df), index=cleaned_purchase_req_df.index)
    
    
    transactions_df = pd.DataFrame({
        'billing_number': billing_number,
        'transaction_id': transaction_id,
        'org_id': org_id,
        'purchase_request_id': pr_id,
        'section_letter': section_letter,
        'line_item_number': line_item_number,
        'item_description': item_description,
        'amount_requested': amount_requested,
        'requestee': requestee
    })

    return transactions_df



def get_purchase_reqs_from_df(cleaned_purchase_req_df): # -> Blocked, excel data has no information about purchase requests
    pass


# @task()
# def save_to_temp_csv(df: pd.DataFrame):
#     with NamedTemporaryFile(mode='w+', suffix='.csv', delete=False) as tmp_file:
#         df.to_csv(tmp_file.name, index=False)
#         tmp_path = tmp_file.name

#     return tmp_path


@task()
def push_to_db(staging_table_path, sql_staging_table_name):
    """
    The function will take find the csv tables we stored locally and then write them to the database
    The csv tables should be formatted the exact same way as we expect in the database.
    
    """


    hook = PostgresHook(postgres_conn_id="test_pg")
    connection = hook.get_conn()
    cursor = connection.cursor()

    # Reads csv data that we already have stored and insert into a staging table within the SQL database
    with open(staging_table_path, 'r') as f:
        cursor.copy_expert(
            f"""
            COPY {sql_staging_table_name}
            FROM STDIN WITH CSV HEADER;
            """
        , f)



    if 'org' in sql_staging_table_name:
        sql_side_function_type = 'orgs'
    elif 'sga_doc' in sql_staging_table_name:
        sql_side_function_type = 'sga_docs'
    elif 'purchase' in sql_staging_table_name:
        sql_side_function_type = 'pr'
    else:
        sql_side_function_type = 'transaction'


    insertion_function = f"insert_and_validate_{sql_side_function_type}"

    cursor.execute(f"""
    SELECT {insertion_function}();
    """)

    connection.commit()



@dag(
    dag_id='JFDC_Insertion_ETL',
    default_args=DAG_DEFAULT_ARGS,
    start_date=datetime(2025, 1, 1),
    schedule="@daily",
    catchup=False
)
def insertion_etl():

    @task()
    def say_hello():
        print("hi")


    say_hello()
    
    clean_path = get_and_preprocess_excel_data("/opt/airflow/data/BudgetingSummaryReport 6.csv")

    orgs_df_path = get_organizations_from_df(clean_path)

    sga_docs_df_path = get_sga_docs_from_df(clean_path)
    
    push_to_db(orgs_df_path, "org_staging")   

    push_to_db(sga_docs_df_path, "sga_doc_staging")   



insertion_etl()

































    

