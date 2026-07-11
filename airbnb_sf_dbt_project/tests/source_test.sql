{{ config( severity='error') }}

select * from 
{{ source('staging', 'bookings') }} 
where booking_amount<200