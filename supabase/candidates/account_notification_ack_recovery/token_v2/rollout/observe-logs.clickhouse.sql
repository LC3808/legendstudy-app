-- Supabase unified Logs Explorer, NOT PostgreSQL SQL Editor.
-- Select an explicit observation window: 15m / 1h / completed 24h.
select log_attributes['request.path'] path,
       log_attributes['response.status_code'] status,count(*) requests
from logs where source='edge_logs' and
(log_attributes['request.path'] like '/rest/v1/rpc/account_deletion_notification%'
 or log_attributes['request.path']='/rest/v1/rpc/account_ops_record')
group by path,status order by path,status;
-- Last completed invocations; time range selected in Logs Explorer.
select timestamp,log_attributes['version'] version,
 log_attributes['response.status_code'] status,
 log_attributes['execution_time_ms'] execution_ms
from logs where source='function_edge_logs'
 and log_attributes['function_id']='7d3e6584-dbea-4624-a328-57d4ddcb53f3'
 and log_attributes['request.pathname'] like '%/dispatch'
order by timestamp desc limit 20;
