{# Metric definitions. Single source of truth. Documented in docs/metrics.md. #}
{# Apply on fct_orders (one row per order). #}

{% macro metric_net_revenue() %}
sum(net_revenue)
{% endmacro %}

{% macro metric_cancellation_rate() %}
avg(case when is_cancelled_or_unavailable then 1.0 else 0.0 end)
{% endmacro %}

{% macro metric_on_time_rate() %}
avg(case when is_on_time then 1.0 else 0.0 end) filter (where is_delivered_valid)
{% endmacro %}

{% macro metric_freight_share() %}
sum(case when not is_cancelled_or_unavailable then items_freight else 0 end)
    / nullif(sum(case when not is_cancelled_or_unavailable then items_gross_value else 0 end), 0)
{% endmacro %}

{% macro metric_avg_review_score() %}
avg(review_score)
{% endmacro %}