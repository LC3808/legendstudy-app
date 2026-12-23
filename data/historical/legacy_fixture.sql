-- Disposable PG test fixture only. Never apply on a deployed database.
create view public.mock_exam_scoring_availability with (security_invoker=true) as  SELECT es.id AS exam_subject_id,
    k.paper_variant,
    k.id AS answer_key_version_id,
    k.version AS answer_key_version,
    k.content_digest,
    k.question_count,
    k.max_score,
        CASE
            WHEN ((k.id IS NULL) OR ((k.scoring_version = 'mixed-v2'::text) AND (k.verification_status <> 'READY'::text))) THEN 'timer_only'::text
            ELSE 'scoring_available'::text
        END AS availability,
    g.id AS grade_cutoff_version_id,
    g.version AS grade_cutoff_version,
    COALESCE(g.certainty, 'unavailable'::text) AS grade_status,
    COALESCE(k.scoring_version, 'mcq5-v1'::text) AS scoring_version,
        CASE
            WHEN (k.id IS NULL) THEN 'NOT_READY'::text
            WHEN (k.scoring_version = 'mcq5-v1'::text) THEN 'READY'::text
            ELSE k.verification_status
        END AS verification_status
   FROM ((exam_subjects es
     LEFT JOIN answer_key_versions k ON (((k.exam_subject_id = es.id) AND k.is_current AND (k.status = 'published'::text) AND (k.scoring_version = ANY (ARRAY['mcq5-v1'::text, 'mixed-v2'::text])))))
     LEFT JOIN grade_cutoff_versions g ON (((g.exam_subject_id = k.exam_subject_id) AND (g.paper_variant = k.paper_variant) AND (g.max_score = k.max_score) AND g.is_current AND (g.status = 'published'::text))));
