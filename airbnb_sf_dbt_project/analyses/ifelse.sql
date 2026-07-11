
{% set flag = 0 %}

select * from {{ ref("bronze_bookings") }}
{% if flag == 1 %}
  where nights_booked > 10
{% elif flag == 0 %}
  where nights_booked < 10
{% endif %}

   