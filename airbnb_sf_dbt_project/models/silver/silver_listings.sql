
{{ config(
    materialized="incremental",
    unique_key="listing_ID"
)}}


select 
    LISTING_ID,
    HOST_ID,
    PROPERTY_TYPE,
    ROOM_TYPE,
    CITY,
    COUNTRY,
    ACCOMMODATES,
    BATHROOMS,
    BEDROOMS,
    PRICE_PER_NIGHT,
    CREATED_AT,
    {{ property_size('ACCOMMODATES') }} as PROPERTY_SIZE
from {{ ref('bronze_listings') }}