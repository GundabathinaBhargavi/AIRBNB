{% set congigs=[
    {
        "table" :"AIRBNB.SILVER.SILVER_BOOKINGS",
        "columns":"silver_bookings.*",
        "alias" : "silver_bookings"

    },
    {
        "table":"AIRBNB.SILVER.SILVER_listings",
        "columns" :"silver_listings.host_id,silver_listings.property_type,silver_listings.city,silver_listings.room_type,silver_listings.country,silver_listings.accommodates,silver_listings.bedrooms,silver_listings.bathrooms,silver_listings.price_per_night,silver_listings.property_size,silver_listings.created_at as listing_created_at",
        "alias": "silver_listings",
        "join" :"silver_bookings.listing_id = silver_listings.listing_id"
    },
    {
        "table":"AIRBNB.SILVER.SILVER_hosts",
        "columns":"silver_hosts.host_name,silver_hosts.host_since,silver_hosts.is_superhost,silver_hosts.response_category,silver_hosts.created_at as host_created_at",
        "alias": "silver_hosts",
        "join" :"silver_listings.host_id = silver_hosts.host_id"
    }
] %}


select 
    {% for config in congigs %}
        {{ config.columns }}{% if not loop.last %},{% endif %}
    {% endfor %}
from {% for config in congigs %}
    {% if loop.first %}
      {{ config['table'] }} as {{ config['alias'] }}
    {% else %}
        left join {{ config['table'] }} as {{ config['alias'] }}
         on {{ config['join'] }}
    {% endif %}
{% endfor %}
