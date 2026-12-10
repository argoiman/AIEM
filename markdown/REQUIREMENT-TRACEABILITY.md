# Requirement Traceability Matrix

  -------------------------------------------------------------------------------
  Product capability Backend domain    Main entities        Critical control
  ------------------ ----------------- -------------------- ---------------------
  Login and Project  Auth, Projects    users, sessions,     Token + membership
  Switcher                             projects,            
                                       project_members      

  Template/custom    Projects,         templates,           Project Leader
  divisions          Divisions         divisions,           permission
                                       division_modules     

  Hierarchical       Invitations       invitations,         Hashed single-use
  invitation                           project_members      token

  Task and checklist Tasks             tasks, assignments,  Division scope
                                       checklist_items      

  Meeting to         Meetings, AI      meeting_records,     Consent + Secretary
  minutes/tasks                        transcripts,         review
                                       minutes,             
                                       action_items         

  Document           Documents         document_requests,   Approval state
  request/approval                     documents, approvals machine

  Blueprint to       Blueprint,        blueprint_layouts,   Production
  Logistics          Logistics         elements,            confirmation +
                                       logistics_items      idempotent sync

  RAB and            Finance           budgets,             Treasurer
  reimbursement                        budget_items,        verification +
                                       transactions,        transactions
                                       reimbursements       

  Rundown and F1     Rundown           sessions, readiness, Server time + Koorlap
  delta                                responsibilities     permission

  Pubdok tracker     Pubdok            requests, shot_list, Pubdok review
                                       publications         

  P3K basic planning Medical           supplies,            Medis review;
                                       stock_movements      non-clinical

  Incident and rules Security          rules,               Restricted access
                                       incident_reports     

  Communication      Chat              rooms, members,      Room membership
  rooms                                messages             

  AI contextual      AI Gateway        ai_jobs,             Project-scoped
  assistant                            ai_runs/audit        context

  Closing            Exports, Projects exports, documents,  Permission-filtered
  report/archive                       audit_logs           export
  -------------------------------------------------------------------------------

## Non-negotiable cross-cutting controls

-   All project resources are scoped to a project.
-   Permission is checked on server for REST, AI, file, export, and
    WebSocket paths.
-   Financial values and operational calculations are deterministic.
-   Long-running work is asynchronous and bounded.
-   AI output is draft until reviewed.
-   MySQL is the persisted source of truth.
-   Cache and realtime channels never replace database authorization.
