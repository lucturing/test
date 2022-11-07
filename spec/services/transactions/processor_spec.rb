require 'rails_helper'

RSpec.describe Transactions::Processor do
  include ActiveJob::TestHelper
  let(:team) { create(:team) }
  let(:account) { create(:account, team: team) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let!(:card) { create(:card, account: account, status: 'active') }
  let(:t1) { create(:tran, account: account, amount_in_cents: 10_000) }
  let(:t2) { create(:tran, account: account, amount_in_cents: -10_000) }
  let(:transactions) { [t1, t2] }

  let(:subject) do
    described_class.new(account: account, transactions: transactions)
  end

  before do
    user.update(push_new_charges: true)
    partner.update(push_new_charges: true)
    account.users.each(&:reload)
  end

  describe '#new' do
    it 'requires an account and transactions arg' do
      expect { described_class.new }.to raise_error ArgumentError
      expect {
        described_class.new(account: account)
      }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    before do
      allow(account).to receive(:issue_cards).and_return true
      allow_any_instance_of(Transactions::Bureau).to receive(
        :enrich
      ).and_return OpenStruct.new(data: OpenStruct.new)
    end

    it 'calls to update the account timestamps' do
      expect(subject).to receive(:update_account_timestamps)
      subject.process
    end

    it 'calls to handle notifications' do
      expect(subject).to receive(:handle_notifications)
      subject.process
    end

    it 'enriches the transactions' do
      er = Transactions::Enricher.new(transactions: [], account: account)
      expect(er).to receive(:process)
      expect(Transactions::Enricher).to receive(:new).with(
        transactions: [t1, t2],
        account: account
      ).and_return er
      subject.process
    end

    context 'for users in ProductTest v6, variant test_a' do
      let!(:product_test) do
        create :product_test,
               :active,
               scope: :account,
               name: ProductTests::Name::FUNDING_FLOW_V6
      end
      let!(:assignment) do
        create :product_test_assignment,
               participant: account,
               product_test: product_test,
               variant: 'test_a'
      end
      it 'sets the funding FTE seen' do
        expect { subject.process }.to change {
            account.users.map { |u| u.reload.seen_ftes }
          }
          .from([[], []])
          .to([['funding'], ['funding']])
      end

      it 'does not set FTE seen for non-test_a accounts' do
        assignment.update!(variant: 'control')

        expect { subject.process }.to_not(
          change { account.users.map { |u| u.reload.seen_ftes } }.from([[], []])
        )
      end
    end

    context 'for bill payments & check deposits with a memo' do
      let(:transactions) { [t3, t4] }

      let!(:t3) do
        create(
          :tran,
          account: account,
          amount_in_cents: 15_000,
          bill_payment: bill_payment
        )
      end

      let!(:t4) do
        create(
          :tran,
          account: account,
          amount_in_cents: 15_000,
          check_deposit: check_deposit
        )
      end

      let(:bill_payment) do
        create(
          :bill_payment,
          memo: 'wow cooool a bill payment',
          account: account,
          bill:
            create(
              :bill,
              :skip_payment_creation,
              :autopay,
              from: account,
              creator: user
            )
        )
      end

      let(:check_deposit) do
        create(
          :check_deposit,
          tp_id: 'cd-123',
          creator: user,
          memo: 'wow cooool a check',
          account: account
        )
      end

      it 'stores the bill payment memo as a note attached to the tx' do
        expect { subject.process }.to(change { t3.reload.notes.count })

        expect(t3.notes.first).to have_attributes(
          creator: user,
          body: 'wow cooool a bill payment'
        )
      end

      it 'stores the check deposit memo as a note attached to the tx' do
        expect { subject.process }.to(change { t4.reload.notes.count })

        expect(t4.notes.first).to have_attributes(
          creator: user,
          body: 'wow cooool a check'
        )
      end
    end
  end

  describe '#handle_notifications' do
    let(:mutex) { RedisMutex.new(account) }

    it 'does nothing if there is currently a lock on modifying the account' do
      mutex.lock
      expect(Rails.logger).to receive(:error).with(
        "Attempted to handle notifications for Account (#{
          account.id
        }), but could not obtain a lock within 1 second"
      )
      expect { subject.handle_notifications }.to_not change(
                      ActivityEvent,
                      :count
                    )
      mutex.unlock
    end

    it 'creates an activity event for each transaction if the user is enrolled in pushes' do
      partner.team_memberships.update_all(push_new_charges: false)
      account.reload # needed to update the cached users
      expect { subject.handle_notifications }.to change(ActivityEvent, :count)
        .by(2)
      expect(subject.activity_events.map(&:event).uniq).to eq %w[
           new_transaction
         ]
      expect(subject.activity_events.map(&:user).uniq).to eq [user]
      expect(subject.activity_events.map(&:meta).uniq).to match_array(
        [
          { 'id' => t1.id, 'async' => true, 'account_id' => account.id },
          { 'id' => t2.id, 'async' => true, 'account_id' => account.id }
        ]
      )
    end

    it 'creates an activity event for each transaction if the partner is enrolled in pushes' do
      user.team_memberships.update_all(push_new_charges: false)
      account.reload # needed to update the cached users
      expect { subject.handle_notifications }.to change(ActivityEvent, :count)
        .by(2)
      expect(subject.activity_events.map(&:event).uniq).to eq %w[
           new_transaction
         ]
      expect(subject.activity_events.map(&:user).uniq).to eq [partner]
      expect(subject.activity_events.map(&:meta).uniq).to match_array(
        [
          { 'id' => t1.id, 'async' => true, 'account_id' => account.id },
          { 'id' => t2.id, 'async' => true, 'account_id' => account.id }
        ]
      )
    end

    context 'deposit transactions' do
      let(:transactions) do
        [t1, t2, t3, merchant_hold, purchase, potential_transfer_tx]
      end
      let(:counterparty) do
        create :counterparty, creator: user, account: account
      end
      let(:transfer1) do
        create :transfer,
               skip_notifications: true,
               creator: user,
               from: counterparty,
               to: account,
               amount_in_cents: 10_000,
               tp_id: 'xfer-1'
      end

      let(:transfer2) do
        create :transfer,
               skip_notifications: true,
               creator: user,
               from: counterparty,
               to: account,
               amount_in_cents: 20_000,
               tp_id: 'xfer-2'
      end

      let(:transfer3) do
        create :transfer,
               skip_notifications: true,
               creator: user,
               from: account,
               to: counterparty,
               amount_in_cents: 2000,
               tp_id: 'xfer-2'
      end

      let(:t1) do
        create(
          :tran,
          account: account,
          amount_in_cents: 10_000,
          original_name: 'Zeta Ext-transfer',
          transfer: transfer1
        )
      end
      let(:t2) do
        create(
          :tran,
          account: account,
          amount_in_cents: 20_000,
          original_name: 'It is a Zeta external deposit',
          transfer: transfer2
        )
      end

      let(:t3) do
        create(
          :tran,
          account: account,
          amount_in_cents: -2000,
          original_name: 'Transfer to my Secret Bank',
          transfer: transfer3
        )
      end

      let(:merchant_hold) do
        create(
          :tran,
          tp_type: 'hold',
          account: account,
          amount_in_cents: 200,
          original_name: 'Gas station authorization hold release'
        )
      end

      let(:purchase) do
        create(
          :tran,
          account: account,
          amount_in_cents: 4500,
          original_name: 'Sephora'
        )
      end

      let(:potential_transfer_tx) do
        create(
          :tran,
          account: account,
          amount_in_cents: 4500,
          original_name: 'Zeta External ACH Thing'
        )
      end

      it 'sets the transactions account first_ach_deposit_posted_at timestamp if unset' do
        Timecop.freeze(Time.current.beginning_of_minute) do
          expect { subject.handle_notifications }.to change {
              account.reload.first_ach_deposit_posted_at
            }
            .from(nil)
            .to(Time.current)
        end
      end

      it 'creates an event for the first deposit-related transaction if not notified before',
         :aggregate_failures do
        partner.team_memberships.update_all(push_new_charges: false)
        account.reload # needed to update cached users
        expect { subject.handle_notifications }.to change(ActivityEvent, :count)
          .by(5)

        expect(subject.activity_events.map(&:event)).to eq %w[
             new_transaction
             new_transaction
             first_ach_deposit_posted
             deposit_posted
             withdrawal_posted
           ]
      end

      it 'only creates an event for the first deposit-related transaction if not notified before',
         :aggregate_failures do
        partner.team_memberships.update_all(push_new_charges: false)
        account.update(first_ach_deposit_posted_at: Time.current)

        account.users.reload # needed to update cached users

        expect { subject.handle_notifications }.to change(ActivityEvent, :count)
          .by(5)

        expect(subject.activity_events.map(&:event)).to eq %w[
             new_transaction
             new_transaction
             deposit_posted
             deposit_posted
             withdrawal_posted
           ]
      end
    end
  end

  describe '#update_account_timestamps' do
    let!(:t1) do
      create(
        :tran,
        account: account,
        occurred_at: 1.day.ago,
        amount_in_cents: 10_000
      )
    end
    let!(:t2) do
      create(
        :tran,
        account: account,
        occurred_at: Time.current.beginning_of_minute,
        amount_in_cents: -10_000
      )
    end

    context 'a card with transactions' do
      let!(:card) do
        create(
          :card,
          account: account,
          status: 'active',
          last_transaction_at: nil
        )
      end

      let!(:t3) do
        create(:tran, account: account, card: card, amount_in_cents: 15_00)
      end

      it 'updates the last_transaction_at timestamp on card' do
        t1.update(card_id: card.id)
        expect(card.last_transaction_at).to eq nil
        subject.update_account_timestamps
        expect(card.reload.last_transaction_at).to_not eq nil
      end
    end

    it 'triggers the account to mark its first transaction if not set' do
      allow(account).to receive(:issue_cards).and_return true
      expect(subject.account.first_transaction_at).to eq nil
      expect(subject.account).to receive(:mark_first_transaction).with(
        transaction: t1
      )
      subject.update_account_timestamps
    end

    it 'doesnt trigger the account to mark its first if its been set' do
      allow(account).to receive(:issue_cards).and_return true
      account.update(first_transaction_at: 1.day.ago)
      expect(account).to_not receive(:mark_first_transaction)
      subject.update_account_timestamps
    end

    context 'there is a microdeposit credit transaction and funded hasnt been set' do
      let(:transactions) do
        [
          create(
            :tran,
            account: account,
            occurred_at: 1.day.ago,
            amount_in_cents: 99
          ),
          create(
            :tran,
            account: account,
            occurred_at: 1.day.ago,
            amount_in_cents: 15
          ),
          create(
            :tran,
            account: account,
            occurred_at: 1.day.ago,
            amount_in_cents: -6
          )
        ]
      end

      it 'doesnt mark account funded or record an event' do
        allow(account).to receive(:issue_cards).and_return true

        expect { subject.update_account_timestamps }.to_not(
          change { account.reload.initially_funded_at }.from(nil)
        )

        [user.reload, partner.reload].map do |u|
          expect(u.analytics_events.count).to eq 0
          expect(u.analytics_events.last).to be_nil
        end
      end
    end

    it 'marks the account funded and records an event if there is a credit transaction and funded hasnt been set' do
      allow(account).to receive(:issue_cards).and_return true
      expect(account.initially_funded_at).to eq nil
      subject.update_account_timestamps
      expect(account.reload.initially_funded_at).to_not eq nil
      [user.reload, partner.reload].map do |u|
        expect(u.analytics_events.count).to eq 1
        evt = u.analytics_events.last
        expect(evt.name).to eq 'account-activated'
        expect(evt.data).to eq({ 'amount' => '100.00' })
        expect(evt.source).to eq 'ruby'
        expect(evt.target).to eq 'mixpanel'
      end
    end

    it 'calls to issue cards if the account is first funded' do
      expect(account.initially_funded_at).to eq nil
      expect(account).to receive(:issue_cards)
      subject.update_account_timestamps
    end

    it 'doesnt change the account funded and event if the account is already funded' do
      t = Time.current.beginning_of_minute
      account.update(initially_funded_at: t)
      orig_count = AnalyticsEvent.count
      subject.update_account_timestamps
      expect(AnalyticsEvent.count).to eq orig_count
      expect(account.reload.initially_funded_at).to eq t
    end
  end

  context 'virtual card limits' do
    before do
      allow(account).to receive(:issue_cards).and_return true
      allow_any_instance_of(Transactions::Bureau).to receive(
        :enrich
      ).and_return OpenStruct.new(data: OpenStruct.new)
    end

    context 'account is not yet funded' do
      context 'direct deposit txes come in' do
        let!(:t1) do
          create(
            :tran,
            account: account,
            occurred_at: 1.day.ago,
            amount_in_cents: 10_000,
            direct_deposit: true
          )
        end

        it 'triggers an upserter job immediately' do
          expect { subject.process }.to have_enqueued_job(
            Limits::UpdateVirtualCardLimitJob
          ).with(account_id: account.id)
        end
      end

      context 'account gets funded w/o DD' do
        let!(:t1) do
          create(
            :tran,
            account: account,
            occurred_at: 1.day.ago,
            amount_in_cents: 10_000,
            direct_deposit: false
          )
        end

        it 'schedules an upserter job for tomorrow' do
          Timecop.freeze(Time.current.beginning_of_minute) do
            expect { subject.process }.to have_enqueued_job(
                Limits::UpdateVirtualCardLimitJob
              )
              .with(account_id: account.id)
              .at(12.hours.from_now)
          end
        end
      end

      context 'account does not get funded' do
        let(:transactions) { [t2] }

        it 'does not schedule an upserter job' do
          expect { subject.process }.to_not(
            have_enqueued_job(Limits::UpdateVirtualCardLimitJob)
          )
        end
      end
    end

    context 'account is already funded' do
      let!(:t1) do
        create(
          :tran,
          account: account,
          occurred_at: 1.day.ago,
          amount_in_cents: 10_000,
          direct_deposit: true
        )
      end

      before { account.update(initially_funded_at: Time.current) }
      it 'does not schedule an upserter job' do
        expect { subject.process }.to_not(
          have_enqueued_job(Limits::UpdateVirtualCardLimitJob)
        )
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
