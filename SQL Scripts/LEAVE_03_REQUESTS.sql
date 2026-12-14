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
