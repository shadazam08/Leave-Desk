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