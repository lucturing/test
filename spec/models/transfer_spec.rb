# == Schema Information
#
# Table name: transfers
#
#  id                                     :bigint           not null, primary key
#  amount_in_cents                        :integer          not null
#  bypass_account_locked                  :boolean          default(FALSE)
#  bypass_ach_limit                       :boolean          default(FALSE), not null
#  cancelation_code                       :string
#  canceled_at                            :datetime
#  canceled_by_user                       :boolean          default(FALSE)
#  check_number                           :string
#  cleared_at                             :datetime
#  completion_estimate                    :date
#  context                                :string           default("transfer"), not null
#  counterparty_notified_at               :datetime
#  creator_type                           :string           not null
#  effective_date                         :date
#  error_message                          :string
#  fraud_risk_status                      :string
#  from_balance_in_cents_at_processing    :integer
#  from_type                              :string           not null
#  idempotency_key                        :string           not null
#  include_full_available_account_balance :boolean
#  is_account_funding_transfer            :boolean          default(FALSE), not null
#  is_bill_reserve_funding_transfer       :boolean          default(FALSE), not null
#  limit_type                             :string
#  memo                                   :string
#  notes                                  :text
#  process_now                            :boolean          default(FALSE), not null
#  process_on                             :date
#  processed_at                           :datetime
#  provider                               :string           not null
#  reminder_sent_at                       :datetime
#  require_balance_check                  :boolean          default(FALSE), not null
#  retry_on_cancel                        :boolean          default(FALSE), not null
#  scheduled_settlement                   :datetime
#  service                                :string           not null
#  source_ownership_overrider_type        :string
#  source_type                            :string
#  status                                 :string           default("hold"), not null
#  to_type                                :string           not null
#  tp_error                               :string
#  transaction_appeared_at                :datetime
#  wire_approval_reason                   :text
#  created_at                             :datetime         not null
#  updated_at                             :datetime         not null
#  account_id                             :integer
#  approved_by_id                         :integer
#  batch_tracker_id                       :integer
#  creator_id                             :integer          not null
#  from_id                                :integer          not null
#  original_transfer_id                   :integer
#  recurring_transfer_id                  :integer
#  root_adjustment_id                     :integer
#  source_id                              :integer
#  source_ownership_overrider_id          :integer
#  to_id                                  :integer          not null
#  tp_id                                  :string
#  zeta_payee_id                          :integer
#
# Indexes
#
#  index_transfers_on_account_id                   (account_id)
#  index_transfers_on_canceled_at                  (canceled_at)
#  index_transfers_on_context                      (context)
#  index_transfers_on_counterparty_notified_at     (counterparty_notified_at)
#  index_transfers_on_creator_id_and_creator_type  (creator_id,creator_type)
#  index_transfers_on_fraud_risk_status            (fraud_risk_status)
#  index_transfers_on_from_id_and_from_type        (from_id,from_type)
#  index_transfers_on_idempotency_key              (idempotency_key) UNIQUE
#  index_transfers_on_limit_type                   (limit_type)
#  index_transfers_on_original_transfer_id         (original_transfer_id) UNIQUE
#  index_transfers_on_process_on                   (process_on)
#  index_transfers_on_processed_at                 (processed_at)
#  index_transfers_on_provider                     (provider)
#  index_transfers_on_recurring_transfer_id        (recurring_transfer_id)
#  index_transfers_on_root_adjustment_id           (root_adjustment_id) UNIQUE
#  index_transfers_on_source_type_and_source_id    (source_type,source_id)
#  index_transfers_on_status                       (status)
#  index_transfers_on_to_id_and_to_type            (to_id,to_type)
#  index_transfers_on_tp_id                        (tp_id)
#  index_transfers_on_transaction_appeared_at      (transaction_appeared_at)
#

require 'rails_helper'
require 'support/shared_examples/a_payment_digestable_model'

RSpec.describe Transfer, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end
  let(:cp) { create(:counterparty, creator: user) }
  let(:recurring) do
    create(
      :recurring_transfer,
      from: goal,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      frequency: 'monthly',
      day_one: 1
    )
  end

  let(:subject) do
    create(
      :transfer,
      from: goal,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      process_on: Date.current,
      service: Transfer::DEFAULT_SERVICE,
      account: account
    )
  end

  it_behaves_like(
    'a payment_digestable model',
    paysomeone_context: PaySomeone::Query::CONTEXT
  )

  describe 'model callbacks' do
    let(:new_account) { create :account }
    let(:new_transfer) do
      build(
        :transfer,
        creator: user,
        to: new_account,
        from: account,
        creator: user,
        amount_in_cents: 10_000,
        process_on: Date.current,
        service: Transfer::DEFAULT_SERVICE,
        account: new_account
      )
    end

    describe 'after_create' do
      it 'sets "has_has_transfer" to true on parent account' do
        expect { expect(new_transfer.save).to be true }.to change {
            new_account.reload.has_had_transfer?
          }
          .from(false)
          .to(true)
      end
    end
  end

  describe '#set_is_account_funding_transfer' do
    it 'sets the value to true if its the first transfer for the account from a counterparty' do
      xfer =
        create(
          :transfer,
          from: cp,
          to: account,
          creator: user,
          amount_in_cents: 100
        )
      expect(xfer.is_account_funding_transfer).to eq true
    end

    it 'sets the value to true if its not the first transfer for the account but first from a counterparty' do
      expect(subject.persisted?).to eq true
      expect(subject.is_account_funding_transfer).to eq false
      xfer =
        create(
          :transfer,
          from: cp,
          to: account,
          creator: user,
          amount_in_cents: 100
        )
      expect(xfer.is_account_funding_transfer).to eq true
    end

    it 'sets the value to false if its not the first transfer from a counterparty' do
      xfer =
        create(
          :transfer,
          from: cp,
          to: account,
          creator: user,
          amount_in_cents: 100
        )
      expect(xfer.is_account_funding_transfer).to eq true
      xfer2 =
        create(
          :transfer,
          from: cp,
          to: account,
          creator: user,
          amount_in_cents: 100
        )
      expect(xfer2.is_account_funding_transfer).to eq false
    end
  end

  describe '#set_retry_on_cancel' do
    it 'is false for non initial funding transfers' do
      expect(subject.retry_on_cancel).to eq false
    end

    it 'is true for initial funding transfers' do
      xfer =
        create(
          :transfer,
          from: cp,
          to: account,
          creator: user,
          amount_in_cents: 100
        )
      expect(xfer.is_account_funding_transfer).to eq true
      expect(xfer.retry_on_cancel).to eq true
    end
  end

  describe '#cancel!' do
    let(:subject) do
      create(
        :transfer,
        from: from,
        to: to,
        creator: user,
        amount_in_cents: 100_00,
        process_on: Date.current,
        service: Transfer::DEFAULT_SERVICE,
        account: account
      )
    end
    let(:from) { create :counterparty, :ach, creator: user }
    let(:to) { account }

    it 'cancels the transfer' do
      expect { subject.cancel! }.to(
        change { subject.reload.canceled_at? }.from(false).to(true)
      )
    end

    context 'first funding transfer by user' do
      it 'cancels the transfer' do
        expect { subject.cancel!(by_user: true) }.to(
          change { subject.reload.canceled_at? }.from(false).to(true)
        )
      end

      it 'creates an activity event' do
        expect { subject.cancel!(by_user: true) }.to(
          change do
            user
              .activity_events
              .where(event: Activity::Accounts::FundingTransferCanceled::EVENT)
              .count
          end.by(1)
        )
      end

      context 'account already funded' do
        before { account.update(initially_funded_at: Time.current) }
        it 'does not create an activity event' do
          expect { subject.cancel!(by_user: true) }.to_not(
            change do
              user
                .activity_events
                .where(
                  event: Activity::Accounts::FundingTransferCanceled::EVENT
                )
                .count
            end
          )
        end
      end

      context 'not canceled by user' do
        it 'does not create an activity event' do
          expect { subject.cancel!(by_user: false) }.to_not(
            change do
              user
                .activity_events
                .where(
                  event: Activity::Accounts::FundingTransferCanceled::EVENT
                )
                .count
            end
          )
        end
      end

      context 'not the only funding transfer' do
        let!(:other_xfer) do
          create(
            :transfer,
            from: from,
            to: to,
            creator: user,
            amount_in_cents: 50_00,
            process_on: Date.current,
            service: Transfer::DEFAULT_SERVICE,
            account: account
          )
        end

        it 'does not create an activity event' do
          expect { subject.cancel!(by_user: true) }.to_not(
            change do
              user
                .activity_events
                .where(
                  event: Activity::Accounts::FundingTransferCanceled::EVENT
                )
                .count
            end
          )
        end
      end

      context 'retrying cancelation that was by the system' do
        it 'doesnt call the retrier if the transfer doesnt want it' do
          subject.retry_on_cancel = false
          expect(Transfers::CanceledRetrier).to_not receive(:new)
          subject.cancel!(by_user: false)
        end

        it 'doesnt call the retrier if the transfer wants it but a user does the cancelation' do
          subject.retry_on_cancel = true
          expect(Transfers::CanceledRetrier).to_not receive(:new)
          subject.cancel!(by_user: true)
        end

        it 'calls the retrier if the transfer wants to be retried' do
          subject.update(retry_on_cancel: true)
          cr = Transfers::CanceledRetrier.new(transfer: subject)
          expect(cr).to receive(:process)
          expect(Transfers::CanceledRetrier).to receive(:new).with(
            transfer: subject
          ).and_return cr
          subject.cancel!(by_user: false)
        end
      end
    end
  end

  describe '#set_wire_service' do
    it 'is called on create' do
      xfer =
        build(
          :transfer,
          from: goal,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current,
          service: Transfer::DEFAULT_SERVICE,
          account: account
        )
      expect(xfer).to receive(:set_wire_service)
      xfer.save
    end

    it 'overwrites the service for wires' do
      cp.update(payment_method: 'wire')
      xfer =
        build(
          :transfer,
          from: account,
          to: cp,
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current,
          account: account,
          service: 'sameday'
        )
      xfer.save
      expect(xfer.service).to eq 'on-demand'
    end
  end

  describe '#ensure_provider_and_limit' do
    it 'is called on create' do
      xfer =
        build(
          :transfer,
          from: goal,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current,
          service: Transfer::DEFAULT_SERVICE,
          account: account
        )
      expect(xfer).to receive(:ensure_provider_and_limit)
      xfer.save
    end

    it 'is called on future saves' do
      expect(subject).to receive(:ensure_provider_and_limit)
      subject.update(process_on: 1.day.from_now)
    end

    it 'does nothing if the provider is set and is valid' do
      expect(subject.provider).to eq 'zeta_book'
      expect { subject.ensure_provider_and_limit }.to_not change(
                      subject,
                      :provider
                    )
    end

    it 'records an error if the transfer tries to change providers' do
      expect { subject.update(from: cp) }.to change(ErrorLog, :count).by(1)
      error = ErrorLog.find_by(source: subject)
      expect(error.location).to eq 'Transfer#ensure_provider_and_limit'
      expect(
        error.message
      ).to eq "Transfer #{subject.id} is trying to change providers"
      expect(error.data).to eq(
        {
          'id' => subject.id,
          'provider' => 'zeta_book',
          'derived_provider' => 'ach'
        }
      )
    end

    context 'limit type' do
      let(:account2) { create(:account) }
      let(:xfer) do
        build(
          :transfer,
          from: goal,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current,
          service: Transfer::DEFAULT_SERVICE,
          account: account
        )
      end

      it 'sets the limit based on the deriver' do
        expect(Transfers::LimitTypeDeriver).to receive(:which_for).with(
          xfer
        ).and_return 'ach_debit'
        expect { xfer.ensure_provider_and_limit }.to change(xfer, :limit_type)
          .from(nil)
          .to('ach_debit')
      end
    end
  end

  describe '#ach_pull?' do
    subject do
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        process_on: Date.current,
        processed_at: Time.now.utc,
        service: Transfer::DEFAULT_SERVICE,
        completion_estimate: 2.days.from_now,
        status: 'sent'
      )
    end
    it 'is true for incoming ACH from a counterparty' do
      expect(subject.ach_pull?).to eq true
    end

    it 'is false for incoming non-ACH' do
      subject.from = goal
      expect(subject.ach_pull?).to eq false
    end

    it 'is false for outgoing ACH' do
      subject.from = account
      subject.to = cp
      expect(subject.ach_pull?).to eq false
    end
  end

  describe '#eligible_for_retry?' do
    it 'returns false if sent' do
      subject.status = 'sent'
      expect(subject.eligible_for_retry?).to eq false
    end

    it 'returns false for hold' do
      subject.status = 'hold'
      expect(subject.eligible_for_retry?).to eq false
    end

    it 'returns false for pending' do
      subject.status = 'pending'
      expect(subject.eligible_for_retry?).to eq false
    end

    context 'when canceled' do
      before { subject.update(status: 'canceled') }

      it 'returns true if the from and to are still good' do
        expect(subject.eligible_for_retry?).to eq true
      end

      it 'returns false if the from and to are good but the account is closed' do
        account.update(closed_at: Time.current)
        expect(subject.eligible_for_retry?).to eq false
      end

      it 'returns false if the from is a goal and archived' do
        goal.update(archived_at: Time.current)
        expect(subject.eligible_for_retry?).to eq false
      end

      it 'returns false if the to is an account thats closed' do
        account.update(closed_at: Time.current)
        expect(subject.eligible_for_retry?).to eq false
      end
    end
  end

  describe '.external_for_account_on_hold' do
    let!(:xfer_for_account) do
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        process_on: Date.current,
        processed_at: Time.now.utc,
        service: Transfer::DEFAULT_SERVICE,
        completion_estimate: 2.days.from_now,
        status: 'sent'
      )
    end
    let(:goal) { create(:goal, account: account, creator: user) }

    let!(:xfer_for_account_goal) do
      create(
        :transfer,
        from: cp,
        to: goal,
        creator: user,
        amount_in_cents: 10_000,
        process_on: Date.current,
        processed_at: Time.now.utc,
        service: Transfer::DEFAULT_SERVICE,
        completion_estimate: 2.days.from_now,
        status: 'sent'
      )
    end

    let!(:xfer_for_account_goal_book) do
      create(
        :transfer,
        from: account,
        to: goal,
        creator: user,
        amount_in_cents: 10_000,
        process_on: Date.current,
        processed_at: Time.now.utc,
        service: Transfer::DEFAULT_SERVICE,
        completion_estimate: Date.current,
        status: 'sent'
      )
    end

    it 'returns the expected transfers' do
      expect(
        Transfer.external_for_account_on_hold(account: account).pluck(:id)
      ).to match_array [xfer_for_account.id, xfer_for_account_goal.id]
    end
  end

  describe '#returned_error_object' do
    it 'returns nil if tp status is not set to returned' do
      subject.update(status: 'sent')
      expect(subject.returned_error_object).to eq nil
    end

    it 'returns nil if a tp_error is not present' do
      subject.update(tp_error: nil)
      expect(subject.returned_error_object).to eq nil
    end

    it 'returns an error object with message, cta and location' do
      subject.update(status: 'returned', tp_error: 'R03')
      expect(subject.returned_error_object).to eq OpenStruct.new(
           Transfers::TransfersErrors::TRANSFERS_ERRORS['R03']
         )
    end
  end

  describe '#direction' do
    it 'returns credit if internal_ach' do
      subject.from = account
      subject.to = build(:account, :miser)
      expect(subject.direction).to eq 'credit'
    end

    it 'returns credit if the to object is a counterparty' do
      subject.from = account
      subject.to = build(:counterparty)
      expect(subject.direction).to eq 'credit'
    end

    it 'returns debit if the from object is a counterparty' do
      subject.from = build(:counterparty)
      expect(subject.direction).to eq 'debit'
    end

    it 'returns credit if its from the account to the goal' do
      subject.from = account
      subject.to = goal
      expect(subject.direction).to eq 'credit'
    end

    it 'returns debit if its from the goal to the account' do
      subject.from = goal
      subject.to = account
      expect(subject.direction).to eq 'debit'
    end

    it 'returns credit if its from goal to goal' do
      subject.to = build(:goal)
      expect(subject.direction).to eq 'credit'
    end
  end

  describe '#internal_book?' do
    it 'returns true if the provider is zeta_book' do
      expect(subject).to receive(:provider)
        .at_least(1)
        .times.and_return 'zeta_book'
      expect(subject.internal_book?).to eq true
    end

    it 'returns false if the provider is something else' do
      expect(subject).to receive(:provider).at_least(1).times.and_return 'ach'
      expect(subject.internal_book?).to eq false
    end
  end

  describe '#ensure_disbursements' do
    let(:recurring) do
      create(
        :recurring_transfer,
        from: goal,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        frequency: 'monthly',
        day_one: 1
      )
    end

    let(:subject) do
      build(
        :transfer,
        from: goal,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        process_on: Date.current,
        service: Transfer::DEFAULT_SERVICE,
        recurring_transfer_id: recurring.id
      )
    end

    it 'doesnt do anything if the transfer isnt from a recurring transfer' do
      subject.recurring_transfer_id = nil
      expect(subject).to receive(:ensure_disbursements)
      expect { subject.save }.to_not change(subject.disbursements, :count)
    end

    it 'doesnt do anything if the recurring has no disbursements' do
      expect(subject).to receive(:ensure_disbursements)
      expect { subject.save }.to_not change(subject.disbursements, :count)
    end

    it 'copies the disbursements if the recurring has them' do
      Disbursement.create(
        source: recurring,
        creator: user,
        effects: [{ to_id: goal.id, to_type: 'Goal', amount_in_cents: 2500 }]
      )
      expect { subject.save }.to change(subject.disbursements, :count).by(1)
      expect(subject.disbursements.first.id).to_not eq nil
      expect(subject.disbursements.first.source).to eq subject
      expect(subject.disbursements.first.creator).to eq user
      expect(subject.disbursements.first.effects).to eq [
           {
             'to_id' => goal.id,
             'to_type' => 'Goal',
             'amount_in_cents' => 2500
           }
         ]
    end

    it 'doesnt do anything if the transfer already has disbursements' do
      subject.disbursements <<
        Disbursement.new(
          source: subject,
          creator: user,
          effects: [{ to_id: goal.id, to_type: 'Goal', amount_in_cents: 2500 }]
        )
      subject.save
      expect(subject.disbursements.length).to eq 1
    end
  end

  describe '#notify_creator_team_members' do
    let(:partner) { account.users.last }
    let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
    let(:event) { Activity::Transfers::Scheduled::EVENT }

    let(:subject) do
      build(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        process_on: Date.current,
        processed_at: Time.now.utc,
        service: Transfer::DEFAULT_SERVICE
      )
    end

    it 'is triggered on create' do
      expect(subject).to receive(:notify_creator_team_members)
      subject.save
    end

    it 'does nothing if the transfer is a book' do
      subject.from = goal
      expect { subject.save }.to_not change(ActivityEvent, :count)
    end

    it 'doesnt create an activity if notifications are being skipped' do
      subject.skip_notifications = true
      expect { subject.save }.to_not change(ActivityEvent, :count)
    end

    context 'with only two team members' do
      it 'creates an activity event for the partner' do
        subject.skip_notifications = true
        subject.save
        subject.skip_notifications = false

        evt = subject.notify_creator_team_members.first
        expect(ActivityEvent.where(event: event).count).to eq 1
        expect(evt.event).to eq event
        expect(evt.user).to eq partner
        expect(evt.meta).to eq({ 'id' => subject.id, 'async' => true })
      end
    end

    context 'with three team members' do
      let!(:spiderman) { create(:user) }
      let!(:ownership) do
        create(:account_ownership, account: account, user: spiderman)
      end
      it 'creates an activity event for each team member that isnt the creator' do
        subject.skip_notifications = true
        subject.save
        subject.skip_notifications = false

        expect { subject.notify_creator_team_members }.to change(
          ActivityEvent.where(event: event),
          :count
        ).by(2)
      end
    end

    context 'with four team members' do
      let!(:spiderman) { create(:user) }
      let!(:ownership) do
        create(:account_ownership, account: account, user: spiderman)
      end
      let!(:batman) { create(:user) }
      let!(:ownership_dos) do
        create(:account_ownership, account: account, user: batman)
      end
      it 'creates an activity event for each team member that isnt the creator' do
        subject.skip_notifications = true
        subject.save
        subject.skip_notifications = false

        expect { subject.notify_creator_team_members }.to change(
          ActivityEvent.where(event: event),
          :count
        ).by(3)
      end
    end
  end

  describe '#run_predictions' do
    let!(:xfer) do
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        process_on: Date.current,
        processed_at: Time.now.utc,
        service: Transfer::DEFAULT_SERVICE,
        completion_estimate: 2.days.from_now,
        status: 'sent'
      )
    end

    it 'is called on create' do
      xfer =
        build(
          :transfer,
          from: cp,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current,
          processed_at: Time.now.utc,
          service: Transfer::DEFAULT_SERVICE,
          completion_estimate: 5.days.from_now
        )
      expect(xfer).to receive(:run_predictions)
      xfer.save
    end

    it 'creates the expected prediction item for book' do
      item = subject.prediction_items.first
      expect(item.amount_in_cents).to eq subject.amount_in_cents
      expect(item.amount_type).to eq 'credit'
      expect(item.code).to eq 'transfer'
      expect(item.status).to eq 'active'
      expect(item.confidence_score).to eq 100
      expect(item.account).to eq account
    end

    it 'creates the expected prediction item for external' do
      item = xfer.prediction_items.first
      expect(item.amount_in_cents).to eq subject.amount_in_cents
      expect(item.amount_type).to eq 'credit'
      expect(item.code).to eq 'transfer'
      expect(item.status).to eq 'active'
      expect(item.confidence_score).to eq 100
      expect(item.account).to eq account
    end

    it 'assigns the correct amount type for a debit transfer' do
      xfer =
        create(
          :transfer,
          from: account,
          to: cp,
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current,
          processed_at: Time.now.utc,
          service: Transfer::DEFAULT_SERVICE,
          completion_estimate: 2.days.from_now,
          status: 'sent'
        )
      item = xfer.prediction_items.first
      expect(item.amount_type).to eq 'debit'
    end
  end

  describe 'smart quotes' do
    let(:apocalyptic_string) { <<~MSG.strip }
        “Wow,” he said. “This ‘mondo’ harshes Ian’s vibe bro”
      MSG
    let!(:transfer) { create :transfer, notes: apocalyptic_string }

    it 'removes them from notes on save' do
      expect(transfer.notes).to eq(
        '"Wow," he said. "This \'mondo\' harshes Ian\'s vibe bro"'
      )
    end
  end

  describe 'non-ascii characters' do
    let(:apocalyptic_string) { <<~MSG.strip }
        💸 → 我的爱人 （1 Café de “Кафе Выбор Вкуса”）❤️❤️❤️
      MSG

    context 'internal transfer' do
      let!(:transfer) { create :transfer, notes: apocalyptic_string }
      it 'leaves them as-is on save' do
        expect(transfer.notes).to eq(
          '💸 → 我的爱人 （1 Café de "Кафе Выбор Вкуса"）❤️❤️❤️'
        )
      end
    end

    context 'paysomeone ach' do
      let!(:transfer) do
        create :transfer,
               :ach_credit,
               :paysomeone,
               creator: user,
               notes: apocalyptic_string
      end

      it 'leaves them as-is on save' do
        expect(transfer.notes).to eq(
          '💸 → 我的爱人 （1 Café de "Кафе Выбор Вкуса"）❤️❤️❤️'
        )
      end
    end

    context 'paysomeone checks' do
      let!(:transfer) do
        create :transfer,
               :check,
               :paysomeone,
               creator: user,
               notes: apocalyptic_string
      end

      it 'removes them from notes on save' do
        expect(transfer.notes).to eq(
          '? ? ???? ?1 Caf? de "???? ????? ?????"???????'
        )
      end
    end
  end

  describe '#update_from_tp' do
    context 'for an external book' do
      let(:other_account) { create(:account) }
      let(:subject) do
        create(
          :transfer,
          from: other_account,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current,
          service: Transfer::DEFAULT_SERVICE,
          account: account,
          tp_id: 'abc_123'
        )
      end

      it 'calls the appropriate updaters' do
        expect_any_instance_of(Transfers::Updater).to receive(:process)
        expect_any_instance_of(Accounts::Updater).to receive(:process)
        subject.update_from_tp
      end
    end

    context 'for an internal book' do
      it 'returns false' do
        expect(subject.update_from_tp).to eq false
      end
    end

    context 'for not an external book' do
      let(:subject) do
        create(
          :transfer,
          from: cp,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current,
          service: Transfer::DEFAULT_SERVICE,
          account: account,
          tp_id: 'abc_123'
        )
      end

      it 'calls the appropriate updaters' do
        expect_any_instance_of(Transfers::Updater).to receive(:process)
        expect_any_instance_of(Accounts::Updater).to receive(:process)
        expect(Accounts::UpdaterJob).to_not receive(:set)
        subject.update_from_tp
      end
    end
  end

  describe '#update_prediction_data' do
    let!(:xfer) do
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        process_on: Date.current,
        processed_at: Time.now.utc,
        service: Transfer::DEFAULT_SERVICE,
        completion_estimate: 2.days.from_now,
        status: 'sent'
      )
    end

    let(:pt) { xfer.reload.prediction_items.first.possible_trans.first }

    it 'creates predictions if there are none' do
      xfer.prediction_items.destroy_all
      expect(xfer).to receive(:run_predictions)
      xfer.update_prediction_data
    end

    it 'is called when the amount updates' do
      expect(xfer).to receive(:update_prediction_data).and_call_original
      xfer.update(amount_in_cents: 10_001)
      expect(pt.reload.amount_in_cents).to eq 10_001
    end

    it 'is called when the completion estimate updates' do
      # expect(pt.display_date).to eq xfer.completion_estimate.to_date
      expect(xfer).to receive(:update_prediction_data).and_call_original
      xfer.update(completion_estimate: Date.current.beginning_of_day)
      expect(pt.reload.display_date).to eq Date.current
    end

    it 'expires the possible trans if the status becomes error' do
      expect(pt.expired_at).to eq nil
      expect(xfer).to receive(:update_prediction_data).and_call_original
      xfer.update(status: 'error')
      expect(pt.reload.expired_at).to_not eq nil
    end

    it 'expires the possible trans if the status becomes returned' do
      expect(pt.expired_at).to eq nil
      expect(xfer).to receive(:update_prediction_data).and_call_original
      xfer.update(status: 'returned')
      expect(pt.reload.expired_at).to_not eq nil
    end

    it 'expires the possible trans if the status becomes canceled' do
      expect(pt.expired_at).to eq nil
      expect(xfer).to receive(:update_prediction_data).and_call_original
      xfer.update(status: 'canceled')
      expect(pt.reload.expired_at).to_not eq nil
    end

    it 'expires the possible trans if the transaction appeared at timestamp is set and the transfer is outgoing' do
      expect(pt.expired_at).to eq nil
      xfer.update(from: account, to: cp)
      expect(xfer).to receive(:update_prediction_data).and_call_original
      xfer.update(transaction_appeared_at: Time.now.utc)
      expect(pt.reload.expired_at).to_not eq nil
    end

    it 'expires the possible trans if the transaction appeared at timestamp is set and the transfer is incoming' do
      expect(pt.expired_at).to eq nil
      expect(xfer).to receive(:update_prediction_data).and_call_original
      xfer.update(transaction_appeared_at: Time.now.utc)
      expect(pt.reload.expired_at).to_not eq nil
    end
  end
end
