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