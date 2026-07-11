{% set congigs=[
    {
        "table" :"AIRBNB.gold.obt",
        "columns":"gold_obt.booking_id,gold_obt.listing_id,gold_obt.host_id,gold_obt.nights_booked,gold_obt.booking_amount,gold_obt.cleaning_fee,gold_obt.service_fee,gold_obt.total_amount,gold_obt.accommodates,gold_obt.bedrooms,gold_obt.bathrooms,gold_obt.price_per_night",
        "alias" : "gold_obt"

    },
    {
        "table":"AIRBNB.gold.dim_listings",
        "columns" :"",
        "alias": "gold_listings",
        "join" :"gold_obt.listing_id = gold_listings.listing_id"
    },
    {
        "table":"AIRBNB.gold.dim_hosts",
        "columns":"",
        "alias": "gold_hosts",
        "join" :"gold_obt.host_id = gold_hosts.host_id"
    }
] %}


select 
    {{ congigs[0].columns}}
from {% for config in congigs %}
    {% if loop.first %}
      {{ config['table'] }} as {{ config['alias'] }}
    {% else %}
        left join {{ config['table'] }} as {{ config['alias'] }}
         on {{ config['join'] }}
    {% endif %}
{% endfor %}
