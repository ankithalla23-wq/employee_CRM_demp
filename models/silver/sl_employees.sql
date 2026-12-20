{{
    config(
        materialized='incremental',

        incremental_strategy='merge',

        unique_key='employee_id',

        pre_hook=[
            "
            INSERT INTO EMPLOYE_CRM.AUDIT.DBT_MODEL_AUDIT
            (
                RUN_ID,
                MODEL_NAME,
                STATUS,
                STARTED_AT
            )
            VALUES
            (
                '{{ invocation_id }}',
                'sl_employees',
                'STARTED',
                CURRENT_TIMESTAMP()
            )
            "
        ],

        post_hook=[
            "
            UPDATE EMPLOYE_CRM.AUDIT.DBT_MODEL_AUDIT
            SET
                STATUS = 'SUCCESS',
                COMPLETED_AT = CURRENT_TIMESTAMP(),
                RECORD_COUNT = (
                    SELECT COUNT(*)
                    FROM {{ this }}
                )
            WHERE RUN_ID = '{{ invocation_id }}'
              AND MODEL_NAME = 'sl_employees'
            "
        ]
    )
}}

with prepared as (

    select
        employee_id,
        first_name,
        last_name,
        concat_ws(' ', first_name, last_name)
            as full_name,
        email,
        department_id,
        job_id,
        hire_date,
        employment_status,
        updated_at
    from {{ ref('br_employees') }}

),

hashed as (

    select
        *,
        {{ row_signature([
            'first_name',
            'last_name',
            'email',
            'department_id',
            'job_id',
            'hire_date',
            'employment_status'
        ]) }} as row_hash
    from prepared

)

select src.*
from hashed src

{{ incremental_changed('employee_id') }}