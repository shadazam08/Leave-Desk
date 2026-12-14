# APEX application

## Step 1 — Blank APEX application banaiye

  1. Apne **Oracle APEX Workspace** mein login kijiye.
  2. **App Builder → Create → New Application** par click kijiye. Agar **Use Create App Wizard** dikhe, us par click kijiye.
  3. **Name** mein `Leave Desk` likhiye.
  4. **Pages** list mein `Home` already hai to use rakhiye. Agar Home nahi hai, **Add Page → Blank** select karke naam `Home` rakhiye.
  5. **Create Application** click kijiye.
  
  **Result:** App Builder mein `Leave Desk` application aur uska `Home` page dikhega. Isi page par hum baad mein apna **custom HTML aur CSS** lagayenge.
  
  ---

## Step 2 — Employee aur Manager ki table banaiye

  Is table mein har user ka APEX login username, role aur reporting manager store hoga.

  1. Upar menu se **SQL Workshop → SQL Scripts** kholiye.
  2. **Create** click kijiye.
  3. **Script Name** mein `LEAVE_01_PEOPLE` likhiye.
  4. Neeche bade **Script Editor** mein ye **poora code** paste kijiye.

  ```bash
  create table la_people (
      person_id     number generated always as identity,
      username      varchar2(255 char) not null,
      display_name  varchar2(150 char) not null,
      role_code     varchar2(12 char) default 'EMPLOYEE' not null,
      manager_id    number,
      active_yn     varchar2(1 char) default 'Y' not null,
  
      constraint la_people_pk primary key (person_id),
      constraint la_people_username_uk unique (username),
      constraint la_people_username_ck check (
          trim(username) is not null
          and username = upper(trim(username))
      ),
      constraint la_people_display_ck check (trim(display_name) is not null),
      constraint la_people_role_ck check (
          role_code in ('EMPLOYEE', 'MANAGER', 'HR_ADMIN')
      ),
      constraint la_people_active_ck check (active_yn in ('Y', 'N')),
      constraint la_people_manager_fk
          foreign key (manager_id) references la_people (person_id),
      constraint la_people_manager_ck check (manager_id <> person_id)
  );
  
  create index la_people_manager_ix on la_people (manager_id);
  ```

  5. **Create** ya **Save** click kijiye
  6. Script list mein `LEAVE_01_PEOPLE` ke saamne **Run** click kijiye. Agli screen par **Run Now** click kijiye.
  7. **View Results** kholiye. Table aur index dono **successfully created** dikhne chahiye.

  ---

## Step 3 — Leave types, holidays aur balances ki tables banaiye

  1. Isi screen ke **top-left** mein **← SQL Scripts** par click kijiye.
  2. **SQL Scripts** list mein **Create** click kijiye.
  3. **Script Name** mein `LEAVE_02_SETUP` likhiye.
  4. **Script Editor** mein neeche ka **poora code** paste kijiye.

  ```bash
  create table la_leave_types (
      leave_type_id number generated always as identity,
      type_code     varchar2(30 char) not null,
      type_name     varchar2(80 char) not null,
      active_yn     varchar2(1 char) default 'Y' not null,
  
      constraint la_leave_types_pk primary key (leave_type_id),
      constraint la_leave_types_code_uk unique (type_code),
      constraint la_leave_types_code_ck check (
          trim(type_code) is not null
          and type_code = upper(trim(type_code))
      ),
      constraint la_leave_types_name_ck check (trim(type_name) is not null),
      constraint la_leave_types_active_ck check (active_yn in ('Y', 'N'))
  );
  
  create table la_holidays (
      holiday_date date not null,
      holiday_name varchar2(120 char) not null,
  
      constraint la_holidays_pk primary key (holiday_date),
      constraint la_holidays_day_ck check (holiday_date = trunc(holiday_date)),
      constraint la_holidays_name_ck check (trim(holiday_name) is not null)
  );
  
  create table la_balances (
      person_id      number not null,
      leave_type_id  number not null,
      leave_year     number(4, 0) not null,
      allowance_days number(3, 0) not null,
      pending_days   number(3, 0) default 0 not null,
      used_days      number(3, 0) default 0 not null,
  
      constraint la_balances_pk
          primary key (person_id, leave_type_id, leave_year),
      constraint la_balances_person_fk
          foreign key (person_id) references la_people (person_id),
      constraint la_balances_type_fk
          foreign key (leave_type_id) references la_leave_types (leave_type_id),
      constraint la_balances_year_ck check (leave_year between 1900 and 9999),
      constraint la_balances_days_ck check (
          allowance_days between 0 and 366
          and pending_days >= 0
          and used_days >= 0
          and pending_days + used_days <= allowance_days
      )
  );
  
  create index la_balances_type_ix on la_balances (leave_type_id);
  ```

  5. **Create** ya **Save** click kijiye.
  6. Script list mein `LEAVE_02_SETUP` ke saamne **Run → Run Now → View** Results par jaiye.
  **Expected result**: `4 Statements Processed`, `4 Successful`, `0 With Errors`.

  ---

## Step 4 — Leave requests aur approval history ki tables banaiye

  1. Isi screen ke **top-left** mein **← SQL Scripts** par click kijiye.
  2. **SQL Scripts** list mein **Create** click kijiye.
  3. **Script Name** mein `LEAVE_03_REQUESTS` likhiye.
  4. **Script Editor** mein neeche ka **poora code** paste kijiye.

  ```bash
  create table la_requests (
      request_id       number generated always as identity,
      person_id        number not null,
      leave_type_id    number not null,
      approver_id      number,
      start_date       date not null,
      end_date         date not null,
      requested_days   number(3, 0) not null,
      reason           varchar2(1000 char) not null,
      status           varchar2(10 char) default 'PENDING' not null,
      submitted_at     timestamp with time zone default systimestamp not null,
      resolved_at      timestamp with time zone,
      resolved_by      number,
      resolution_note  varchar2(1000 char),
  
      constraint la_requests_pk primary key (request_id),
      constraint la_requests_person_fk
          foreign key (person_id) references la_people (person_id),
      constraint la_requests_type_fk
          foreign key (leave_type_id) references la_leave_types (leave_type_id),
      constraint la_requests_approver_fk
          foreign key (approver_id) references la_people (person_id),
      constraint la_requests_resolver_fk
          foreign key (resolved_by) references la_people (person_id),
      constraint la_requests_approver_ck check (approver_id <> person_id),
      constraint la_requests_dates_ck check (
          start_date >= date '1900-01-01'
          and start_date = trunc(start_date)
          and end_date = trunc(end_date)
          and end_date >= start_date
          and trunc(start_date, 'YYYY') = trunc(end_date, 'YYYY')
      ),
      constraint la_requests_days_ck check (
          requested_days between 1 and 366
          and requested_days <= end_date - start_date + 1
      ),
      constraint la_requests_reason_ck check (trim(reason) is not null),
      constraint la_requests_status_ck check (
          status in ('PENDING', 'APPROVED', 'REJECTED', 'CANCELLED')
      ),
      constraint la_requests_resolved_ck check (
          (status = 'PENDING'
              and resolved_at is null
              and resolved_by is null
              and resolution_note is null)
          or (status <> 'PENDING'
              and resolved_at is not null
              and resolved_by is not null)
      ),
      constraint la_requests_rejection_ck check (
          status <> 'REJECTED' or trim(resolution_note) is not null
      )
  );
  
  create index la_requests_overlap_ix
      on la_requests (person_id, status, start_date, end_date);
  
  create index la_requests_person_ix
      on la_requests (person_id, request_id);
  
  create index la_requests_approver_ix
      on la_requests (approver_id, status, request_id);
  
  create index la_requests_queue_ix
      on la_requests (status, request_id);
  
  create index la_requests_type_ix
      on la_requests (leave_type_id);
  
  create index la_requests_resolver_ix
      on la_requests (resolved_by);
  
  create table la_request_events (
      event_id    number generated always as identity,
      request_id  number not null,
      actor_id    number not null,
      old_status  varchar2(10 char),
      new_status  varchar2(10 char) not null,
      event_note  varchar2(1000 char),
      event_at    timestamp with time zone default systimestamp not null,
  
      constraint la_request_events_pk primary key (event_id),
      constraint la_request_events_status_uk unique (request_id, new_status),
      constraint la_request_events_request_fk
          foreign key (request_id) references la_requests (request_id),
      constraint la_request_events_actor_fk
          foreign key (actor_id) references la_people (person_id),
      constraint la_request_events_status_ck check (
          (old_status is null and new_status = 'PENDING')
          or (old_status is not null
              and old_status = 'PENDING'
              and new_status in ('APPROVED', 'REJECTED', 'CANCELLED'))
      )
  );
  
  create index la_request_events_actor_ix
      on la_request_events (actor_id);
  ```

  5. **Create** ya **Save** click kijiye.
  6. `LEAVE_03_REQUESTS` ke saamne **Run → Run Now → View** Results par jaiye.
  **Expected result**: `9 Statements Processed`, `9 Successful`, `0 With Errors`.

  ---

## Step 5 — Leave workflow ka PL/SQL package banaiye

  Yeh package weekdays aur holidays dekhkar working days count karega, overlapping requests aur insufficient balance check karega, aur approve, reject ya cancel hone par balance ke saath audit history bhi update karega.

  1. Isi screen ke **top-left** mein **← SQL Scripts** par click kijiye.
  2. **Create** click kijiye.
  3. **Script Name** mein `LEAVE_04_API` likhiye.
  4. **Script Editor** mein neeche ka **poora block ek saath** paste kijiye. Dono `/` apni alag lines par rakhiye. Pehla package specification ko aur doosra package body ko end karta hai.

  ```bash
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
  ```

  5. **Create** ya **Save** click kijiye.
  6. `LEAVE_04_API` ke saamne **Run → Run Now → View** Results par jaiye. Is script mein 2 statements hain.
  7. Ab **SQL Workshop → SQL Commands** kholiye. Ye query paste karke Run kijiye.

  ```bash
  select object_type, status
    from user_objects
    where object_name = 'LA_LEAVE_API'
        and object_type in ('PACKAGE', 'PACKAGE BODY')
    order by object_type;
  ```

  **Expected result**: `PACKAGE` aur `PACKAGE BODY` dono ke saamne `VALID` hona chahiye.

  ```bash
    select type, line, position, text
    from user_errors
    where name = 'LA_LEAVE_API'
        and attribute = 'ERROR'
    order by type, sequence;
  ```

  ---

## Step 6 — Custom page ko database se connect karne wala package banaiye

  1. Isi screen ke **top-left** mein **← SQL Scripts** par click kijiye.
  2. **Create** click kijiye.
  3. **Script Name** mein `LEAVE_05_APEX_ENDPOINT` likhiye.
  4. **Script Editor** mein neeche ka **poora code** paste kijiye. Dono `/` apni alag lines par rakhiye.

  ```bash
  create or replace package la_apex_endpoint authid definer as
      procedure handle_request;
  end la_apex_endpoint;
  /
  
  create or replace package body la_apex_endpoint as
      c_page_size constant pls_integer := 20;
  
      function parse_id(p_value varchar2) return number is
      begin
          if p_value is null or not regexp_like(p_value, '^[0-9]{1,15}$', 'c') then
              raise_application_error(-20020, 'The selected record is invalid.');
          end if;
          return to_number(p_value, '999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''');
      end parse_id;
  
      function parse_date(p_value varchar2) return date is
          l_date date;
      begin
          if p_value is null or not regexp_like(p_value, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$', 'c') then
              raise_application_error(-20020, 'Select a valid start and end date.');
          end if;
  
          l_date := to_date(p_value default null on conversion error, 'FXYYYY-MM-DD');
          if l_date is null then
              raise_application_error(-20020, 'Select a valid start and end date.');
          end if;
  
          return l_date;
      end parse_date;
  
      procedure write_requests(
          p_array_name varchar2,
          p_has_more_name varchar2,
          p_kind varchar2,
          p_person_id number,
          p_role varchar2,
          p_before_id number
      ) is
          l_count pls_integer := 0;
          l_zone  varchar2(64) := la_leave_api.c_business_time_zone;
      begin
          apex_json.open_array(p_array_name);
          for r in (
              select q.request_id, employee.display_name employee_name, t.type_name,
                    approver.display_name approver_name, q.start_date, q.end_date,
                    q.requested_days, q.status, q.reason,
                    to_char((q.submitted_at at time zone (l_zone)), 'YYYY-MM-DD') submitted_day,
                    to_char((q.resolved_at at time zone (l_zone)), 'YYYY-MM-DD') resolved_day,
                    q.resolution_note
                from la_requests q
                join la_people employee on employee.person_id = q.person_id
                join la_leave_types t on t.leave_type_id = q.leave_type_id
                left join la_people approver on approver.person_id = q.approver_id
               where (p_before_id = 0 or q.request_id < p_before_id)
                 and ((p_kind = 'requests' and q.person_id = p_person_id)
                      or (p_kind = 'team' and q.status = 'PENDING'
                          and q.person_id <> p_person_id
                          and (p_role = 'HR_ADMIN'
                               or (p_role = 'MANAGER' and q.approver_id = p_person_id))))
               order by q.request_id desc
               fetch first 21 rows only
          ) loop
              l_count := l_count + 1;
              exit when l_count > c_page_size;
  
              apex_json.open_object;
              apex_json.write('id', r.request_id);
              apex_json.write('type', r.type_name);
              apex_json.write('startDate', to_char(r.start_date, 'YYYY-MM-DD'));
              apex_json.write('endDate', to_char(r.end_date, 'YYYY-MM-DD'));
              apex_json.write('days', r.requested_days);
              apex_json.write('status', r.status);
              apex_json.write('reason', r.reason);
              apex_json.write('submittedAt', r.submitted_day);
              apex_json.write('resolvedAt', r.resolved_day);
              apex_json.write('resolutionNote', r.resolution_note);
  
              if p_kind = 'team' then
                  apex_json.write('employee', r.employee_name);
              else
                  apex_json.write('approver', coalesce(r.approver_name, 'HR team'));
              end if;
  
              apex_json.close_object;
          end loop;
          apex_json.close_array;
          apex_json.write(p_has_more_name, l_count > c_page_size);
      end write_requests;
  
      procedure write_dashboard(p_person_id number, p_name varchar2, p_role varchar2) is
          l_today date := la_leave_api.business_today;
          l_year  number := extract(year from l_today);
      begin
          apex_json.open_object('currentUser');
          apex_json.write('name', p_name);
          apex_json.write('role', p_role);
          apex_json.close_object;
          apex_json.write('today', to_char(l_today, 'YYYY-MM-DD'));
          apex_json.write('year', l_year);
  
          apex_json.open_array('leaveTypes');
          for r in (
              select leave_type_id, type_name
                from la_leave_types
               where active_yn = 'Y'
               order by type_name, leave_type_id
          ) loop
              apex_json.open_object;
              apex_json.write('id', r.leave_type_id);
              apex_json.write('name', r.type_name);
              apex_json.close_object;
          end loop;
          apex_json.close_array;
  
          apex_json.open_array('balances');
          for r in (
              select t.leave_type_id, t.type_name, b.leave_year, b.allowance_days,
                     b.pending_days, b.used_days
                from la_balances b
                join la_leave_types t on t.leave_type_id = b.leave_type_id
               where b.person_id = p_person_id and b.leave_year in (l_year, l_year + 1)
               order by b.leave_year, t.type_name, t.leave_type_id
          ) loop
              apex_json.open_object;
              apex_json.write('id', r.leave_type_id);
              apex_json.write('name', r.type_name);
              apex_json.write('year', r.leave_year);
              apex_json.write('allowance', r.allowance_days);
              apex_json.write('pending', r.pending_days);
              apex_json.write('used', r.used_days);
              apex_json.write('available', r.allowance_days - r.pending_days - r.used_days);
              apex_json.close_object;
          end loop;
          apex_json.close_array;
  
          write_requests('requests', 'requestsHasMore', 'requests', p_person_id, p_role, 0);
          write_requests('team', 'teamHasMore', 'team', p_person_id, p_role, 0);
      end write_dashboard;
  
      procedure prepare_response is
          l_action    varchar2(32767) := lower(trim(apex_application.g_x01));
          l_kind      varchar2(32767) := lower(trim(apex_application.g_x02));
          l_person_id la_people.person_id%type;
          l_name      la_people.display_name%type;
          l_role      la_people.role_code%type;
          l_id        la_requests.request_id%type;
          l_code      integer;
          l_message   varchar2(4000);
          l_output    boolean := false;
      begin
          savepoint la_apex_callback;
          l_person_id := la_leave_api.current_person_id;
  
          select display_name, role_code
            into l_name, l_role
            from la_people
           where person_id = l_person_id and active_yn = 'Y';
  
          apex_json.initialize_clob_output(p_indent => 0);
          l_output := true;
          apex_json.open_object;
          apex_json.write('ok', true);
  
          case l_action
              when 'dashboard' then
                  write_dashboard(l_person_id, l_name, l_role);
  
              when 'list' then
                  if l_kind is null or l_kind not in ('requests', 'team') then
                      raise_application_error(-20020, 'Select a valid list.');
                  end if;
                  if l_kind = 'team' and l_role not in ('MANAGER', 'HR_ADMIN') then
                      raise_application_error(-20020, 'You do not have access to the approval queue.');
                  end if;
                  write_requests('items', 'hasMore', l_kind, l_person_id, l_role,
                                 parse_id(nvl(apex_application.g_x03, '0')));
  
              when 'days' then
                  apex_json.write('days', la_leave_api.working_days(
                      parse_date(apex_application.g_x03),
                      parse_date(apex_application.g_x04)
                  ));
  
              when 'submit' then
                  l_id := la_leave_api.submit_request(
                      parse_id(apex_application.g_x02),
                      parse_date(apex_application.g_x03),
                      parse_date(apex_application.g_x04),
                      apex_application.g_x05
                  );
                  apex_json.write('id', l_id);
  
              when 'decide' then
                  la_leave_api.decide_request(
                      parse_id(apex_application.g_x02),
                      apex_application.g_x03,
                      apex_application.g_x04
                  );
  
              when 'cancel' then
                  la_leave_api.cancel_request(
                      parse_id(apex_application.g_x02),
                      apex_application.g_x03
                  );
  
              else
                  raise_application_error(-20020, 'This action is unavailable.');
          end case;
  
          apex_json.close_object;
          if l_action in ('submit', 'decide', 'cancel') then
              commit;
          end if;
      exception
          when others then
              l_code := sqlcode;
              if l_code between -20008 and -20001 or l_code = -20020 then
                  l_message := substr(sqlerrm, 12);
              else
                  l_message := 'This action could not be completed. Please refresh and try again.';
                  apex_debug.error('Leave callback failed. Code=%s Backtrace=%s',
                      to_char(l_code), dbms_utility.format_error_backtrace);
              end if;
  
              rollback to la_apex_callback;
              if l_output then
                  apex_json.free_output;
              end if;
  
              apex_json.initialize_clob_output(p_indent => 0);
              apex_json.open_object;
              apex_json.write('ok', false);
              apex_json.write('message', l_message);
              apex_json.close_object;
      end prepare_response;
  
      procedure handle_request is
      begin
          prepare_response;
          apex_util.prn(p_clob => apex_json.get_clob_output, p_escape => false);
          apex_json.free_output;
      end handle_request;
  end la_apex_endpoint;
  /
  ```

  5. **Create** ya **Save** click kijiye.
  6. `LEAVE_05_APEX_ENDPOINT` ke saamne **Run → Run Now → View** Results par jaiye. Expected result **2 Successful, 0 With Errors** hai.
  7. **SQL Workshop → SQL Commands** mein ye query run kijiye.

  ```bash
    select object_type, status
    from user_objects
    where object_name = 'LA_APEX_ENDPOINT'
        and object_type in ('PACKAGE', 'PACKAGE BODY')
    order by object_type;
  ```

  **Expected result**: `PACKAGE` aur `PACKAGE BODY` dono ke saamne `VALID` hona chahiye.

  ```bash
    select type, line, position, text
    from user_errors
    where name = 'LA_APEX_ENDPOINT'
        and attribute = 'ERROR'
    order by type, sequence;
  ```

  ---

## Step 7A — Leave Desk ka access rule banaiye

  1. Shared Components → Security → Authorization Schemes kholiye.
  2. Create → From Scratch → Next par click kijiye.
  3. Name mein Leave Portal User likhiye.
  4. Scheme Type mein PL/SQL Function Returning Boolean select kijiye.
  5. PL/SQL Function Body mein ye code paste kijiye.

  ```bash
    begin
      return la_leave_api.is_portal_user;
    end;
  ```

  6.  Error message field mein `Contact HR to activate your Leave Desk profile`. likhiye.
  7.  **Validate Authorization Scheme** mein **Always (No Caching)** select kijiye aur **Create Authorization Scheme** click kijiye. Is rule se APEX har baar signed-in user ka active Leave Desk profile check karega.

---

## Step 7B — Rule ko Home page par lagaiye

  1. **App Builder → Leave Desk → Home page** kholiye. Isse Page Designer khulega.
  2. **Left-side** Rendering tree mein sabse upar Page 1: Home select kijiye. Agar Home ka page number alag hai, usi Home page ka top node select kijiye.
  3. Right-side Security group mein ye settings rakhiye.
  
  | Field | Value |
  | --- | --- |
  | Authentication | **Page Requires Authentication** |
  | Authorization Scheme | **Leave Portal User** |

  4.  Top-right Save click kijiye.

---

## Step 7C — LEAVE_API Ajax Callback banaiye

  1. Usi **Page Designer** mein left-side **Processing tab** select kijiye.
  2. **Ajax Callback** node par right-click karke **Create Process** kijiye.
  3. Naye process ko select karke right-side properties mein ye values set kijiye.

  | Property | Value |
  | --- | --- |
  | Identification → Name | `LEAVE_API` |
  | Identification → Type | **Execute Code** |
  | Execution → Point | **Ajax Callback** |
  | Source → Location | **Local Database** |
  | Source → Language | **PL/SQL** |
  | Security → Authorization Scheme | **Leave Portal User** |

  4.  **Source → PL/SQL Code** editor mein sirf ye block paste kijiye.

  ```bash
    begin
      la_apex_endpoint.handle_request;
    end;
  ```

  5.  **Save** click kijiye. Left tree mein **Processing → Ajax Callback → LEAVE_API** dikhna chahiye.

## Step 8 — Home page par custom HTML lagaiye

### 8A. Page aur region set kijiye

  1. Isi **Page Designer** ke **top-left** mein pehla icon **Rendering** click kijiye. Abhi aap teesre icon **Processing** par hain.
  2. Left tree mein sabse upar **Page 1: Home** select kijiye. Right pane mein **Appearance → Page Template** kholiye. Agar **Blank** option hai, use select kijiye. Agar list mein Blank nahi hai, **Minimal (No Navigation)** select kijiye. Dashboard ka layout neeche wale custom HTML aur agle step ke CSS se aayega. apex
  3. Left **Rendering** tree mein use select kijiye. Agar iska **Type** `Static Content` hai aur ismein sirf starter content hai, isi region ko use kijiye. Zarurat pade to Content Body par right-click karke **Create Region** kijiye.
  4. Region select karke right pane mein ye values set kijiye.
  
  | Property | Value |
| --- | --- |
| Identification → Title | `Leave Portal` |
| Identification → Type | **Static Content** |
| Layout → Position ya Slot | **Content Body** |
| Appearance → Template | **Blank with Attributes** |
| Advanced → Static ID | `leave-portal-region` |

### 8B. HTML paste kijiye

Isi Leave Portal region ko selected rakhiye. Right pane mein Source → HTML Code kholiye aur editor ka content neeche ke poore block se replace kijiye.

```bash
<div class="leave-app" data-leave-app>
  <aside class="leave-sidebar" aria-label="Leave workspace">
    <div class="leave-brand">
      <span class="leave-brand-icon">
        <svg class="leave-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="18" height="16" rx="3"/><path d="M16 3v4M8 3v4M3 10h18m-12 5 2 2 4-4"/></svg>
      </span>
      <span class="leave-brand-text">Leave Desk</span>
    </div>

    <nav class="leave-nav" aria-label="Leave navigation">
      <button type="button" class="leave-nav-link" data-view="overview" aria-current="page">
        <svg class="leave-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/></svg>
        <span class="leave-nav-label">Overview</span>
      </button>
      <button type="button" class="leave-nav-link" data-view="requests">
        <svg class="leave-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M14 3H6a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V9zm0 0v6h6M8 13h8m-8 4h5"/></svg>
        <span class="leave-nav-label">My requests</span>
      </button>
      <button type="button" class="leave-nav-link" data-view="approvals" data-team-only hidden>
        <svg class="leave-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2m20 0v-2a4 4 0 0 0-3-3.9M16 3.1a4 4 0 0 1 0 7.8"/><circle cx="9" cy="7" r="4"/></svg>
        <span class="leave-nav-label">Team approvals</span>
        <span class="leave-nav-count" data-team-count hidden aria-label="Pending requests"></span>
      </button>
      <button type="button" class="leave-nav-link" data-view="balances">
        <svg class="leave-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 10V7a2 2 0 0 0-2-2H6a3 3 0 0 0 0 6h15m0 0 1 1v6l-1 1H6a3 3 0 0 1-3-3V8m15 7h.1"/></svg>
        <span class="leave-nav-label">My balances</span>
      </button>
    </nav>

    <div class="leave-sidebar-footer" data-sidebar-user hidden>
      <span class="leave-avatar" data-avatar aria-hidden="true"></span>
      <span class="leave-user-meta">
        <strong data-user-name></strong>
        <span data-user-role></span>
      </span>
    </div>
    <a class="leave-logout" href="&LOGOUT_URL." data-logout hidden>
      <svg class="leave-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M10 17l5-5-5-5m5 5H3m11-8h5a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-5"/></svg>
      <span>Sign out</span>
    </a>
  </aside>

  <div class="leave-main">
    <header class="leave-topbar">
      <div class="leave-breadcrumb" aria-label="Current section">
        <span>Leave Desk</span>
        <svg class="leave-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m9 6 6 6-6 6"/></svg>
        <strong data-breadcrumb>Overview</strong>
      </div>
      <div class="leave-topbar-profile">
        <span class="leave-demo-label" data-demo-label hidden>Demo data</span>
        <span class="leave-today" data-today></span>
      </div>
    </header>

    <div class="leave-content">
      <p class="leave-notification" data-notification role="status" hidden></p>
      <div class="leave-alert" data-load-error hidden>
        <p role="alert" data-load-error-message></p>
        <button type="button" class="leave-button leave-button-secondary" data-retry>Try again</button>
      </div>
      <p class="leave-loading" data-loading role="status">Loading leave information…</p>

      <section class="leave-view" data-section="overview" aria-labelledby="leave-overview-title">
        <div class="leave-intro">
          <div>
            <h1 id="leave-overview-title" class="leave-intro-heading" tabindex="-1">Leave overview</h1>
            <p class="leave-intro-text">Check your time off balance and track your leave requests.</p>
          </div>
          <button type="button" class="leave-button leave-button-primary" data-new-request disabled>
            <svg class="leave-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M12 5v14M5 12h14"/></svg>
            Request leave
          </button>
        </div>

        <section class="leave-balance-section" aria-labelledby="leave-overview-balance-title">
          <div class="leave-section-header">
            <div>
              <h2 id="leave-overview-balance-title">Leave balances</h2>
              <p data-balance-year></p>
            </div>
            <button type="button" class="leave-button leave-button-quiet" data-view="balances">View balances <span aria-hidden="true">→</span></button>
          </div>
          <div class="leave-balance-grid" data-overview-balances></div>
        </section>

        <section class="leave-panel" aria-labelledby="leave-recent-title">
          <div class="leave-panel-header">
            <div>
              <h2 id="leave-recent-title">Recent requests</h2>
              <p>Track the status of the leave you’ve requested.</p>
            </div>
            <button type="button" class="leave-button leave-button-secondary" data-view="requests">View all requests <span aria-hidden="true">→</span></button>
          </div>
          <div class="leave-table-wrap" tabindex="0" role="region" aria-label="Recent requests table">
            <table class="leave-table">
              <thead><tr><th scope="col">Leave type</th><th scope="col">Dates</th><th scope="col">Days</th><th scope="col">Status</th><th scope="col"><span class="leave-sr-only">Actions</span></th></tr></thead>
              <tbody data-recent-rows></tbody>
            </table>
          </div>
          <p class="leave-empty" data-recent-empty hidden>You haven’t submitted any leave requests.</p>
        </section>
      </section>

      <section class="leave-view" data-section="requests" aria-labelledby="leave-requests-title" hidden>
        <div class="leave-page-header">
          <div>
            <h1 id="leave-requests-title" tabindex="-1">My requests</h1>
            <p>Review your requests, check their status, and cancel pending leave.</p>
          </div>
          <button type="button" class="leave-button leave-button-primary" data-new-request disabled>
            <svg class="leave-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M12 5v14M5 12h14"/></svg>
            Request leave
          </button>
        </div>
        <div class="leave-panel">
          <div class="leave-panel-header">
            <h2>Request history</h2>
          </div>
          <div class="leave-table-wrap" tabindex="0" role="region" aria-label="Request history table">
            <table class="leave-table">
              <thead><tr><th scope="col">Leave type</th><th scope="col">Dates</th><th scope="col">Days</th><th scope="col">Status</th><th scope="col"><span class="leave-sr-only">Actions</span></th></tr></thead>
              <tbody data-request-rows></tbody>
            </table>
          </div>
          <p class="leave-empty" data-request-empty hidden>You haven’t submitted any leave requests.</p>
          <div class="leave-pagination">
            <button type="button" class="leave-button leave-button-secondary" data-more="requests" hidden>Load more requests</button>
          </div>
        </div>
      </section>

      <section class="leave-view" data-section="approvals" aria-labelledby="leave-approvals-title" hidden>
        <div class="leave-page-header">
          <div>
            <h1 id="leave-approvals-title" tabindex="-1">Team approvals</h1>
            <p>Review staff leave dates and decide pending requests.</p>
          </div>
        </div>
        <div class="leave-panel">
          <div class="leave-panel-header">
            <h2>Approval queue</h2>
          </div>
          <div class="leave-table-wrap" tabindex="0" role="region" aria-label="Team approval table">
            <table class="leave-table">
              <thead><tr><th scope="col">Employee</th><th scope="col">Leave type</th><th scope="col">Dates</th><th scope="col">Days</th><th scope="col">Status</th><th scope="col"><span class="leave-sr-only">Actions</span></th></tr></thead>
              <tbody data-team-rows></tbody>
            </table>
          </div>
          <p class="leave-empty" data-team-empty hidden>No leave requests are waiting for review.</p>
          <div class="leave-pagination">
            <button type="button" class="leave-button leave-button-secondary" data-more="team" hidden>Load more approvals</button>
          </div>
        </div>
      </section>

      <section class="leave-view" data-section="balances" aria-labelledby="leave-balances-title" hidden>
        <div class="leave-page-header">
          <div>
            <h1 id="leave-balances-title" tabindex="-1">My balances</h1>
            <p>See available, reserved, and used days for each leave type.</p>
          </div>
          <div class="leave-filter">
            <label for="leave-balance-filter">Leave year</label>
            <select id="leave-balance-filter" class="leave-input" data-year-filter></select>
          </div>
        </div>
        <div class="leave-balance-grid" data-all-balances></div>
      </section>
    </div>
  </div>

  <dialog class="leave-dialog" data-request-dialog aria-labelledby="leave-new-title">
    <div class="leave-dialog-content">
      <div class="leave-dialog-header">
        <div>
          <h2 id="leave-new-title">Request leave</h2>
          <p>Choose the dates you’d like to take off.</p>
        </div>
        <button type="button" class="leave-button leave-button-quiet leave-dialog-close" data-close-dialog aria-label="Close request">
          <svg class="leave-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" aria-hidden="true"><path d="m6 6 12 12M18 6 6 18"/></svg>
        </button>
      </div>
      <div class="leave-form">
        <div class="leave-field">
          <label for="leave-type">Leave type</label>
          <select id="leave-type" class="leave-input" data-leave-type required></select>
        </div>
        <div class="leave-date-fields">
          <div class="leave-field">
            <label for="leave-start">Start date</label>
            <input id="leave-start" type="date" class="leave-input" data-start-date required>
          </div>
          <div class="leave-field">
            <label for="leave-end">End date</label>
            <input id="leave-end" type="date" class="leave-input" data-end-date required>
          </div>
        </div>
        <p class="leave-date-preview" data-date-preview role="status" aria-live="polite">Working days will appear after you choose both dates.</p>
        <div class="leave-field">
          <label for="leave-reason">Reason</label>
          <textarea id="leave-reason" class="leave-input" rows="4" maxlength="1000" data-reason required></textarea>
        </div>
        <p class="leave-alert leave-inline-error" data-request-error role="alert" hidden></p>
      </div>
      <div class="leave-dialog-actions">
        <button type="button" class="leave-button leave-button-secondary" data-close-dialog>Close</button>
        <button type="button" class="leave-button leave-button-primary" data-submit-request>Submit request</button>
      </div>
    </div>
  </dialog>

  <dialog class="leave-dialog" data-detail-dialog aria-labelledby="leave-detail-title">
    <div class="leave-dialog-content">
      <div class="leave-dialog-header">
        <div>
          <h2 id="leave-detail-title">Leave request</h2>
          <p data-detail-subtitle></p>
        </div>
        <button type="button" class="leave-button leave-button-quiet leave-dialog-close" data-close-dialog aria-label="Close details">
          <svg class="leave-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" aria-hidden="true"><path d="m6 6 12 12M18 6 6 18"/></svg>
        </button>
      </div>
      <dl class="leave-detail-list" data-detail-list></dl>
      <div class="leave-field" data-review-field hidden>
        <label for="leave-review-note">Decision note <span data-note-hint>(required to reject)</span></label>
        <textarea id="leave-review-note" class="leave-input" rows="3" maxlength="1000" data-review-note></textarea>
      </div>
      <p class="leave-alert leave-inline-error" data-detail-error role="alert" hidden></p>
      <div class="leave-dialog-actions">
        <button type="button" class="leave-button leave-button-secondary" data-close-dialog>Close</button>
        <button type="button" class="leave-button leave-button-danger" data-cancel-request hidden>Cancel request</button>
        <button type="button" class="leave-button leave-button-danger" data-reject-request hidden>Reject</button>
        <button type="button" class="leave-button leave-button-primary" data-approve-request hidden>Approve</button>
      </div>
    </div>
  </dialog>
</div>
```

Code editor popup khola ho to **OK** kijiye, phir Page Designer ke top-right mein **Save** click kijiye. Left tree mein **Content Body → Leave Portal** dikhna chahiye.

---

## Step 9A — leave.css file banaiye

 1. Windows mein **Notepad** kholiye.
 2. Neeche wale CSS block ka **Copy** button dabaiye aur poora code Notepad mein paste kijiye.
 3. **File → Save As** mein **File name** `leave.css`, **Save as type** `All files (*.*)` aur Encoding **UTF-8** rakhiye. Phir **Save** click kijiye.

```bash
 /* Let the leave region use the width assigned to it by the APEX page. */

body:has(#leave-portal-region) .t-Body-contentInner:has(#leave-portal-region) {
  max-inline-size: none;
  padding: 0;
}

body:has(#leave-portal-region) .t-Body-contentInner :is(.container, .row, .col):has(#leave-portal-region) {
  margin-inline: 0;
  padding-inline: 0;
}

.leave-app {
  --leave-canvas: #f5f7f4;
  --leave-surface: #fff;
  --leave-ink: #202b27;
  --leave-muted: #52605a;
  --leave-line: #dce5de;
  --leave-control-line: #839187;
  --leave-accent: #146954;
  --leave-accent-hover: #0c523f;
  --leave-accent-soft: #e6f3eb;
  --leave-sidebar: #123b32;
  --leave-sidebar-line: #3d5e54;
  --leave-sidebar-muted: #bcd0c7;
  --leave-radius: 1rem;
  --leave-shadow: 0 2px 6px rgb(19 57 45 / 4%);

  display: grid;
  grid-template-columns: 14.75rem minmax(0, 1fr);
  min-block-size: 100vh;
  min-block-size: 100svh;
  inline-size: 100%;
  margin: 0;
  background: var(--leave-canvas);
  color: var(--leave-ink);
  font-family: system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  font-size: 0.9375rem;
  line-height: 1.5;
  text-align: start;
}

.leave-app *,
.leave-app *::before,
.leave-app *::after {
  box-sizing: border-box;
}

.leave-app [hidden] {
  display: none !important;
}

.leave-app :where(h1, h2, h3, p, ul, ol, dl, dd, figure) {
  margin: 0;
}

.leave-app :where(button, input, select, textarea) {
  font: inherit;
}

.leave-app :where(button, a, input, select, textarea, [tabindex]):focus-visible {
  outline: 3px solid var(--leave-accent);
  outline-offset: 3px;
}

.leave-app :where(input, textarea)::placeholder {
  color: var(--leave-muted);
  opacity: 1;
}

.leave-app .leave-icon {
  display: block;
  flex: 0 0 auto;
  inline-size: 1.125rem;
  block-size: 1.125rem;
  color: inherit;
}

.leave-app .leave-sr-only {
  position: absolute;
  inline-size: 1px;
  block-size: 1px;
  padding: 0;
  overflow: hidden;
  clip-path: inset(50%);
  white-space: nowrap;
}

.leave-app .leave-sidebar {
  position: sticky;
  inset-block-start: 0;
  align-self: start;
  display: flex;
  flex-direction: column;
  block-size: 100vh;
  block-size: 100svh;
  padding: 1.75rem 1rem 1rem;
  overflow: auto;
  background: var(--leave-sidebar);
  color: #f4faf6;
}

.leave-app .leave-sidebar :where(a, button):focus-visible {
  outline-color: #a5e4c8;
  outline-offset: 2px;
}

.leave-app .leave-brand {
  display: flex;
  align-items: center;
  gap: 0.75rem;
  min-inline-size: 0;
  margin-block-end: 2.25rem;
  padding-inline: 0.5rem;
  color: inherit;
  text-decoration: none;
}

.leave-app .leave-brand-icon {
  display: grid;
  flex: 0 0 auto;
  place-items: center;
  inline-size: 2.5rem;
  block-size: 2.5rem;
  border-radius: 0.75rem;
  background: #bce8d2;
  color: #153e33;
}

.leave-app .leave-brand-icon .leave-icon {
  inline-size: 1.375rem;
  block-size: 1.375rem;
}

.leave-app .leave-brand-text,
.leave-app .leave-user-meta {
  display: grid;
  gap: 0.125rem;
  min-inline-size: 0;
}

.leave-app .leave-brand-text {
  font-size: 1.0625rem;
  font-weight: 750;
  letter-spacing: -0.025em;
}

.leave-app .leave-user-meta [data-user-role] {
  color: var(--leave-sidebar-muted);
  font-size: 0.75rem;
  font-weight: 500;
}

.leave-app .leave-nav {
  display: grid;
  align-content: start;
  gap: 0.25rem;
  min-inline-size: 0;
  margin-block-end: 1.25rem;
}

.leave-app .leave-nav-link,
.leave-app .leave-logout {
  display: flex;
  align-items: center;
  gap: 0.625rem;
  inline-size: 100%;
  min-block-size: 2.75rem;
  padding: 0.5rem 0.625rem;
  border: 1px solid transparent;
  border-radius: 0.625rem;
  background: transparent;
  color: var(--leave-sidebar-muted);
  font-size: 0.875rem;
  font-weight: 600;
  line-height: 1.25;
  text-align: start;
  text-decoration: none;
  cursor: pointer;
}

.leave-app .leave-nav-link:hover,
.leave-app .leave-logout:hover {
  background: #244d43;
  color: #fff;
}

.leave-app .leave-logout {
  margin-block-start: 0.25rem;
}

.leave-app .leave-nav-link[aria-current="page"] {
  border-color: #426a5c;
  background: #2e5548;
  color: #fff;
  font-weight: 700;
}

.leave-app .leave-nav-count {
  min-inline-size: 1.5rem;
  margin-inline-start: auto;
  padding: 0.15rem 0.35rem;
  border-radius: 999px;
  background: #bce8d2;
  color: #153e33;
  font-size: 0.6875rem;
  line-height: 1.25;
  text-align: center;
}

.leave-app .leave-sidebar-footer {
  display: flex;
  align-items: center;
  gap: 0.625rem;
  min-inline-size: 0;
  margin-block-start: auto;
  padding: 1rem 0.375rem 0.25rem;
  border-block-start: 1px solid var(--leave-sidebar-line);
}

.leave-app .leave-avatar {
  display: grid;
  flex: 0 0 auto;
  place-items: center;
  inline-size: 2.125rem;
  block-size: 2.125rem;
  border-radius: 50%;
  background: #dbede4;
  color: #254f40;
  font-size: 0.6875rem;
  font-weight: 750;
}

.leave-app .leave-user-meta span,
.leave-app .leave-user-meta strong {
  overflow: hidden;
  font-size: 0.8125rem;
  font-weight: 650;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.leave-app .leave-main {
  min-inline-size: 0;
}

.leave-app .leave-topbar {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 1rem;
  min-block-size: 4.25rem;
  padding: 0.625rem clamp(1.25rem, 3vw, 2.75rem);
  border-block-end: 1px solid var(--leave-line);
  background: var(--leave-surface);
}

.leave-app .leave-breadcrumb {
  display: flex;
  align-items: center;
  gap: 0.625rem;
  min-inline-size: 0;
  color: var(--leave-muted);
  font-size: 0.8125rem;
  font-weight: 500;
}

.leave-app .leave-breadcrumb :where(strong, [aria-current]) {
  color: var(--leave-ink);
  font-weight: 700;
}

.leave-app .leave-breadcrumb .leave-icon {
  inline-size: 0.875rem;
  block-size: 0.875rem;
}

.leave-app .leave-topbar-profile {
  display: flex;
  flex: 0 0 auto;
  align-items: center;
  gap: 0.625rem;
  color: var(--leave-muted);
  font-size: 0.8125rem;
  font-weight: 600;
}

.leave-app .leave-demo-label {
  padding: 0.2rem 0.5rem;
  border-radius: 0.375rem;
  background: var(--leave-accent-soft);
  color: var(--leave-accent-hover);
  font-size: 0.6875rem;
  font-weight: 700;
  white-space: nowrap;
}

.leave-app .leave-today {
  white-space: nowrap;
}

.leave-app .leave-content {
  max-inline-size: 94rem;
  margin-inline: auto;
  padding: 2.25rem clamp(1.25rem, 3vw, 2.75rem) 3rem;
}

.leave-app .leave-view {
  display: grid;
  gap: 1.5rem;
  min-inline-size: 0;
}

.leave-app .leave-intro,
.leave-app .leave-page-header,
.leave-app .leave-section-header {
  display: flex;
  flex-wrap: wrap;
  align-items: end;
  justify-content: space-between;
  gap: 1rem 1.5rem;
}

.leave-app .leave-section-header {
  align-items: center;
  gap: 0.25rem 1rem;
  margin-block-end: 0.75rem;
}

.leave-app .leave-section-header h2 {
  font-size: 1.125rem;
  font-weight: 750;
  letter-spacing: -0.025em;
}

.leave-app .leave-section-header p {
  color: var(--leave-muted);
  font-size: 0.8125rem;
}

.leave-app .leave-intro-heading,
.leave-app .leave-page-header h1 {
  color: var(--leave-ink);
  font-size: clamp(1.75rem, 3.5vw, 2.45rem);
  font-weight: 750;
  letter-spacing: -0.045em;
  line-height: 1.15;
  overflow-wrap: anywhere;
}

.leave-app .leave-intro-text,
.leave-app .leave-page-header p {
  max-inline-size: 58ch;
  margin-block-start: 0.45rem;
  color: var(--leave-muted);
}

.leave-app .leave-filter {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.5rem;
  color: var(--leave-muted);
  font-size: 0.8125rem;
  font-weight: 650;
}

.leave-app .leave-button {
  display: inline-flex;
  flex: 0 0 auto;
  align-items: center;
  justify-content: center;
  gap: 0.5rem;
  min-block-size: 2.625rem;
  padding: 0.5rem 0.875rem;
  border: 1px solid transparent;
  border-radius: 0.625rem;
  background: transparent;
  color: var(--leave-accent);
  font-size: 0.875rem;
  font-weight: 700;
  line-height: 1.25;
  text-align: center;
  text-decoration: none;
  cursor: pointer;
}

.leave-app .leave-button:enabled:hover {
  background: var(--leave-accent-soft);
  text-decoration: none;
}

.leave-app .leave-button-primary {
  border-color: var(--leave-accent);
  background: var(--leave-accent);
  color: #fff;
}

.leave-app .leave-button-primary:enabled:hover {
  border-color: var(--leave-accent-hover);
  background: var(--leave-accent-hover);
  color: #fff;
}

.leave-app .leave-button-secondary {
  border-color: var(--leave-control-line);
  background: var(--leave-surface);
  color: var(--leave-ink);
}

.leave-app .leave-button-danger {
  border-color: #c18b81;
  background: #fff;
  color: #8a3025;
}

.leave-app .leave-button-danger:enabled:hover {
  background: #fdf1ef;
  color: #70251d;
}

.leave-app .leave-button-quiet {
  min-block-size: 2.25rem;
  padding-inline: 0.5rem;
}

.leave-app .leave-button:disabled,
.leave-app :where(input, select, textarea):disabled {
  cursor: default;
  opacity: 0.65;
}

.leave-app .leave-balance-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 1rem;
}

.leave-app .leave-balance-card {
  display: grid;
  align-content: start;
  gap: 0.75rem;
  min-inline-size: 0;
  padding: 1.125rem;
  border: 1px solid var(--leave-line);
  border-radius: var(--leave-radius);
  background: var(--leave-surface);
  box-shadow: var(--leave-shadow);
  overflow-wrap: anywhere;
}

.leave-app .leave-balance-top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 0.625rem;
  min-inline-size: 0;
}

.leave-app .leave-balance-top h3 {
  font-size: 0.875rem;
  font-weight: 700;
  letter-spacing: -0.01em;
}

.leave-app .leave-type-icon {
  display: grid;
  flex: 0 0 auto;
  place-items: center;
  inline-size: 2.25rem;
  block-size: 2.25rem;
  border-radius: 0.65rem;
  background: var(--leave-accent-soft);
  color: var(--leave-accent);
}

.leave-app .leave-balance-card:nth-child(3n + 2) .leave-type-icon {
  background: #e8eff8;
  color: #2c567d;
}

.leave-app .leave-balance-card:nth-child(3n + 3) .leave-type-icon {
  background: #faeee0;
  color: #87501c;
}

.leave-app .leave-balance-amount {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 0.375rem;
  color: var(--leave-muted);
  font-size: 0.8125rem;
}

.leave-app .leave-balance-amount strong {
  color: var(--leave-ink);
  font-size: 2rem;
  font-weight: 750;
  letter-spacing: -0.04em;
  line-height: 1;
  font-variant-numeric: tabular-nums;
}

.leave-app .leave-progress {
  display: block;
  inline-size: 100%;
  block-size: 0.375rem;
  overflow: hidden;
  appearance: none;
  border: 0;
  border-radius: 999px;
  background: #e8eeea;
  accent-color: var(--leave-accent);
  color: var(--leave-accent);
}

.leave-app .leave-progress::-webkit-progress-bar {
  border-radius: 999px;
  background: #e8eeea;
}

.leave-app .leave-progress::-webkit-progress-value {
  border-radius: 999px;
  background: var(--leave-accent);
}

.leave-app .leave-progress::-moz-progress-bar {
  border-radius: 999px;
  background: var(--leave-accent);
}

.leave-app .leave-balance-detail {
  display: flex;
  flex-wrap: wrap;
  gap: 0.125rem 0.75rem;
  color: var(--leave-muted);
  font-size: 0.75rem;
}

.leave-app .leave-panel {
  min-inline-size: 0;
  border: 1px solid var(--leave-line);
  border-radius: var(--leave-radius);
  background: var(--leave-surface);
  box-shadow: var(--leave-shadow);
}

.leave-app .leave-panel-header {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 0.75rem 1rem;
  padding: 1.125rem 1.25rem;
}

.leave-app .leave-panel-header :where(h2, h3) {
  font-size: 1.125rem;
  font-weight: 750;
  letter-spacing: -0.025em;
}

.leave-app .leave-panel-header p {
  margin-block-start: 0.125rem;
  color: var(--leave-muted);
  font-size: 0.8125rem;
}

.leave-app .leave-pagination:has(button:not([hidden])) {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: center;
  gap: 0.5rem 1rem;
  padding: 0.75rem 1.25rem;
  border-block-start: 1px solid var(--leave-line);
  color: var(--leave-muted);
  font-size: 0.8125rem;
}

.leave-app .leave-table-wrap {
  max-inline-size: 100%;
  overflow-x: auto;
  scrollbar-color: var(--leave-control-line) var(--leave-canvas);
}

.leave-app .leave-table-wrap:focus-visible {
  outline-offset: -3px;
}

.leave-app .leave-table {
  inline-size: 100%;
  min-inline-size: 34rem;
  margin: 0;
  border: 0;
  border-collapse: collapse;
  border-spacing: 0;
  color: var(--leave-ink);
  font-size: 0.8125rem;
  white-space: normal;
}

.leave-app .leave-table :where(th, td) {
  padding: 0.625rem 1.25rem;
  border: 0;
  border-block-start: 1px solid var(--leave-line);
  background: transparent;
  text-align: start;
  vertical-align: middle;
}

.leave-app .leave-table thead th {
  background: #f7f9f6;
  color: var(--leave-muted);
  font-size: 0.6875rem;
  font-weight: 750;
  letter-spacing: 0.055em;
  text-transform: uppercase;
}

.leave-app .leave-table tbody tr:hover {
  background: #fbfcfa;
}

.leave-app .leave-table tbody :where(th, td) {
  overflow-wrap: anywhere;
}

.leave-app .leave-table tbody th {
  font-weight: 700;
}

.leave-app .leave-table .leave-row-primary {
  font-weight: 675;
}

.leave-app .leave-table .leave-row-action {
  text-align: end;
  white-space: nowrap;
}

.leave-app .leave-panel > .leave-empty,
.leave-app .leave-balance-grid > .leave-empty {
  padding: 1.5rem 1.25rem;
  color: var(--leave-muted);
}

.leave-app .leave-balance-grid > .leave-empty {
  grid-column: 1 / -1;
  border: 1px solid var(--leave-line);
  border-radius: var(--leave-radius);
  background: var(--leave-surface);
}

.leave-app .leave-badge {
  display: inline-flex;
  align-items: center;
  gap: 0.375rem;
  padding: 0.25rem 0.625rem;
  border-radius: 999px;
  background: #edf0ee;
  color: #47564d;
  font-size: 0.6875rem;
  font-weight: 700;
  line-height: 1.25;
  white-space: nowrap;
}

.leave-app .leave-badge::before {
  inline-size: 0.375rem;
  block-size: 0.375rem;
  border-radius: 50%;
  background: currentColor;
  content: "";
}

.leave-app .leave-badge[data-status="APPROVED" i] {
  background: var(--leave-accent-soft);
  color: #1c624d;
}

.leave-app .leave-badge[data-status="PENDING" i] {
  background: #fcf1d7;
  color: #744c0a;
}

.leave-app .leave-badge[data-status="REJECTED" i] {
  background: #fae9e6;
  color: #8d3831;
}

.leave-app .leave-notification,
.leave-app .leave-alert,
.leave-app .leave-loading {
  margin-block-end: 1rem;
  padding: 0.75rem 1rem;
  border: 1px solid #afcdbf;
  border-radius: 0.625rem;
  background: #edf7f0;
  color: #204f3e;
  overflow-wrap: anywhere;
}

.leave-app .leave-alert,
.leave-app .leave-notification[data-tone="error"] {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 0.5rem;
  border-color: #ddaaa1;
  background: #fdf1ef;
  color: #852e24;
}

.leave-app .leave-loading {
  border-color: var(--leave-line);
  background: var(--leave-surface);
  color: var(--leave-muted);
}

.leave-app .leave-dialog {
  inline-size: min(36rem, calc(100% - 2rem));
  max-inline-size: none;
  max-block-size: calc(100vh - 2rem);
  max-block-size: calc(100dvh - 2rem);
  margin: auto;
  padding: 0;
  overflow: auto;
  border: 1px solid var(--leave-line);
  border-radius: var(--leave-radius);
  background: var(--leave-surface);
  color: var(--leave-ink);
  box-shadow: 0 24px 70px rgb(17 51 40 / 22%);
}

.leave-app .leave-dialog::backdrop {
  background: rgb(13 36 29 / 59%);
}

.leave-app .leave-dialog-header {
  display: flex;
  align-items: start;
  justify-content: space-between;
  gap: 0.75rem;
  padding: 1.25rem 1.5rem;
  border-block-end: 1px solid var(--leave-line);
}

.leave-app .leave-dialog-header :where(h2, h3) {
  font-size: 1.25rem;
  font-weight: 750;
  letter-spacing: -0.025em;
}

.leave-app .leave-dialog-header p {
  margin-block-start: 0.25rem;
  color: var(--leave-muted);
  font-size: 0.875rem;
}

.leave-app .leave-dialog-close {
  display: grid;
  flex: 0 0 auto;
  place-items: center;
  inline-size: 2.25rem;
  block-size: 2.25rem;
  padding: 0;
  border: 0;
  border-radius: 0.5rem;
  background: transparent;
  color: var(--leave-muted);
  cursor: pointer;
}

.leave-app .leave-dialog-close:hover {
  background: var(--leave-accent-soft);
  color: var(--leave-accent);
}

.leave-app .leave-form {
  display: grid;
  gap: 1rem;
  padding: 1.25rem 1.5rem 1.5rem;
}

.leave-app .leave-date-fields {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 0.875rem;
}

.leave-app .leave-date-preview {
  padding: 0.5rem 0.75rem;
  border-radius: 0.5rem;
  background: var(--leave-accent-soft);
  color: var(--leave-accent-hover);
  font-size: 0.8125rem;
}

.leave-app .leave-field {
  display: grid;
  align-content: start;
  gap: 0.375rem;
  min-inline-size: 0;
}

.leave-app .leave-field label {
  color: var(--leave-ink);
  font-size: 0.875rem;
  font-weight: 700;
}

.leave-app .leave-input,
.leave-app .leave-field :where(input:not([type=checkbox], [type=radio]), select, textarea) {
  display: block;
  min-inline-size: 0;
  min-block-size: 2.625rem;
  max-inline-size: 100%;
  margin: 0;
  padding: 0.5rem 0.625rem;
  border: 1px solid var(--leave-control-line);
  border-radius: 0.5rem;
  background: var(--leave-surface);
  color: var(--leave-ink);
  font-size: 0.875rem;
  line-height: 1.4;
}

.leave-app .leave-field :where(input, select, textarea) {
  inline-size: 100%;
}

.leave-app .leave-field textarea {
  min-block-size: 6rem;
  resize: vertical;
}

.leave-app .leave-field [aria-invalid="true"] {
  border-color: #a84032;
}

.leave-app .leave-detail-list {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 0.875rem;
  padding: 1.25rem 1.5rem;
}

.leave-app .leave-detail-list div {
  min-inline-size: 0;
}

.leave-app .leave-detail-long {
  grid-column: 1 / -1;
}

.leave-app .leave-detail-list dt {
  margin-block-end: 0.25rem;
  color: var(--leave-muted);
  font-size: 0.75rem;
  font-weight: 700;
}

.leave-app .leave-detail-list dd {
  overflow-wrap: anywhere;
  white-space: pre-wrap;
}

.leave-app .leave-dialog-content > .leave-field {
  margin: 0 1.5rem 1.25rem;
}

.leave-app .leave-inline-error {
  margin-block-end: 0;
  font-size: 0.875rem;
}

.leave-app .leave-dialog-content > .leave-inline-error {
  margin: 0 1.5rem 1.25rem;
}

.leave-app .leave-dialog-actions {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: end;
  gap: 0.625rem;
  padding: 1rem 1.5rem;
  border-block-start: 1px solid var(--leave-line);
}

@media (max-width: 68rem) {
  .leave-app {
    grid-template-columns: 12.75rem minmax(0, 1fr);
  }

  .leave-app .leave-table :where(th, td) {
    padding-inline: 0.875rem;
  }
}

@media (max-width: 51rem) {
  .leave-app {
    display: block;
  }

  .leave-app .leave-sidebar {
    position: static;
    display: grid;
    grid-template-columns: minmax(0, 1fr) auto;
    align-items: center;
    gap: 0.75rem;
    block-size: auto;
    padding: 0.875rem 1.25rem 0.625rem;
    overflow: visible;
  }

  .leave-app .leave-brand {
    grid-row: 1;
    grid-column: 1;
    margin: 0;
    padding-inline: 0;
  }

  .leave-app .leave-brand-icon {
    inline-size: 2rem;
    block-size: 2rem;
    border-radius: 0.5rem;
  }

  .leave-app .leave-brand-icon .leave-icon {
    inline-size: 1.125rem;
    block-size: 1.125rem;
  }

  .leave-app .leave-nav {
    display: flex;
    grid-row: 2;
    grid-column: 1 / -1;
    flex-wrap: wrap;
    gap: 0.25rem;
    margin: 0;
  }

  .leave-app .leave-sidebar-footer {
    display: none;
  }

  .leave-app .leave-logout {
    grid-row: 1;
    grid-column: 2;
    margin: 0;
  }

  .leave-app .leave-nav-link {
    inline-size: auto;
    min-block-size: 2.5rem;
    padding-inline: 0.5rem;
  }

  .leave-app .leave-topbar {
    min-block-size: 3.5rem;
  }

  .leave-app .leave-content {
    padding-block-start: 1.5rem;
  }
}

@media (max-width: 36rem) {
  .leave-app .leave-sidebar,
  .leave-app .leave-topbar,
  .leave-app .leave-content {
    padding-inline: 1rem;
  }

  .leave-app .leave-view {
    gap: 1rem;
  }

  .leave-app .leave-balance-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: 0.75rem;
  }

  .leave-app .leave-balance-card,
  .leave-app .leave-panel-header,
  .leave-app .leave-dialog-header,
  .leave-app .leave-dialog-actions,
  .leave-app .leave-detail-list,
  .leave-app .leave-form {
    padding-inline: 0.875rem;
  }

  .leave-app .leave-dialog-content > .leave-field,
  .leave-app .leave-dialog-content > .leave-inline-error {
    margin-inline: 0.875rem;
  }

  .leave-app .leave-input {
    font-size: 1rem;
  }
}

@media (max-width: 27rem) {
  .leave-app .leave-breadcrumb :where(span, .leave-icon) {
    display: none;
  }
}

@media (max-width: 23rem) {
  .leave-app .leave-balance-grid,
  .leave-app .leave-date-fields,
  .leave-app .leave-detail-list {
    grid-template-columns: minmax(0, 1fr);
  }
}

@media (forced-colors: active) {
  .leave-app .leave-nav-link[aria-current="page"],
  .leave-app .leave-button,
  .leave-app .leave-badge {
    border: 1px solid currentColor;
  }
}
```

---

## Step 9B — CSS ko APEX mein upload kijiye

1. Page Designer ke **top-left** mein **Application 107** click kijiye.
2. **Shared Components → Files and Reports → Static Application Files** kholiye.
3. **Create File** click kijiye.
4. **Directory** blank rakhiye. **Content** par click karke Notepad se save ki hui `leave.css` select kijiye.
5. **Create** click kijiye. List mein file ka naam `leave.css` aur **Reference** `#APP_FILES#leave.css` dikhna chahiye.

---

## Step 9C — CSS ko Home page se jodiye

1. **Application 107 → Page 1: Home** wapas kholiye.
2. Left **Rendering** tree mein **Leave Portal** select karke **Advanced → Static ID** check kijiye. Value `leave-portal-region` honi chahiye.
3. Ab left tree mein sabse upar **Page 1: Home** select kijiye.
4. Right pane mein **CSS → File URLs** kholiye aur ye ek line paste kijiye.

```bash
    #APP_FILES#leave.css
```

5. Top-right Save click kijiye.

---

## Step 10A — leave.js file banaiye

1. **Notepad** mein ek nayi file kholiye.
2. Neeche ka **poora JavaScript code** copy karke paste kijiye.
3. File → Save As mein File name `leave.js`, Save as type All files (*.*) aur Encoding UTF-8 rakhiye. Phir Save click kijiye.

Yeh code dashboard ka data load karega, tabs aur dialogs kholega, aur submit, approve, reject aur cancel ke liye aapke `LEAVE_API` Ajax Callback ko call karega.

```bash
(function () {
  'use strict';

  const statuses = {
    PENDING: 'Pending',
    APPROVED: 'Approved',
    REJECTED: 'Rejected',
    CANCELLED: 'Cancelled'
  };
  const roles = { EMPLOYEE: 'Employee', MANAGER: 'Manager', HR_ADMIN: 'HR administrator' };
  const views = { overview: 'Overview', requests: 'My requests', approvals: 'Team approvals', balances: 'My balances' };
  const dateFormat = new Intl.DateTimeFormat('en-GB', {
    day: 'numeric', month: 'short', year: 'numeric', timeZone: 'UTC'
  });
  const countFormat = new Intl.NumberFormat('en-IN');
  const balanceIcons = [
    [
      ['circle', { cx: 12, cy: 12, r: 4 }],
      ['path', { d: 'M12 2v2m0 16v2M4.93 4.93l1.42 1.42m11.3 11.3 1.42 1.42M2 12h2m16 0h2M4.93 19.07l1.42-1.42m11.3-11.3 1.42-1.42' }]
    ],
    [
      ['rect', { x: 3, y: 5, width: 18, height: 16, rx: 3 }],
      ['path', { d: 'M8 3v4m8-4v4M3 10h18m-9 3v5m-2.5-2.5h5' }]
    ],
    [
      ['path', { d: 'M12 22s7-3 7-10V6l-7-3-7 3v6c0 7 7 10 7 10Z' }],
      ['path', { d: 'm9 12 2 2 4-4' }]
    ]
  ];

  function create(tag, className, value) {
    const element = document.createElement(tag);
    if (className) element.className = className;
    if (value !== undefined) element.textContent = value;
    return element;
  }

  function svgElement(tag, attributes) {
    const element = document.createElementNS('http://www.w3.org/2000/svg', tag);
    Object.entries(attributes).forEach(([name, value]) => element.setAttribute(name, value));
    return element;
  }

  function balanceIcon(index) {
    const icon = svgElement('svg', {
      viewBox: '0 0 24 24',
      fill: 'none',
      stroke: 'currentColor',
      'stroke-width': '1.7',
      'stroke-linecap': 'round',
      'stroke-linejoin': 'round',
      'aria-hidden': 'true'
    });
    icon.append(...balanceIcons[index % balanceIcons.length].map(
      ([tag, attributes]) => svgElement(tag, attributes)
    ));
    return icon;
  }

  function formatDate(value) {
    const date = new Date(value + 'T00:00:00Z');
    return Number.isNaN(date.getTime()) ? '—' : dateFormat.format(date);
  }

  function formatRange(start, end) {
    if (start === end) return formatDate(start);
    if (start && end && start.slice(0, 7) === end.slice(0, 7)) {
      return Number(start.slice(-2)) + '–' + formatDate(end);
    }
    return formatDate(start) + ' – ' + formatDate(end);
  }

  function formatDays(value) {
    const days = Number(value);
    return countFormat.format(days) + (days === 1 ? ' day' : ' days');
  }

  function statusBadge(value) {
    const label = create('span', 'leave-badge', statuses[value] || 'Unknown');
    label.dataset.status = value;
    return label;
  }

  function requestError(error) {
    return error instanceof Error ? error.message : 'Unable to connect. Please try again.';
  }

  function apexTransport(action, args) {
    if (!window.apex || !window.apex.server || !window.apex.server.process) {
      return Promise.reject(new Error('The APEX connection is unavailable. Reload the page.'));
    }

    return new Promise(function (resolve, reject) {
      window.apex.server.process('LEAVE_API', { x01: action, ...args }, {
        dataType: 'json',
        success(result) {
          if (result && result.ok === true) {
            resolve(result);
          } else {
            reject(new Error(result && typeof result.message === 'string'
              ? result.message
              : 'The server could not complete this request.'));
          }
        },
        error() {
          reject(new Error('The server did not respond. Check your connection or sign in again.'));
        }
      });
    });
  }

  function init(app) {
    const find = (selector) => app.querySelector(selector);
    const all = (selector) => Array.from(app.querySelectorAll(selector));
    const request = apexTransport;
    const requestDialog = find('[data-request-dialog]');
    const detailDialog = find('[data-detail-dialog]');
    const typeField = find('[data-leave-type]');
    const startField = find('[data-start-date]');
    const endField = find('[data-end-date]');
    const reasonField = find('[data-reason]');
    const reviewField = find('[data-review-note]');
    const yearFilter = find('[data-year-filter]');
    const state = {
      view: 'overview',
      data: null,
      ready: false,
      dashboardVersion: 0,
      busyDialog: null,
      dateVersion: 0,
      detail: null,
      dialogTrigger: null
    };

    function displayMessage(element, message) {
      element.textContent = message || '';
      element.hidden = !message;
    }

    function showNotification(message, tone = 'success') {
      const notification = find('[data-notification]');
      notification.dataset.tone = tone;
      displayMessage(notification, message);
    }

    function canReview() {
      return state.data && ['MANAGER', 'HR_ADMIN'].includes(state.data.currentUser.role);
    }

    function activeHeading() {
      return find('[data-section="' + state.view + '"] h1');
    }

    function openView(view, moveFocus) {
      if (!Object.hasOwn(views, view) || (view === 'approvals' && !canReview())) return;

      state.view = view;
      all('[data-section]').forEach((section) => {
        section.hidden = section.dataset.section !== view;
      });
      all('.leave-nav [data-view]').forEach((button) => {
        if (button.dataset.view === view) button.setAttribute('aria-current', 'page');
        else button.removeAttribute('aria-current');
      });
      find('[data-breadcrumb]').textContent = views[view];
      if (moveFocus) activeHeading().focus();
    }

    function balanceCard(balance, index) {
      const card = create('article', 'leave-balance-card');
      const header = create('div', 'leave-balance-top');
      const icon = create('span', 'leave-type-icon');
      icon.append(balanceIcon(index));
      header.append(create('h3', '', balance.name), icon);

      const amount = create('div', 'leave-balance-amount');
      amount.append(
        create('strong', '', countFormat.format(balance.available)),
        create('span', '', Number(balance.available) === 1 ? 'day available' : 'days available')
      );

      const progress = create('progress', 'leave-progress');
      progress.max = Math.max(1, Number(balance.allowance));
      progress.value = Number(balance.pending) + Number(balance.used);
      progress.setAttribute('aria-label', 'Used and reserved ' + balance.name + ' days');

      const caption = create('p', 'leave-balance-detail');
      caption.append(
        create('span', '', countFormat.format(balance.used) + ' used'),
        create('span', '', countFormat.format(balance.pending) + ' reserved'),
        create('span', '', countFormat.format(balance.allowance) + ' allocated')
      );
      card.append(header, amount, progress, caption);
      return card;
    }

    function renderBalances() {
      const years = Array.from(new Set([
        Number(state.data.year),
        ...state.data.balances.map((balance) => Number(balance.year))
      ])).sort((left, right) => left - right);
      const previousYear = Number(yearFilter.value) || Number(state.data.year);
      yearFilter.replaceChildren(...years.map((year) => new Option(year, year)));
      yearFilter.value = years.includes(previousYear) ? previousYear : state.data.year;
      find('[data-balance-year]').textContent = String(state.data.year);

      [
        [find('[data-overview-balances]'), Number(state.data.year)],
        [find('[data-all-balances]'), Number(yearFilter.value)]
      ].forEach(([target, year]) => {
        const balances = state.data.balances.filter((balance) => Number(balance.year) === year);
        const cards = balances.map(balanceCard);
        target.replaceChildren(...(cards.length
          ? cards
          : [create('p', 'leave-empty', 'No leave balances are configured for ' + year + '.')]));
      });
    }

    function rowFor(item, kind) {
      const row = document.createElement('tr');
      const type = create('td', 'leave-row-primary', item.type);
      const dates = create('td', '', formatRange(item.startDate, item.endDate));
      const days = create('td', '', countFormat.format(item.days));
      const status = document.createElement('td');
      status.append(statusBadge(item.status));

      const action = create('td', 'leave-row-action');
      const button = create('button', 'leave-button leave-button-quiet', kind === 'team' ? 'Review' : 'Details');
      button.type = 'button';
      button.dataset.openDetail = kind;
      button.dataset.requestId = item.id;
      button.setAttribute('aria-label', (kind === 'team' ? 'Review request ' : 'View request ') + item.id);
      action.append(button);

      if (kind === 'team') row.append(create('td', 'leave-row-primary', item.employee));
      row.append(type, dates, days, status, action);
      return row;
    }

    function renderRows(target, empty, items, kind) {
      target.replaceChildren(...items.map((item) => rowFor(item, kind)));
      empty.hidden = items.length !== 0;
    }

    function renderDashboard() {
      const data = state.data;
      const name = data.currentUser.name;
      find('[data-user-name]').textContent = name;
      find('[data-avatar]').textContent = name.trim().split(/\s+/).slice(0, 2)
        .map((part) => Array.from(part)[0]).join('').toUpperCase();
      find('[data-user-role]').textContent = roles[data.currentUser.role] || data.currentUser.role;
      find('[data-sidebar-user]').hidden = false;
      find('[data-today]').textContent = formatDate(data.today);
      all('[data-team-only]').forEach((item) => { item.hidden = !canReview(); });

      const queueCount = find('[data-team-count]');
      const total = Number(data.teamCount ?? data.team.length);
      queueCount.textContent = countFormat.format(total) + (data.teamHasMore && data.teamCount == null ? '+' : '');
      queueCount.hidden = !total;

      if (state.view === 'approvals' && !canReview()) openView('overview', true);
      all('[data-new-request]').forEach((button) => { button.disabled = data.leaveTypes.length === 0; });
      renderBalances();
      renderRows(find('[data-recent-rows]'), find('[data-recent-empty]'), data.requests.slice(0, 5), 'requests');
      renderRows(find('[data-request-rows]'), find('[data-request-empty]'), data.requests, 'requests');
      renderRows(find('[data-team-rows]'), find('[data-team-empty]'), data.team, 'team');
      find('[data-more="requests"]').hidden = !data.requestsHasMore;
      find('[data-more="team"]').hidden = !data.teamHasMore;
    }

    async function loadDashboard() {
      const version = ++state.dashboardVersion;
      state.ready = false;
      all('[data-new-request]').forEach((button) => { button.disabled = true; });
      find('[data-loading]').hidden = false;
      find('[data-load-error]').hidden = true;

      try {
        const data = await request('dashboard');
        if (version !== state.dashboardVersion) return;
        state.data = data;
        renderDashboard();
        state.ready = true;
      } catch (error) {
        if (version !== state.dashboardVersion) return;
        find('[data-load-error-message]').textContent = requestError(error);
        find('[data-load-error]').hidden = false;
      } finally {
        if (version === state.dashboardVersion) find('[data-loading]').hidden = true;
      }
    }

    async function loadMore(button) {
      if (!state.ready || button.disabled) return;
      const kind = button.dataset.more;
      const current = state.data[kind];
      const version = state.dashboardVersion;
      const previousText = button.textContent;
      button.disabled = true;
      button.textContent = 'Loading…';

      try {
        const next = await request('list', { x02: kind, x03: current.at(-1)?.id || 0 });
        if (version !== state.dashboardVersion) return;

        const lastRow = find(kind === 'requests' ? '[data-request-rows]' : '[data-team-rows]');
        lastRow.append(...next.items.map((item) => rowFor(item, kind)));
        state.data[kind] = current.concat(next.items);
        state.data[kind + 'HasMore'] = next.hasMore;
        button.hidden = !next.hasMore;

        if (next.items.length) {
          lastRow.querySelector('[data-request-id="' + Number(next.items[0].id) + '"]')?.focus();
        } else if (button.hidden) {
          activeHeading().focus();
        }
      } catch (error) {
        if (version === state.dashboardVersion) showNotification(requestError(error), 'error');
      } finally {
        button.disabled = false;
        button.textContent = previousText;
      }
    }

    function showDialog(dialog, trigger) {
      state.dialogTrigger = trigger;
      dialog.showModal();
    }

    function openRequest(trigger) {
      if (!state.ready || trigger.disabled) return;

      typeField.replaceChildren(
        new Option('Select a leave type', ''),
        ...state.data.leaveTypes.map((type) => new Option(type.name, type.id))
      );
      typeField.value = '';
      startField.value = '';
      endField.value = '';
      reasonField.value = '';
      displayMessage(find('[data-request-error]'));
      updateDays();
      showDialog(requestDialog, trigger);
      typeField.focus();
    }

    async function updateDays() {
      const revision = ++state.dateVersion;
      const preview = find('[data-date-preview]');
      const start = startField.value;
      const end = endField.value;
      endField.min = start;

      if (!start || !end) {
        preview.textContent = 'Working days will appear after you choose both dates.';
        return;
      }

      if (end < start) {
        preview.textContent = 'Choose an end date on or after the start date.';
        return;
      }

      if (start.slice(0, 4) !== end.slice(0, 4)) {
        preview.textContent = 'Choose dates in the same calendar year.';
        return;
      }

      preview.textContent = 'Counting working days…';
      try {
        const result = await request('days', { x03: start, x04: end });
        if (revision !== state.dateVersion) return;
        preview.textContent = formatDays(result.days) + ' of leave';
      } catch (error) {
        if (revision === state.dateVersion) preview.textContent = requestError(error);
      }
    }

    function renderDetail(item) {
      const list = find('[data-detail-list]');
      const terms = [
        ['Status', statusBadge(item.status)],
        ['Dates', formatRange(item.startDate, item.endDate)],
        ['Working days', formatDays(item.days)],
        ['Submitted', item.submittedAt ? formatDate(item.submittedAt) : '—'],
        ['Approver', item.approver],
        ['Reason', item.reason],
        ['Decided', item.resolvedAt ? formatDate(item.resolvedAt) : null],
        ['Decision note', item.resolutionNote]
      ];
      list.replaceChildren(...terms.filter((pair) => pair[1]).map(([label, value]) => {
        const itemWrapper = create('div', ['Reason', 'Decision note'].includes(label) ? 'leave-detail-long' : '');
        const description = document.createElement('dd');
        description.append(value);
        itemWrapper.append(create('dt', '', label), description);
        return itemWrapper;
      }));
    }

    function openDetails(trigger) {
      if (!state.ready) return;
      const kind = trigger.dataset.openDetail;
      const item = state.data[kind].find((entry) => String(entry.id) === trigger.dataset.requestId);
      if (!item) return;

      state.detail = { kind, item, cancelArmed: false };
      find('#leave-detail-title').textContent = item.type;
      find('[data-detail-subtitle]').textContent =
        [item.employee, 'Request #' + item.id].filter(Boolean).join(' · ');
      renderDetail(item);

      const canDecide = kind === 'team' && canReview() && item.status === 'PENDING';
      const canCancel = kind === 'requests' && item.status === 'PENDING';
      reviewField.value = '';
      find('[data-review-field]').hidden = !canDecide;
      find('[data-approve-request]').hidden = !canDecide;
      find('[data-reject-request]').hidden = !canDecide;

      const cancelButton = find('[data-cancel-request]');
      cancelButton.hidden = !canCancel;
      cancelButton.textContent = 'Cancel request';
      displayMessage(find('[data-detail-error]'));
      showDialog(detailDialog, trigger);
      detailDialog.querySelector('.leave-dialog-close').focus();
    }

    function lockDialog(dialog, locked) {
      state.busyDialog = locked ? dialog : null;
      dialog.querySelectorAll('button, input, select, textarea').forEach((control) => {
        control.disabled = locked;
      });
    }

    async function save(dialog, errorNode, action, args, successMessage) {
      if (state.busyDialog || !state.ready) return;
      lockDialog(dialog, true);
      displayMessage(errorNode);

      try {
        await request(action, args);
      } catch (error) {
        displayMessage(errorNode, requestError(error));
        lockDialog(dialog, false);
        return;
      }

      lockDialog(dialog, false);
      dialog.close();
      showNotification(successMessage);
      await loadDashboard();
      if (document.activeElement === document.body) activeHeading().focus();
    }

    function submitRequest() {
      if (![typeField, startField, endField, reasonField].every((field) => field.reportValidity())) return;

      const reason = reasonField.value.trim();
      const error = find('[data-request-error]');
      if (!reason) {
        displayMessage(error, 'Enter a reason for your request.');
        reasonField.focus();
        return;
      }

      save(requestDialog, error, 'submit', {
        x02: typeField.value, x03: startField.value, x04: endField.value, x05: reason
      }, 'Leave request submitted.');
    }

    function decideRequest(decision) {
      if (!state.detail) return;
      const note = reviewField.value.trim();
      const error = find('[data-detail-error]');

      if (decision === 'REJECT' && !note) {
        displayMessage(error, 'Enter a note before rejecting this request.');
        reviewField.focus();
        return;
      }

      save(detailDialog, error, 'decide', {
        x02: state.detail.item.id, x03: decision, x04: note
      }, decision === 'APPROVE' ? 'Leave request approved.' : 'Leave request rejected.');
    }

    function cancelRequest(button) {
      if (!state.detail) return;

      if (!state.detail.cancelArmed) {
        state.detail.cancelArmed = true;
        button.textContent = 'Confirm cancellation';
        find('[data-detail-subtitle]').textContent = 'Cancelling releases the reserved leave days.';
        return;
      }

      save(detailDialog, find('[data-detail-error]'), 'cancel',
        { x02: state.detail.item.id }, 'Leave request cancelled.');
    }

    app.addEventListener('click', (event) => {
      const button = event.target.closest('button');
      if (!button || !app.contains(button)) return;

      if (button.hasAttribute('data-view')) openView(button.dataset.view, true);
      if (button.hasAttribute('data-retry')) loadDashboard();
      if (button.hasAttribute('data-more')) loadMore(button);
      if (button.hasAttribute('data-new-request')) openRequest(button);
      if (button.hasAttribute('data-open-detail')) openDetails(button);
      if (button.hasAttribute('data-close-dialog')) button.closest('dialog').close();
      if (button.hasAttribute('data-submit-request')) submitRequest();
      if (button.hasAttribute('data-approve-request')) decideRequest('APPROVE');
      if (button.hasAttribute('data-reject-request')) decideRequest('REJECT');
      if (button.hasAttribute('data-cancel-request')) cancelRequest(button);
    });

    [requestDialog, detailDialog].forEach((dialog) => {
      dialog.addEventListener('cancel', (event) => {
        if (state.busyDialog === dialog) event.preventDefault();
      });
      dialog.addEventListener('close', () => {
        state.dateVersion += 1;
        state.detail = null;
        if (state.dialogTrigger?.isConnected) state.dialogTrigger.focus();
        state.dialogTrigger = null;
      });
    });

    yearFilter.addEventListener('change', renderBalances);
    startField.addEventListener('change', updateDays);
    endField.addEventListener('change', updateDays);

    const logout = find('[data-logout]');
    const logoutUrl = logout.getAttribute('href');
    if (logoutUrl && !logoutUrl.includes('&LOGOUT_URL.')) logout.hidden = false;

    loadDashboard();
  }

  function start() {
    const app = document.querySelector('[data-leave-app]');
    if (app) init(app);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start, { once: true });
  } else {
    start();
  }
}());
```

---

## Step 10B — leave.js ko APEX mein upload kijiye

1. Page Designer ke **top-left → Application 107** par click kijiye.
2. **Shared Components → Files and Reports → Static Application Files** kholiye.
3. **Create File** click kijiye. **Directory** blank rakhiye.
4. **Content** mein `leave.js` select karke **Create** click kijiye.
5. Static Application Files list mein `leave.js` ka **Reference** `#APP_FILES#leave.js` dikhna chahiye.

---

## Step 10C — JavaScript ko Home page se jodiye

1. **Application 107 → Page 1: Home** wapas kholiye.
2. Left tree mein sabse upar **Page 1: Home** select kijiye.
3. right pane par **CSS** ke just upar **JavaScript** group hai. Use expand kijiye.
4. **JavaScript → File URLs** mein ye ek line paste kijiye.

```bash
#APP_FILES#leave.js
```

5. Top-right **Save** click kijiye. Changes saved aur `JavaScript → File URLs` mein sahi reference verify kijiye.

---

## Step 11A — DEV schema mein test data add kijiye

1. **SQL Workshop → SQL Scripts → Create** kholiye. Agar **Schema** selector dikhe, `DEV` select kijiye.
2. **Script Name** mein `LEAVE_06_TEST_DATA` likhiye.
3. **Script Editor** mein ye poora block paste kijiye. Aakhri `/` apni line par rakhiye.

```bash
declare
    l_hr             la_people.person_id%type;
    l_manager        la_people.person_id%type;
    l_other_manager  la_people.person_id%type;
    l_year           number := extract(year from la_leave_api.business_today);
    l_test_monday    date := trunc(la_leave_api.business_today, 'IW') + 7;
    l_existing       number;
begin
    select (select count(*) from la_people)
         + (select count(*) from la_leave_types)
         + (select count(*) from la_holidays)
      into l_existing
      from dual;

    if l_existing > 0 then
        raise_application_error(
            -20029,
            'Staging fixtures require empty people, leave type and holiday tables.'
        );
    end if;

    insert into la_people (username, display_name, role_code)
    values ('LEAVE_MGR_2', 'Neha Sharma', 'MANAGER')
    returning person_id into l_other_manager;

    insert into la_people (username, display_name, role_code, manager_id)
    values ('LEAVE_HR', 'Riya Patel', 'HR_ADMIN', l_other_manager)
    returning person_id into l_hr;

    insert into la_people (username, display_name, role_code, manager_id)
    values ('LEAVE_MGR', 'Aman Verma', 'MANAGER', l_hr)
    returning person_id into l_manager;

    insert into la_people (username, display_name, role_code, manager_id)
    values ('LEAVE_EMP', 'Sana Khan', 'EMPLOYEE', l_manager);

    insert into la_people (username, display_name, role_code, manager_id)
    values ('LEAVE_EMP_2', 'Kabir Rao', 'EMPLOYEE', l_other_manager);

    insert into la_leave_types (type_code, type_name)
    values ('ANNUAL', 'Annual leave');

    insert into la_leave_types (type_code, type_name)
    values ('SICK', 'Sick leave');

    insert into la_leave_types (type_code, type_name)
    values ('PERSONAL', 'Personal leave');

    if extract(year from l_test_monday) <> extract(year from l_test_monday + 4) then
        l_test_monday := l_test_monday + 7;
    end if;

    insert into la_holidays (holiday_date, holiday_name)
    values (l_test_monday + 2, 'Staging Wednesday holiday');

    insert into la_balances (person_id, leave_type_id, leave_year, allowance_days)
    select p.person_id,
           t.leave_type_id,
           y.leave_year,
           case t.type_code
               when 'ANNUAL' then 18
               when 'SICK' then 10
               else 6
           end
      from la_people p
      cross join la_leave_types t
      cross join (
          select l_year as leave_year from dual
          union all
          select l_year + 1 from dual
      ) y;

    commit;
exception
    when others then
        rollback;
        raise;
end;
/
```

5. **Create → Run → Run Now → View Results** par jaiye. Expected result `1 Successful, 0 With Errors` hai.
6. **SQL Workshop → SQL Commands** mein ye query run kijiye. `5 rows` expected hain. `LEAVE_EMP` ke saamne `LEAVE_MGR` dikhna chahiye.

```bash
select p.username,
       p.role_code,
       m.username as manager_username
from la_people p
left join la_people m on m.person_id = p.manager_id
order by p.username;
```

---

## Step 11B — Employee aur manager ke login banaiye

SQL se Leave Desk ke profiles aur balances ban gaye. Ab inhi usernames ke APEX login accounts alag se banaiye.

1. **Application 107 → Shared Components → Security → Authentication Schemes** mein check kijiye ki current scheme ka type **Oracle APEX Accounts** hai. Neeche ke login steps isi scheme ke liye hain.
2. **Workspace Home → Administration → Manage Users and Groups → Create User** kholiye. Is screen ke liye workspace administrator access chahiye. docs.oracle.com
3. Pehla account in values se banaiye.

---

## Step 11B — Existing logins ko Leave Desk se jodiye

1. **SQL Workshop → SQL Scripts → Create** kholiye. Schema `DEV` rakhiye.
2. **Script Name** mein `LEAVE_07_MAP_USERS` likhiye.
3. **Script Editor** mein ye code paste kijiye.

```bash
update la_people
set username = case username
        when 'LEAVE_MGR' then 'DEV'
        when 'LEAVE_EMP' then 'EMP_TEST'
    end,
    display_name = case username
        when 'LEAVE_MGR' then 'DEV'
        when 'LEAVE_EMP' then 'EMP_TEST'
    end
where username in ('LEAVE_MGR', 'LEAVE_EMP');

commit;
```

4. **Create → Run → Run Now → View Results** par jaiye. Update ke saamne `2 rows` updated dikhna chahiye. Existing balances aur manager relationship inhi profiles se jude rahenge.
5. **SQL Workshop → SQL Commands** mein ye query paste karke Run kijiye.

```bash
select p.username,
       p.role_code,
       m.username as manager_username
from la_people p
left join la_people m on m.person_id = p.manager_id
where p.username in ('DEV', 'EMP_TEST')
order by p.username;
```

---

## Step 11C — Dono logins check kijiye

1. **App Builder → Application 107 → Page 1: Home → ▶ Run Page** click kijiye. DEV se dashboard par Team approvals dikhna chahiye.
2. App ka **runtime URL** Incognito ya InPrivate window mein kholiye. Agar URL mein session parameter hai, use hata kar open kijiye. `EMP_TEST` se sign in kijiye.
3. `EMP_TEST` ke dashboard par **Annual leave 18, Sick leave 10** aur **Personal leave 6** days available dikhne chahiye.

---

## Step 12A — Test dates nikaaliye

**SQL Workshop → SQL Commands** mein schema `DEV` rakhiye. Ye query paste karke Run kijiye.

```bash
select to_char(trunc(holiday_date, 'IW'), 'YYYY-MM-DD') as start_date,
       to_char(holiday_date, 'YYYY-MM-DD') as test_holiday,
       to_char(trunc(holiday_date, 'IW') + 4, 'YYYY-MM-DD') as end_date
from la_holidays
where holiday_name = 'Staging Wednesday holiday';
```

Query se Monday aur Friday ki dates milengi. Beech ka Wednesday test holiday hai, isliye request **4 working days** ki hogi.

---

## Step 12B — EMP_TEST se leave submit kijiye

1. Employee dashboard par **Request leave** click kijiye.
2. **Leave type** mein **Annual leave** select kijiye.
3. **Start date** aur **End date** mein SQL result ki dates select kijiye.
4. **Reason** mein `Annual leave workflow test` likhiye. Date preview **4 days of leave** dikhaye, phir Submit request click kijiye.
5. **My requests** mein status **Pending** check kijiye. Annual leave card par `14 available, 4 reserved, 0 used` dikhna chahiye.

---

## Step 12C — DEV se approve kijiye

1. Doosre browser session mein **Application 107** ka runtime page `DEV` se kholiye.
2. Left sidebar mein **Team approvals** click kijiye. Agar page pehle se khula tha, refresh kijiye.
3. `EMP_TEST` ki Annual leave request ke saamne `Review` click kijiye.
4. **Approve** click kijiye. Request pending queue se hat jaani chahiye.
5. `EMP_TEST` ka page refresh kijiye. `My requests` mein `Approved` aur Annual leave card par `14 available, 0 reserved, 4 used` dikhna chahiye.

---

### Step 12D — Audit history verify kijiye

**SQL Workshop → SQL Commands** mein ye query run kijiye.

```bash
select r.request_id,
       r.status as current_status,
       e.old_status,
       e.new_status,
       actor.username as action_by
from la_requests r
join la_request_events e on e.request_id = r.request_id
join la_people employee on employee.person_id = r.person_id
join la_people actor on actor.person_id = e.actor_id
where employee.username = 'EMP_TEST'
  and r.reason = 'Annual leave workflow test'
order by e.event_id;
```

**Expected**: Ek hi `REQUEST_ID` ki do rows aayengi. Pehli `PENDING` by `EMP_TEST`, doosri `APPROVED` by `DEV`.
