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