
{{ config( materialized="incremental",unique_key="HOST_ID") }}

select 
    HOST_ID,
    HOST_NAME,
    HOST_SINCE,
    IS_SUPERHOST,
    {{ response('response_rate')}} as response_category,
    created_at
from {{ ref('bronze_hosts') }}