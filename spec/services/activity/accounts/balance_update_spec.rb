require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::BalanceUpdate do
  let(:user) { create(:user) }
  let(:partner) { create(:user) }
  let!(:user_token) { create(:device_token, user: user) }
  let!(:partner_token) { create(:device_token, user: partner) }

  let(:team) { create(:team, name: 'Honeybadgers') }
  let(:other_team) { create(:team, name: 'Old Team') }
  let!(:joint) do
    create(
      :account,
      team: team,
      owners: [user, partner],
      last_balance_updates_at: Time.current,
      last_available_balance: 100_00,
      last_current_balance: 100_00
    )
  end
  let!(:closed) do
    create(
      :account,
      closed_at: Time.current,
      team: other_team,
      owners: [user, create(:user)],
      last_balance_updates_at: Time.current,
      last_available_balance: 100_00,
      last_current_balance: 100_00
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'balance_update',
      meta: {
        force_realtime: false
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  before do
    user.update(first_name: 'Simon')
    allow_any_instance_of(Account).to receive(:update_from_tp)
  end

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Accounts::BalanceUpdate::EVENT).to eq 'balance_update'
    end
  end

  describe '#process_async' do
    it 'enqueues a job' do
      expect(Activity::AsyncProcessJob).to receive(:perform_later).with(
        activity_event_id: event.id
      )
      subject.process_async
    end
  end

  describe '#process' do
    context 'user with a single team and account with available_to_spend balance preference' do
      before do
        user.team_memberships.update_all(
          balance_preference: User::BALANCE_PREFERENCES.AVAILABLE_TO_SPEND
        )
        user.reload
      end
      context 'and the account is healthy' do
        it 'creates the proper notification' do
          expect { subject.process }.to change(PushEvent, :count).by(1)
          expect(subject.push_events.last).to have_attributes(
            user: user,
            event: 'balance_update',
            title: "#{subject.send(:todays_greeting)} Simon",
            body: 'Your available to spend balance is $100.00.'
          )
        end
      end

      context 'and the account has a low bill reserve' do
        let!(:bill) do
          create(
            :bill,
            reserve_mode: Bill.reserve_modes[:manual],
            frequency: 'monthly',
            day_one: Date.tomorrow.day,
            starts_on: Date.today,
            amount_in_cents: 120_00,
            creator: user
          )
        end
        let!(:other_bill) do
          create(
            :bill,
            reserve_mode: Bill.reserve_modes[:manual],
            frequency: 'monthly',
            day_one: Date.tomorrow.day,
            starts_on: Date.today,
            amount_in_cents: 120_00,
            creator: user
          ).tap { |b| b.bill_reserve.update(balance_in_cents: 400_00) }
        end

        it 'creates the proper notification' do
          expect { subject.process }.to change(PushEvent, :count).by(1)
          expect(subject.push_events.last).to have_attributes(
            user: user,
            event: 'low_bill_reserve_update',
            title: 'Action Recommended: Low bill reserve 🚨',
            body:
              "We estimate your #{bill.next_unpaid_due_date.to_fs(:month_and_day)} #{bill.name} bill on Team Honeybadgers will be short. Tap to add funds."
          )
        end

        context 'user notified recently' do
          let(:cache) do
            Caching::SimpleValue.new("low_balance_alerted.#{joint.id}")
          end
          before { cache.set(true) }

          it 'does not create a new notification' do
            expect { subject.process }.to_not change(PushEvent, :count)
            expect(subject.push_events.map(&:event)).to_not(
              include('low_bill_reserve_update')
            )
          end
        end

        context 'with multiple underfunded bills' do
          let!(:other_bill) do
            create(
              :bill,
              reserve_mode: Bill.reserve_modes[:manual],
              frequency: 'monthly',
              day_one: Date.tomorrow.day,
              starts_on: Date.today,
              amount_in_cents: 120_00,
              creator: user
            )
          end

          it 'creates the proper notification' do
            expect { subject.process }.to change(PushEvent, :count).by(1)
            expect(subject.push_events.last).to have_attributes(
              user: user,
              event: 'low_bill_reserve_update',
              title: 'Action Recommended: Low bill reserve 🚨',
              body:
                'Based on our analysis, Team Honeybadgers might be short on a few bill payments. Tap for more info.'
            )
          end
        end
      end

      context 'and the account has a low balance' do
        before do
          joint.update(
            last_available_balance: 39_99,
            last_current_balance: 39_99
          )
        end

        it 'creates the proper notification' do
          expect { subject.process }.to change(PushEvent, :count).by(1)
          expect(subject.push_events.last).to have_attributes(
            user: user,
            event: 'low_balance_update',
            title: '⚠️ Low Balance Alert',
            body:
              "Team Honeybadgers' balance is under $40. Top up your account."
          )
        end
      end
    end

    context 'user with an ind. account and a joint account' do
      before do
        user.team_memberships.update_all(
          balance_preference: User::BALANCE_PREFERENCES.AVAILABLE_TO_SPEND
        )
      end
      let(:solo_team) { create(:team, name: "It's a-me!") }
      let!(:individual) do
        create(
          :account,
          account_type: 'individual',
          team: solo_team,
          owners: [user],
          last_balance_updates_at: Time.current,
          last_available_balance: 200_00,
          last_current_balance: 200_00
        )
      end
      before do
        individual.team.team_memberships.update_all(
          balance_preference: User::BALANCE_PREFERENCES.AVAILABLE_TO_SPEND
        )
      end

      context 'and the joint is healthy and the individual is healthy' do
        it 'creates the proper notification' do
          expect { subject.process }.to change(PushEvent, :count).by(1)
          expect(subject.push_events.count).to eq 1

          expect(subject.push_events.last).to have_attributes(
            user: user,
            event: 'balance_update',
            title: "#{subject.send(:todays_greeting)} Simon",
            body: <<~BODY.chomp
              Here are your balance updates:
              Honeybadgers available to spend: $100.00
              It's a-me! available to spend: $200.00
            BODY
          )
        end

        context 'and one account has the default balance preference' do
          before do
            individual.team.team_memberships.update_all(
              balance_preference: User::BALANCE_PREFERENCES.BALANCE
            )
          end

          it 'creates the proper notification' do
            expect { subject.process }.to change(PushEvent, :count).by(1)
            expect(subject.push_events.count).to eq 1

            expect(subject.push_events.last).to have_attributes(
              user: user,
              event: 'balance_update',
              title: "#{subject.send(:todays_greeting)} Simon",
              body: <<~BODY.chomp
                Here are your balance updates:
                Honeybadgers available to spend: $100.00
                It's a-me! balance: $200.00
              BODY
            )
          end
        end
      end

      context 'and the joint is healthy and the individual is low' do
        before { individual.update(last_available_balance: 20_00) }

        it 'creates the proper notification' do
          expect { subject.process }.to change(PushEvent, :count).by(2)
          expect(subject.push_events.count).to eq 2
          ind =
            subject.push_events.select do |p|
              p.meta['account_id'] == individual.id
            end[
              0
            ]
          jt = subject.push_events.select { |p| p.meta['account_id'].nil? }[0]
          expect(ind).to have_attributes(
            user: user,
            event: 'low_balance_update',
            title: '⚠️ Low Balance Alert',
            body:
              "Your personal account's balance is under $40. Top up your account."
          )
          expect(jt).to have_attributes(
            user: user,
            event: 'balance_update',
            title: "#{subject.send(:todays_greeting)} Simon",
            body: 'Your available to spend balance is $100.00.'
          )
        end
      end

      context 'and the joint is healthy and the individual is low bill reserve' do
        let!(:bill) do
          create(
            :bill,
            reserve_mode: Bill.reserve_modes[:manual],
            frequency: 'monthly',
            day_one: Date.tomorrow.day,
            starts_on: Date.today,
            amount_in_cents: 220_00,
            account: individual,
            creator: user
          )
        end
        let!(:other_bill) do
          create(
            :bill,
            reserve_mode: Bill.reserve_modes[:manual],
            frequency: 'monthly',
            day_one: Date.tomorrow.day,
            starts_on: Date.today,
            amount_in_cents: 120_00,
            account: individual,
            creator: user
          ).tap { |b| b.bill_reserve.update(balance_in_cents: 400_00) }
        end

        it 'creates the proper notification' do
          expect { subject.process }.to change(PushEvent, :count).by(2)
          expect(subject.push_events.count).to eq 2
          ind =
            subject.push_events.select do |p|
              p.meta['account_id'] == individual.id
            end[
              0
            ]
          jt = subject.push_events.select { |p| p.meta['account_id'].nil? }[0]
          expect(ind).to have_attributes(
            user: user,
            event: 'low_bill_reserve_update',
            title: 'Action Recommended: Low bill reserve 🚨',
            body:
              "We estimate your #{bill.next_unpaid_due_date.to_fs(:month_and_day)} #{bill.name} bill on your personal account will be short. Tap to add funds."
          )
          expect(jt).to have_attributes(
            user: user,
            event: 'balance_update',
            title: "#{subject.send(:todays_greeting)} Simon",
            body: 'Your available to spend balance is $100.00.'
          )
        end

        context 'with multiple underfunded bills' do
          let!(:other_bill) do
            create(
              :bill,
              reserve_mode: Bill.reserve_modes[:manual],
              frequency: 'monthly',
              day_one: Date.tomorrow.day,
              starts_on: Date.today,
              amount_in_cents: 120_00,
              account: individual,
              creator: user
            )
          end

          it 'creates the proper notification' do
            expect { subject.process }.to change(PushEvent, :count).by(2)
            expect(subject.push_events.count).to eq 2
            ind =
              subject.push_events.select do |p|
                p.meta['account_id'] == individual.id
              end[
                0
              ]
            jt = subject.push_events.select { |p| p.meta['account_id'].nil? }[0]
            expect(ind).to have_attributes(
              user: user,
              event: 'low_bill_reserve_update',
              title: 'Action Recommended: Low bill reserve 🚨',
              body:
                'Based on our analysis, your personal account might be short on a few bill payments. Tap for more info.'
            )
            expect(jt).to have_attributes(
              user: user,
              event: 'balance_update',
              title: "#{subject.send(:todays_greeting)} Simon",
              body: 'Your available to spend balance is $100.00.'
            )
          end
        end
      end

      context 'and the joint is healthy and the individual is overdrawn' do
        before { individual.update(last_available_balance: -10) }

        it 'creates the proper notification' do
          expect { subject.process }.to change(PushEvent, :count).by(2)
          expect(subject.push_events.count).to eq 2
          ind =
            subject.push_events.select do |p|
              p.meta['account_id'] == individual.id
            end[
              0
            ]
          jt = subject.push_events.select { |p| p.meta['account_id'].nil? }[0]
          expect(ind).to have_attributes(
            user: user,
            event: 'overdrawn_reminder',
            title: '⚠️ Alert: Negative account balance',
            body:
              'Please transfer $0.10 into your account to bring your account positive. If you need help, message your Concierge.'
          )
          expect(jt).to have_attributes(
            user: user,
            event: 'balance_update',
            title: "#{subject.send(:todays_greeting)} Simon",
            body: 'Your available to spend balance is $100.00.'
          )
        end
      end
    end
  end
end
