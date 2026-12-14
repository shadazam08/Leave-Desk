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