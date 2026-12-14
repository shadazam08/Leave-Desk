select object_type, status
from user_objects
where object_name = 'LA_LEAVE_API'
  and object_type in ('PACKAGE', 'PACKAGE BODY')
order by object_type;



select type, line, position, text
from user_errors
where name = 'LA_LEAVE_API'
  and attribute = 'ERROR'
order by type, sequence;



select object_type, status
from user_objects
where object_name = 'LA_APEX_ENDPOINT'
  and object_type in ('PACKAGE', 'PACKAGE BODY')
order by object_type;


select type, line, position, text
from user_errors
where name = 'LA_APEX_ENDPOINT'
  and attribute = 'ERROR'
order by type, sequence;

-- LEAVE_06_TEST_DATA
select p.username,
       p.role_code,
       m.username as manager_username
from la_people p
left join la_people m on m.person_id = p.manager_id
order by p.username;


select p.username,
       p.role_code,
       m.username as manager_username
from la_people p
left join la_people m on m.person_id = p.manager_id
where p.username in ('DEV', 'EMP_TEST')
order by p.username;