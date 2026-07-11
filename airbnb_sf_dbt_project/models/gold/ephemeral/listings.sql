
{{ config(
    materialized='ephemeral'
) }}



with listings as (
    select listing_id,
            city,
            country,
            property_type,
            property_size,
            room_type,
           listing_created_at as created_at
    from {{ ref('obt') }}
)
select * from listings