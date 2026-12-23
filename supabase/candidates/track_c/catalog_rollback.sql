-- Run only after dependent Track C functions and tables have been removed and catalog revisions backed up.
drop function public.admissions_search(text,int,boolean,int,uuid,uuid),
 public.admissions_university_detail(uuid,int),public.admissions_unit_detail(uuid,int),
 public.admissions_public_outcomes(uuid,int);
drop function public.admissions_catalog_rows(int);
drop table public.admissions_history,public.admission_tracks,public.admission_units,
 public.admission_campuses,public.admission_university_info;
