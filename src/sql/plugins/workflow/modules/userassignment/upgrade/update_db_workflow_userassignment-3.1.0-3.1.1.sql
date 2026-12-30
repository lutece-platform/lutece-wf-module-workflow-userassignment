-- liquibase formatted sql
--
-- Brings a database of the released 3.1.0 to 3.1.1. These changes were first written in
-- update_db_workflow_userassignment-3.0.1-3.1.0.sql, after 3.1.0 was built: a database already at 3.1.0 never runs a script whose target
-- is 3.1.0 or below. The guards mark a change that is already there as ran. The decoding changesets rewrite the data once: they are
-- guarded on the former changesets, whatever their result.
--

-- changeset workflow-userassignment:update_db_workflow_userassignment-3.1.0-3.1.1-remove-hand-escaping.sql
-- preconditions onFail:MARK_RAN onError:WARN
-- comment formerly update_db_workflow_userassignment-3.0.1-3.1.0-remove-hand-escaping.sql
-- LUT-36211: catch-up of workflow-userassignment:update_db_workflow_userassignment-3.0.0-3.0.1.sql (LUT-33153). That block was added to the develop
-- branch after the 3.0.1 release was cut: the 3.0.1 war does not ship update_db_workflow_userassignment-3.0.0-3.0.1.sql and, its target version
-- not being above 3.0.1, a database installed or upgraded at 3.0.1 never runs it. Its body is copied as is below.
-- It is idempotent (a value without these built-ins is not updated): it runs again harmlessly on the databases that
-- already ran the original block, and the original block stays in place for the databases older than 3.0.1.
-- LUT-33153 (FreeMarker HTML auto-escaping): the message of workflow_task_userassignment_assignment_notification_cf is a
-- FreeMarker template (markers agent_name, resourceId, resourceType) rendered with HTML auto-escaping. Hand escaping
-- (?html, ?xhtml, ?xml, ?rtf, ?web_safe) no longer parses: the notification would fail at run time. It is removed;
-- auto-escaping escapes the marker values. The subject is not a template: unchanged.
-- This script rewrites site data (table workflow_task_userassignment_assignment_notification_cf, column message).
-- Idempotent: a message without these built-ins is not updated.
-- Not handled, to review by hand: <#escape>/<#noescape> directives, and a built-in inside a <script> of a message
-- (it needs ?js_string there). To list them before the upgrade:
--   SELECT id_task FROM workflow_task_userassignment_assignment_notification_cf WHERE message LIKE '%<#escape%' OR message LIKE '%<script%';
UPDATE workflow_task_userassignment_assignment_notification_cf SET message = REPLACE( REPLACE( REPLACE( REPLACE( REPLACE( message, '?html', '' ), '?xhtml', '' ), '?xml', '' ), '?rtf', '' ), '?web_safe', '' )
  WHERE message LIKE '%?html%' OR message LIKE '%?xhtml%' OR message LIKE '%?xml%' OR message LIKE '%?rtf%' OR message LIKE '%?web_safe%';

-- changeset workflow-userassignment:update_db_workflow_userassignment-3.1.0-3.1.1-decode-entities.sql
-- preconditions onFail:MARK_RAN onError:MARK_RAN
-- precondition-sql-check expectedResult:0 SELECT COUNT(1) FROM DATABASECHANGELOG WHERE ID='update_db_workflow_userassignment-3.0.0-3.0.1.sql-decode-entities' AND AUTHOR='workflow-userassignment'
-- precondition-sql-check expectedResult:0 SELECT COUNT(*) FROM DATABASECHANGELOG WHERE ID = 'update_db_workflow_userassignment-3.0.1-3.1.0-decode-entities.sql' AND AUTHOR = 'workflow-userassignment'
-- comment formerly update_db_workflow_userassignment-3.0.1-3.1.0-decode-entities.sql
-- LUT-36211: catch-up of workflow-userassignment:update_db_workflow_userassignment-3.0.0-3.0.1.sql-decode-entities (LUT-34109), added to the develop
-- branch after the 3.0.1 release was cut: a database installed or upgraded at 3.0.1 never runs it. Its body is
-- copied as is below. Guarded by the original id: a database that already ran it (installed before 3.0.1 and upgraded
-- with a later snapshot or beta), or that recorded it at install (fresh install of a later version, data never filtered),
-- marks this block as ran without decoding a second time. The decoding assumes that the data was typed under the
-- input filter of lutece-core 8.0.x; back up the database before the upgrade.
-- comment decodes, once, the HTML entities the removed input filter of lutece-core 8 (sanitizeFilterMode, LUT-34109) wrote into the plain text values: the subject, the sender and the recipients of the assignment notification. Its message, typed with the rich text editor, is left as it is, as is workflow_task_assign_user_information (history).
-- This block rewrites the data of the site. Back up the database before the upgrade. It must run ONCE only: run
-- again, it would decode a second time a text that really holds an entity (a typed &lt; stored as &amp;lt; becomes &lt;
-- once, then < the second time). Only the values matching LIKE '%&%;%' are concerned; to list them before the upgrade,
-- run the WHERE clauses below in a SELECT.
UPDATE workflow_task_userassignment_assignment_notification_cf SET subject = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(subject, '&#39;', ''''), '&#x27;', ''''), '&#34;', '"'), '&quot;', '"'), '&#96;', '`'), '&#61;', '='), '&#64;', '@'), '&#43;', '+'), '&lt;', '<'), '&gt;', '>'), '&amp;', '&') WHERE subject LIKE '%&%;%';
UPDATE workflow_task_userassignment_assignment_notification_cf SET sender_name = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(sender_name, '&#39;', ''''), '&#x27;', ''''), '&#34;', '"'), '&quot;', '"'), '&#96;', '`'), '&#61;', '='), '&#64;', '@'), '&#43;', '+'), '&lt;', '<'), '&gt;', '>'), '&amp;', '&') WHERE sender_name LIKE '%&%;%';
UPDATE workflow_task_userassignment_assignment_notification_cf SET sender_email = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(sender_email, '&#39;', ''''), '&#x27;', ''''), '&#34;', '"'), '&quot;', '"'), '&#96;', '`'), '&#61;', '='), '&#64;', '@'), '&#43;', '+'), '&lt;', '<'), '&gt;', '>'), '&amp;', '&') WHERE sender_email LIKE '%&%;%';
UPDATE workflow_task_userassignment_assignment_notification_cf SET recipients_cc = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(recipients_cc, '&#39;', ''''), '&#x27;', ''''), '&#34;', '"'), '&quot;', '"'), '&#96;', '`'), '&#61;', '='), '&#64;', '@'), '&#43;', '+'), '&lt;', '<'), '&gt;', '>'), '&amp;', '&') WHERE recipients_cc LIKE '%&%;%';
UPDATE workflow_task_userassignment_assignment_notification_cf SET recipients_bcc = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(recipients_bcc, '&#39;', ''''), '&#x27;', ''''), '&#34;', '"'), '&quot;', '"'), '&#96;', '`'), '&#61;', '='), '&#64;', '@'), '&#43;', '+'), '&lt;', '<'), '&gt;', '>'), '&amp;', '&') WHERE recipients_bcc LIKE '%&%;%';

-- changeset workflow-userassignment:update_db_workflow_userassignment-3.1.0-3.1.1-decode-entities-history.sql
-- preconditions onFail:MARK_RAN onError:MARK_RAN
-- precondition-sql-check expectedResult:0 SELECT COUNT(1) FROM DATABASECHANGELOG WHERE ID='update_db_workflow_userassignment-3.0.0-3.0.1.sql-decode-entities-history' AND AUTHOR='workflow-userassignment'
-- precondition-sql-check expectedResult:0 SELECT COUNT(*) FROM DATABASECHANGELOG WHERE ID = 'update_db_workflow_userassignment-3.0.1-3.1.0-decode-entities-history.sql' AND AUTHOR = 'workflow-userassignment'
-- comment formerly update_db_workflow_userassignment-3.0.1-3.1.0-decode-entities-history.sql
-- LUT-36211: catch-up of workflow-userassignment:update_db_workflow_userassignment-3.0.0-3.0.1.sql-decode-entities-history (LUT-34109), added to the develop
-- branch after the 3.0.1 release was cut: a database installed or upgraded at 3.0.1 never runs it. Its body is
-- copied as is below. Guarded by the original id: a database that already ran it (installed before 3.0.1 and upgraded
-- with a later snapshot or beta), or that recorded it at install (fresh install of a later version, data never filtered),
-- marks this block as ran without decoding a second time. The decoding assumes that the data was typed under the
-- input filter of lutece-core 8.0.x; back up the database before the upgrade.
-- comment decodes, once, the HTML entities the removed input filter of lutece-core 8 (sanitizeFilterMode, LUT-34109) wrote into workflow_task_assign_user_information, which the back office shows: the e-mail of the notified user (key INFORMATION, copied from core_admin_user.email, which the core decodes). The user ids (key USER_ID) and the keys (identifiers) are left as they are.
-- This block rewrites the data of the site. Back up the database before the upgrade. It must run ONCE only: run
-- again, it would decode a second time a text that really holds an entity (a typed &lt; stored as &amp;lt; becomes &lt;
-- once, then < the second time). Only the values matching LIKE '%&%;%' are concerned; to list them before the upgrade,
-- run the WHERE clauses below in a SELECT.
UPDATE workflow_task_assign_user_information SET information_value = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(information_value, '&#39;', ''''), '&#x27;', ''''), '&#34;', '"'), '&quot;', '"'), '&#96;', '`'), '&#61;', '='), '&#64;', '@'), '&#43;', '+'), '&lt;', '<'), '&gt;', '>'), '&amp;', '&') WHERE information_value LIKE '%&%;%' AND information_key = 'INFORMATION';
