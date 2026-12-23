-- Boundary-value checks for the database's real domain thresholds.
-- Run by tests/run.sh after access_rules.sql, on the same throwaway Postgres.
\set ON_ERROR_STOP on
\set QUIET on

insert into auth.users (id) values
  ('dddddddd-0000-0000-0000-000000000004'),
  ('eeeeeeee-0000-0000-0000-000000000005'),
  ('ffffffff-0000-0000-0000-000000000006'),
  ('11111111-0000-0000-0000-000000000007'),
  ('22222222-0000-0000-0000-000000000008');

-- Same helper as access_rules.sql: this file runs in its own psql session.
create or replace function pg_temp.try_as(user_id text, label text, statement text, expect text) returns void language plpgsql as $$
declare outcome text; affected bigint;
begin
  begin
    perform set_config('request.jwt.claim.sub', user_id, true);
    execute 'set local role ' || case when user_id = '' then 'anon' else 'authenticated' end;
    execute statement;
    get diagnostics affected = row_count;
    outcome := 'ok:' || affected;
  exception when others then
    outcome := 'error:' || sqlerrm;
  end;
  reset role;
  if outcome like expect then raise notice 'PASS  %  (%)', label, outcome;
  else raise exception 'FAIL  %  expected % got %', label, expect, outcome; end if;
end $$;

\set D '''dddddddd-0000-0000-0000-000000000004'''
\set E '''eeeeeeee-0000-0000-0000-000000000005'''
\set F '''ffffffff-0000-0000-0000-000000000006'''
\set G '''11111111-0000-0000-0000-000000000007'''
\set H '''22222222-0000-0000-0000-000000000008'''

-- Pet names: 1 and 20 characters are allowed; 0 and 21 are not.
select pg_temp.try_as(:D, 'an empty pet name is refused', $$select public.create_pet('','dog','EUR','Sofia','Mama')$$, 'error:%pets_name_check%');
select pg_temp.try_as(:D, 'a 21-letter pet name is refused', $$select public.create_pet('123456789012345678901','dog','EUR','Sofia','Mama')$$, 'error:%pets_name_check%');
select pg_temp.try_as(:D, 'a 20-letter pet name is accepted', $$select public.create_pet('12345678901234567890','dog','EUR','Sofia','Mama')$$, 'ok:1');

select id as pet_d from public.pets where name = '12345678901234567890' \gset
select id as parent_d from public.parents where user_id = :D \gset
select invite_code as code_d from public.pets where id = :'pet_d' \gset

-- Parent names: 1 and 12 characters are allowed; 0 and 13 are not.
select pg_temp.try_as(:D, 'a parent name of 12 letters is accepted', format($$update public.parents set name = '123456789012' where id = '%s'$$, :'parent_d'), 'ok:1');
select pg_temp.try_as(:D, 'a parent name of 13 letters is refused', format($$update public.parents set name = '1234567890123' where id = '%s'$$, :'parent_d'), 'error:%parents_name_check%');
select pg_temp.try_as(:D, 'an empty parent name is refused', format($$update public.parents set name = '' where id = '%s'$$, :'parent_d'), 'error:%parents_name_check%');
select pg_temp.try_as(:D, 'a nickname of 12 letters is accepted', format($$update public.parents set nickname = '123456789012' where id = '%s'$$, :'parent_d'), 'ok:1');
select pg_temp.try_as(:D, 'a nickname of 13 letters is refused', format($$update public.parents set nickname = '1234567890123' where id = '%s'$$, :'parent_d'), 'error:%parents_nickname_check%');

-- Invite codes: join uses the cleaned code; 5 or 7 characters cannot match a 6-character code.
select pg_temp.try_as(:E, 'a 5-character invite code is refused', $$select public.join_pet('ABC12','Marco','Papa')$$, 'error:invite_not_found');
select pg_temp.try_as(:E, 'a 7-character invite code is refused', $$select public.join_pet('ABC1234','Marco','Papa')$$, 'error:invite_not_found');
select format($$select public.join_pet('%s','Marco','Papa')$$, :'code_d') as join_d \gset
select pg_temp.try_as(:E, 'the second parent joins with the 6-character code', :'join_d', 'ok:1');
select pg_temp.try_as(:F, 'a third parent is refused once two seats are filled', :'join_d', 'error:family_full');
select pg_temp.try_as(:D, 'the family still has exactly two parents', $q$do $do$ begin if (select count(*) from public.parents where pet_id = (select id from public.pets where name = '12345678901234567890')) <> 2 then raise exception 'count'; end if; end $do$$q$, 'ok:%');

-- Expense amounts: 1 and 10000000 cents are allowed; 0 and 10000001 are not.
select pg_temp.try_as(:D, 'one cent is accepted', format($$insert into public.expenses (pet_id, parent_id, category, amount_cents, owed_cents) values ('%s','%s','food',1,0)$$, :'pet_d', :'parent_d'), 'ok:1');
select pg_temp.try_as(:D, 'zero cents is refused', format($$insert into public.expenses (pet_id, parent_id, category, amount_cents, owed_cents) values ('%s','%s','food',0,0)$$, :'pet_d', :'parent_d'), 'error:%expenses_amount_cents_check%');
select pg_temp.try_as(:D, 'the maximum amount is accepted', format($$insert into public.expenses (pet_id, parent_id, category, amount_cents, owed_cents) values ('%s','%s','food',10000000,0)$$, :'pet_d', :'parent_d'), 'ok:1');
select pg_temp.try_as(:D, 'one cent over the maximum is refused', format($$insert into public.expenses (pet_id, parent_id, category, amount_cents, owed_cents) values ('%s','%s','food',10000001,0)$$, :'pet_d', :'parent_d'), 'error:%expenses_amount_cents_check%');
select pg_temp.try_as(:D, 'a share of zero is accepted', format($$insert into public.expenses (pet_id, parent_id, category, amount_cents, owed_cents) values ('%s','%s','toys',900,0)$$, :'pet_d', :'parent_d'), 'ok:1');
select pg_temp.try_as(:D, 'a share equal to the amount is accepted', format($$insert into public.expenses (pet_id, parent_id, category, amount_cents, owed_cents) values ('%s','%s','toys',900,900)$$, :'pet_d', :'parent_d'), 'ok:1');
select pg_temp.try_as(:D, 'a share one cent over the amount is refused', format($$insert into public.expenses (pet_id, parent_id, category, amount_cents, owed_cents) values ('%s','%s','toys',900,901)$$, :'pet_d', :'parent_d'), 'error:%expenses_owed_cents_check%');

-- Push tokens: 64 and 200 hex characters are allowed; 63 and 201 are not.
select pg_temp.try_as(:D, 'a 63-character token is refused', $$select public.save_device_token(repeat('ab', 31) || 'a', 'sandbox')$$, 'error:%device_tokens_token_check%');
select pg_temp.try_as(:D, 'a 64-character token is accepted', $$select public.save_device_token(repeat('ab', 32), 'sandbox')$$, 'ok:1');
select pg_temp.try_as(:D, 'a 200-character token is accepted', $$select public.save_device_token(repeat('cd', 100), 'sandbox')$$, 'ok:1');
select pg_temp.try_as(:D, 'a 201-character token is refused', $$select public.save_device_token(repeat('cd', 100) || 'e', 'sandbox')$$, 'error:%device_tokens_token_check%');

-- Photos: the bucket keeps a 5 MiB ceiling.
do $$ begin
  if (select file_size_limit from storage.buckets where id = 'photos') <> 5242880 then
    raise exception 'FAIL photo size limit';
  end if;
  raise notice 'PASS  photo uploads stay capped at 5 MiB';
end $$;

-- Currency codes stay three capital letters.
select pg_temp.try_as(:D, 'a two-letter currency is refused', $$update public.pets set currency_code = 'EU'$$, 'error:%pets_currency_code_check%');
select pg_temp.try_as(:D, 'a four-letter currency is refused', $$update public.pets set currency_code = 'EURO'$$, 'error:%pets_currency_code_check%');
select pg_temp.try_as(:D, 'a three-letter currency is accepted', $$update public.pets set currency_code = 'USD'$$, 'ok:1');

-- A second family, so the remaining parent-name create path can be tried at the limit.
select pg_temp.try_as(:G, 'a one-letter parent name can create a pet', $$select public.create_pet('Mochi','cat','EUR','A','B')$$, 'ok:1');
select pg_temp.try_as(:H, 'a 13-letter parent name cannot join', format($$select public.join_pet('%s','1234567890123','Papa')$$, (select invite_code from public.pets where name = 'Mochi')), 'error:%parents_name_check%');
select pg_temp.try_as(:H, 'a 12-letter parent name can join', format($$select public.join_pet('%s','123456789012','Papa')$$, (select invite_code from public.pets where name = 'Mochi')), 'ok:1');

do $$ begin
  if (select invite_code from public.pets where name = '12345678901234567890') !~ '^[A-HJKMNP-Z2-9]{6}$' then
    raise exception 'FAIL invite code shape';
  end if;
  raise notice 'PASS  generated invite codes stay 6 characters from the safe alphabet';
end $$;
