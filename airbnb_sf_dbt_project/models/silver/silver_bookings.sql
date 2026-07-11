
{{ config(
    materialized="incremental",
    unique_key="BOOKING_ID"
)}}

select 
    BOOKING_ID,
    LISTING_ID,
    BOOKING_DATE,
    NIGHTS_BOOKED,
    BOOKING_AMOUNT,
    CLEANING_FEE,
    SERVICE_FEE,
    {{ total_amount('NIGHTS_BOOKED','BOOKING_AMOUNT',2) }}+
    CLEANING_FEE+ SERVICE_FEE as TOTAL_AMOUNT,
    {{ standardize('BOOKING_STATUS') }} as BOOKING_STATUS,
    {{ nights_stayed('nights_booked')}} as NIGHTS_STAYED,
    created_at
from {{ ref('bronze_bookings') }}