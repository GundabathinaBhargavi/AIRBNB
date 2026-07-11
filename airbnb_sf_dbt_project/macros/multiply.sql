
{% macro total_amount(col1,col2,precision) %}
    round({{col1}}*{{col2}},{{precision}})
{% endmacro %}

{% macro standardize(col) %}
    UPPER(trim({{col}}))
{% endmacro %} 

{% macro nights_stayed(col) %}
      case when nights_booked <=2 then 'short_stay'
      when nights_booked >2 and nights_booked <=7 then 'medium_stay'
      else 'long_stay' end
 {% endmacro %}
 

 -- FOR LISTINGS 

{% macro property_size(col) %}
    case when {{col}} <=2 then 'small'
    when {{col}} > 2 and {{col}} <= 4 then 'medium'
    else 'large' end
{% endmacro %}

-- hosts

{% macro response(col) %}
    case when {{col}} > 90 then 'high'
    when {{col}} > 70 and {{col}} <= 90 then 'medium'
    else 'low' end
{% endmacro %}

