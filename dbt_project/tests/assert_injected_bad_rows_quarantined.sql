-- Proof: every injected bad row must land in quarantine with the same reason.
select m.injection_id, m.table_name, m.defect_type, m.key_detail
from {{ source('bronze', 'injected_manifest') }} m
left join {{ ref('quarantine_rows') }} q
    on q.source_table = m.table_name
   and q.reject_reason = m.defect_type
   and q.record_key = m.key_detail
where m.kind = 'bad_row'
  and q.source_table is null