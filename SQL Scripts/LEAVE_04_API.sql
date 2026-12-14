create or replace package la_leave_api authid definer as
    c_business_time_zone constant varchar2(64) := 'Asia/Kolkata';

    function business_today return date;
    function current_person_id return number;
    function current_role return varchar2;
    function is_portal_user return boolean;

    function working_days(p_start_date date, p_end_date date) return number;

    function submit_request(
        p_leave_type_id number,
        p_start_date date,
        p_end_date date,
        p_reason varchar2
    ) return number;

    procedure decide_request(
        p_request_id number,
        p_action varchar2,
        p_note varchar2 default null
    );

    procedure cancel_request(p_request_id number, p_note varchar2 default null);
end la_leave_api;
/

create or replace package body la_leave_api as
    function business_today return date is
        l_today date;
    begin
        select trunc(cast((systimestamp at time zone (c_business_time_zone)) as date))
          into l_today
          from dual;
        return l_today;
    end business_today;

    function current_actor return la_people%rowtype is
        l_actor la_people%rowtype;
        l_missing_actor la_people%rowtype;
        l_username varchar2(4000);
    begin
        l_username := upper(trim(sys_context('APEX$SESSION', 'APP_USER', 4000)));
        if l_username is not null and apex_authentication.is_authenticated then
            select *
              into l_actor
              from la_people
             where username = l_username
               and active_yn = 'Y';
        end if;
        return l_actor;
    exception
        when no_data_found then
            return l_missing_actor;
    end current_actor;

    function current_person_id return number is
        l_actor la_people%rowtype := current_actor;
    begin
        return l_actor.person_id;
    end current_person_id;

    function current_role return varchar2 is
        l_actor la_people%rowtype := current_actor;
    begin
        return l_actor.role_code;
    end current_role;

    function is_portal_user return boolean is
    begin
        return current_person_id is not null;
    end is_portal_user;

    function require_actor return la_people%rowtype is
        l_actor la_people%rowtype := current_actor;
    begin
        if l_actor.person_id is null then
            raise_application_error(-20001, 'Sign in with an active leave portal account.');
        end if;
        return l_actor;
    end require_actor;

    function working_days(p_start_date date, p_end_date date) return number is
        l_start_date date := trunc(p_start_date);
        l_end_date date := trunc(p_end_date);
        l_days number;
    begin
        if l_start_date is null or l_end_date is null then
            raise_application_error(-20002, 'Enter a start date and an end date.');
        end if;
        if l_start_date < date '1900-01-01' or l_end_date < l_start_date then
            raise_application_error(-20002, 'Enter a valid date range with the end date on or after the start date.');
        end if;
        if trunc(l_start_date, 'YYYY') <> trunc(l_end_date, 'YYYY') then
            raise_application_error(-20002, 'Split requests that span two calendar years.');
        end if;

        select count(*)
          into l_days
          from (select l_start_date + level - 1 as work_date
                  from dual
               connect by level <= l_end_date - l_start_date + 1) calendar_days
         where calendar_days.work_date - trunc(calendar_days.work_date, 'IW') < 5
           and not exists (
                   select 1
                     from la_holidays holiday
                    where holiday.holiday_date = calendar_days.work_date
               );
        return l_days;
    end working_days;

    function checked_text(p_text varchar2, p_label varchar2, p_required boolean) return varchar2 is
        l_text varchar2(32767) := trim(p_text);
    begin
        if l_text is null or not regexp_like(l_text, '[^[:space:]]') then
            if p_required then
                raise_application_error(-20002, p_label || ' is required.');
            end if;
            return null;
        end if;
        if length(l_text) > 1000 then
            raise_application_error(-20002, p_label || ' must be 1,000 characters or fewer.');
        end if;
        return l_text;
    end checked_text;

    procedure lock_person(p_person_id number) is
        l_person_id number;
    begin
        select person_id
          into l_person_id
          from la_people
         where person_id = p_person_id
           for update;
    end lock_person;

    function refresh_actor(p_person_id number) return la_people%rowtype is
        l_actor la_people%rowtype := require_actor;
    begin
        if l_actor.person_id <> p_person_id then
            raise_application_error(-20001, 'Sign in again to continue with your active leave portal account.');
        end if;
        return l_actor;
    end refresh_actor;

    function assigned_approver(p_actor la_people%rowtype) return number is
        l_approver_id number;
        l_hr_available number;
    begin
        select max(person_id)
          into l_approver_id
          from la_people
         where person_id = p_actor.manager_id
           and person_id <> p_actor.person_id
           and role_code in ('MANAGER', 'HR_ADMIN')
           and active_yn = 'Y';
        if l_approver_id is not null then
            return l_approver_id;
        end if;

        select count(*)
          into l_hr_available
          from la_people
         where person_id <> p_actor.person_id
           and role_code = 'HR_ADMIN'
           and active_yn = 'Y'
           and rownum = 1;
        if l_hr_available = 0 then
            raise_application_error(-20007, 'An approver must be assigned before you can submit. Contact HR.');
        end if;
        return null;
    end assigned_approver;

    procedure append_event(
        p_request_id number,
        p_actor_id number,
        p_old_status varchar2,
        p_new_status varchar2,
        p_note varchar2,
        p_event_at timestamp with time zone
    ) is
    begin
        insert into la_request_events (request_id, actor_id, old_status, new_status, event_note, event_at)
        values (p_request_id, p_actor_id, p_old_status, p_new_status, p_note, p_event_at);
    end append_event;

    function submit_request(
        p_leave_type_id number,
        p_start_date date,
        p_end_date date,
        p_reason varchar2
    ) return number is
        l_actor la_people%rowtype;
        l_request_id number;
        l_approver_id number;
        l_start_date date := trunc(p_start_date);
        l_end_date date := trunc(p_end_date);
        l_leave_year number;
        l_current_year number;
        l_days number;
        l_type_count number;
        l_overlap_count number;
        l_reason la_requests.reason%type;
        l_submitted_at la_requests.submitted_at%type;
    begin
        savepoint la_submit_begin;
        l_actor := require_actor;
        l_reason := checked_text(p_reason, 'Reason', true);
        l_days := working_days(l_start_date, l_end_date);
        l_leave_year := extract(year from l_start_date);
        l_current_year := extract(year from business_today());

        if l_leave_year < l_current_year or l_leave_year > l_current_year + 1 then
            raise_application_error(-20002, 'Choose dates in the current or next calendar year.');
        end if;
        if l_days = 0 then
            raise_application_error(-20002, 'This date range has no working days.');
        end if;

        -- Serialize changes to the same employee before checking overlaps and balances.
        lock_person(l_actor.person_id);
        l_actor := refresh_actor(l_actor.person_id);

        select count(*)
          into l_type_count
          from la_leave_types
         where leave_type_id = p_leave_type_id
           and active_yn = 'Y';
        if l_type_count = 0 then
            raise_application_error(-20002, 'Choose an active leave type.');
        end if;

        select count(*)
          into l_overlap_count
          from la_requests
         where person_id = l_actor.person_id
           and status in ('PENDING', 'APPROVED')
           and start_date <= l_end_date
           and end_date >= l_start_date
           and rownum = 1;
        if l_overlap_count > 0 then
            raise_application_error(-20006, 'These dates overlap a pending or approved request.');
        end if;

        l_approver_id := assigned_approver(l_actor);

        update la_balances
           set pending_days = pending_days + l_days
         where person_id = l_actor.person_id
           and leave_type_id = p_leave_type_id
           and leave_year = l_leave_year
           and allowance_days - pending_days - used_days >= l_days;
        if sql%rowcount = 0 then
            raise_application_error(-20005, 'Your available balance for this type and year does not cover the request.');
        end if;

        l_submitted_at := systimestamp;
        insert into la_requests (
            person_id, leave_type_id, approver_id, start_date, end_date,
            requested_days, reason, status, submitted_at
        ) values (
            l_actor.person_id, p_leave_type_id, l_approver_id, l_start_date, l_end_date,
            l_days, l_reason, 'PENDING', l_submitted_at
        ) returning request_id into l_request_id;

        append_event(l_request_id, l_actor.person_id, null, 'PENDING', null, l_submitted_at);
        return l_request_id;
    exception
        when others then
            rollback to la_submit_begin;
            raise;
    end submit_request;

    procedure assert_request_scope(
        p_request la_requests%rowtype,
        p_actor la_people%rowtype,
        p_cancel boolean
    ) is
    begin
        if p_cancel then
            if p_request.person_id = p_actor.person_id then
                return;
            end if;
        elsif p_request.person_id <> p_actor.person_id
            and (p_actor.role_code = 'HR_ADMIN'
                or (p_actor.role_code = 'MANAGER' and p_request.approver_id = p_actor.person_id)) then
            return;
        end if;
        raise_application_error(-20003, 'The requested record is unavailable to your account.');
    end assert_request_scope;

    function request_for_update(
        p_request_id number,
        p_actor la_people%rowtype,
        p_cancel boolean
    ) return la_requests%rowtype is
        l_request la_requests%rowtype;
        l_actor la_people%rowtype;
    begin
        select *
          into l_request
          from la_requests
         where request_id = p_request_id;
        assert_request_scope(l_request, p_actor, p_cancel);

        lock_person(l_request.person_id);

        select *
          into l_request
          from la_requests
         where request_id = p_request_id
           for update;
        l_actor := refresh_actor(p_actor.person_id);
        assert_request_scope(l_request, l_actor, p_cancel);

        if l_request.status <> 'PENDING' then
            raise_application_error(-20004, 'This request has already been resolved. Refresh to see its current status.');
        end if;
        return l_request;
    exception
        when no_data_found then
            raise_application_error(-20003, 'The requested record is unavailable to your account.');
    end request_for_update;

    procedure resolve_request(
        p_request la_requests%rowtype,
        p_actor_id number,
        p_status varchar2,
        p_note varchar2
    ) is
        l_leave_year number := extract(year from p_request.start_date);
        l_resolved_at la_requests.resolved_at%type := systimestamp;
    begin
        update la_balances
           set pending_days = pending_days - p_request.requested_days,
               used_days = used_days + case when p_status = 'APPROVED' then p_request.requested_days else 0 end
         where person_id = p_request.person_id
           and leave_type_id = p_request.leave_type_id
           and leave_year = l_leave_year
           and pending_days >= p_request.requested_days;
        if sql%rowcount = 0 then
            raise_application_error(-20008, 'The balance for this pending request needs review. Contact HR.');
        end if;

        update la_requests
           set status = p_status,
               resolved_at = l_resolved_at,
               resolved_by = p_actor_id,
               resolution_note = p_note
         where request_id = p_request.request_id;

        append_event(p_request.request_id, p_actor_id, 'PENDING', p_status, p_note, l_resolved_at);
    end resolve_request;

    procedure decide_request(
        p_request_id number,
        p_action varchar2,
        p_note varchar2 default null
    ) is
        l_actor la_people%rowtype;
        l_request la_requests%rowtype;
        l_action varchar2(32767) := upper(trim(p_action));
        l_status la_requests.status%type;
        l_note la_requests.resolution_note%type;
    begin
        savepoint la_decide_begin;
        l_actor := require_actor;
        if l_action = 'APPROVE' then
            l_status := 'APPROVED';
            l_note := checked_text(p_note, 'Comment', false);
        elsif l_action = 'REJECT' then
            l_status := 'REJECTED';
            l_note := checked_text(p_note, 'Rejection reason', true);
        else
            raise_application_error(-20002, 'Choose approve or reject.');
        end if;

        l_request := request_for_update(p_request_id, l_actor, false);
        resolve_request(l_request, l_actor.person_id, l_status, l_note);
    exception
        when others then
            rollback to la_decide_begin;
            raise;
    end decide_request;

    procedure cancel_request(p_request_id number, p_note varchar2 default null) is
        l_actor la_people%rowtype;
        l_request la_requests%rowtype;
        l_note la_requests.resolution_note%type;
    begin
        savepoint la_cancel_begin;
        l_actor := require_actor;
        l_note := checked_text(p_note, 'Comment', false);
        l_request := request_for_update(p_request_id, l_actor, true);
        resolve_request(l_request, l_actor.person_id, 'CANCELLED', l_note);
    exception
        when others then
            rollback to la_cancel_begin;
            raise;
    end cancel_request;
end la_leave_api;
/
