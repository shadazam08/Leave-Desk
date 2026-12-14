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
