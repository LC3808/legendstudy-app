-- Do not delete any records. Stop serving only matching revision-1 DTOs.
-- Retain units/campuses, goals, source evidence and past IDs for all references.
\ir start.sql
lock table public.admissions_history in share row exclusive mode;
do $withdraw$
declare affected integer;
begin
 update public.admissions_history h set is_active=false from tmp_annual96 a
  where h.id=a.history_id and h.unit_id=a.id and h.year=a.year and h.dto=a.dto
    and h.revision=1 and h.is_active;
 get diagnostics affected=row_count;
 if affected<>201 then raise exception 'CHANGED_HISTORY_ABORT_WITHDRAWAL'; end if;
end $withdraw$;
commit;
