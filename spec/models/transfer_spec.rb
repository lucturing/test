# == Schema Information
#
# Table name: transfers
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  canceled_at              :datetime
#  canceled_by_user         :boolean          default(FALSE)
#  completion_estimate      :date
#  context                  :string           default("transfer"), not null
#  counterparty_notified_at :datetime
#  creator_type             :string           not null
#  effective_date           :date
#  error_message            :string
#  from_type                :string           not null
#  idempotency_key          :string           not null
#  notes                    :text
#  process_at               :datetime
#  process_now              :boolean          default(FALSE), not null
#  process_on               :date
#  processed_at             :datetime
#  service                  :string           not null
#  status                   :string           default("hold"), not null
#  to_type                  :string           not null
#  tp_error                 :string
#  transaction_appeared_at  :datetime
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer
#  creator_id               :integer          not null
#  from_id                  :integer          not null
#  recurring_transfer_id    :integer
#  to_id                    :integer          not null
#  tp_id                    :string
#
# Indexes
#
#  index_transfers_on_account_id                   (account_id)
#  index_transfers_on_canceled_at                  (canceled_at)
#  index_transfers_on_context                      (context)
#  index_transfers_on_counterparty_notified_at     (counterparty_notified_at)
#  index_transfers_on_creator_id_and_creator_type  (creator_id,creator_type)
#  index_transfers_on_from_id_and_from_type        (from_id,from_type)
#  index_transfers_on_idempotency_key              (idempotency_key) UNIQUE
#  index_transfers_on_process_at                   (process_at)
#  index_transfers_on_process_on                   (process_on)
#  index_transfers_on_processed_at                 (processed_at)
#  index_transfers_on_recurring_transfer_id        (recurring_transfer_id)
#  index_transfers_on_status                       (status)
#  index_transfers_on_to_id_and_to_type            (to_id,to_type)
#  index_transfers_on_tp_id                        (tp_id)
#  index_transfers_on_transaction_appeared_at      (transaction_appeared_at)
#
<<<<<<< HEAD
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  canceled_at              :datetime
#  canceled_by_user         :boolean          default(FALSE)
#  completion_estimate      :date
#  context                  :string           default("transfer"), not null
#  counterparty_notified_at :datetime
#  creator_type             :string           not null
#  effective_date           :date
#  error_message            :string
#  from_type                :string           not null
#  idempotency_key          :string           not null
#  notes                    :text
#  process_at               :datetime
#  process_now              :boolean          default(FALSE), not null
#  process_on               :date
#  processed_at             :datetime
#  service                  :string           not null
#  status                   :string           default("hold"), not null
#  to_type                  :string           not null
#  tp_error                 :string
#  transaction_appeared_at  :datetime
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer
#  creator_id               :integer          not null
#  from_id                  :integer          not null
#  recurring_transfer_id    :integer
#  to_id                    :integer          not null
#  tp_id                    :string
=======
#  id                              :bigint           not null, primary key
#  amount_in_cents                 :integer          not null
#  canceled_at                     :datetime
#  canceled_by_user                :boolean          default(FALSE)
#  completion_estimate             :date
#  context                         :string           default("transfer"), not null
#  counterparty_notified_at        :datetime
#  creator_type                    :string           not null
#  effective_date                  :date
#  error_message                   :string
#  from_type                       :string           not null
#  idempotency_key                 :string           not null
#  notes                           :text
#  process_at                      :datetime
#  process_now                     :boolean          default(FALSE), not null
#  process_on                      :date
#  processed_at                    :datetime
#  provider                        :string           not null
#  service                         :string           not null
#  source_ownership_overrider_type :string
#  status                          :string           default("hold"), not null
#  to_type                         :string           not null
#  tp_error                        :string
#  transaction_appeared_at         :datetime
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer
#  creator_id                      :integer          not null
#  from_id                         :integer          not null
#  recurring_transfer_id           :integer
#  source_ownership_overrider_id   :integer
#  to_id                           :integer          not null
#  tp_id                           :string
>>>>>>> 572f0011719072d7020586153f1a53a2b2f9bbf9
#
# Indexes
#
#  index_transfers_on_account_id                   (account_id)
#  index_transfers_on_canceled_at                  (canceled_at)
#  index_transfers_on_context                      (context)
#  index_transfers_on_counterparty_notified_at     (counterparty_notified_at)
#  index_transfers_on_creator_id_and_creator_type  (creator_id,creator_type)
#  index_transfers_on_from_id_and_from_type        (from_id,from_type)
#  index_transfers_on_idempotency_key              (idempotency_key) UNIQUE
#  index_transfers_on_process_at                   (process_at)
#  index_transfers_on_process_on                   (process_on)
#  index_transfers_on_processed_at                 (processed_at)
#  index_transfers_on_recurring_transfer_id        (recurring_transfer_id)
#  index_transfers_on_status                       (status)
#  index_transfers_on_to_id_and_to_type            (to_id,to_type)
#  index_transfers_on_tp_id                        (tp_id)
#  index_transfers_on_transaction_appeared_at      (transaction_appeared_at)
#

require 'rails_helper'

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
      process_on: Date.today,
      service: Transfer::DEFAULT_SERVICE,
      account: account
    )
  end

  before do
    AccessibleCounterparty.create!(
      user: user, counterparty: cp, added_by_id: user.id
    )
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

  describe '.unprocessed' do
  end

  describe '.enqueue_ready_standard_transfers' do
  end

  describe '.external_for_account_on_hold' do
    let!(:xfer_for_account) do
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        process_on: Date.today,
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
        process_on: Date.today,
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
        process_on: Date.today,
        processed_at: Time.now.utc,
        service: Transfer::DEFAULT_SERVICE,
        completion_estimate: Date.today,
        status: 'sent'
      )
    end

    it 'returns the expected transfers' do
      expect(
        Transfer.external_for_account_on_hold(account: account).pluck(:id)
      ).to match_array [xfer_for_account.id, xfer_for_account_goal.id]
    end
  end

  describe '.enqueue_status_checks' do
    let(:external_xfer) do
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        status: 'processing',
        processed_at: 1.day.ago,
        tp_id: 'abc123'
      )
    end
    it 'doesnt enqueue a job for an unprocessed book transfer' do
      xfer =
        create(
          :transfer,
          from: account, to: goal, creator: user, amount_in_cents: 10_000
        )
      expect(xfer.persisted?).to eq true
      expect(xfer.processed_at).to eq nil
      expect(Transfers::StatusUpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for an processed book transfer' do
      xfer =
        create(
          :transfer,
          from: account,
          to: goal,
          creator: user,
          amount_in_cents: 10_000,
          processed_at: 1.day.ago,
          status: 'sent'
        )
      expect(xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for an unprocessed external transfer' do
      external_xfer.update(processed_at: nil, status: 'hold')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'enqueues a job for a processing external transfer' do
      external_xfer.update(status: 'processing')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to receive(:perform_later).with(
        transfer_id: external_xfer.id
      )
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for an sent external transfer from 11 days ago' do
      external_xfer.update(processed_at: 11.days.ago)
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'enqueues a job for an sent external transfer from 9 days ago' do
      external_xfer.update(status: 'sent', processed_at: 9.days.ago)
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to receive(:perform_later).with(
        transfer_id: external_xfer.id
      )
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for an canceled external transfer from 10 days ago' do
      external_xfer.update(status: 'canceled')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for a returned external transfer from 10 days ago' do
      external_xfer.update(status: 'returned')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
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

  describe '#book?' do
    it 'returns true for a goal to goal' do
      subject.to = build(:goal)
      expect(subject.book?).to eq true
    end

    it 'returns true for a goal to an account' do
      expect(subject.book?).to eq true
    end

    it 'returns true for an account to a goal' do
      subject.from = account
      subject.to = goal
      expect(subject.book?).to eq true
    end

    it 'returns false if its counterparty to goal' do
      subject.to = build(:counterparty)
      subject.from = goal
      expect(subject.book?).to eq false
    end

    it 'returns false for goal to counterparty' do
      subject.from = build(:counterparty)
      subject.to = goal
      expect(subject.book?).to eq false
    end

    it 'returns false for counterparty to account' do
      subject.from = build(:counterparty)
      subject.to = account
      expect(subject.book?).to eq false
    end

    it 'returns false for account to counterparty' do
      subject.from = account
      subject.to = build(:counterparty)
      expect(subject.book?).to eq false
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
        process_on: Date.today,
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
             'to_id' => goal.id, 'to_type' => 'Goal', 'amount_in_cents' => 2500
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

  describe '#notify_creator_partner' do
    let(:partner) { account.users.last }
    let!(:rel) { Relationship.create_couple(user: user, partner: partner) }

    let(:subject) do
      build(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        process_on: Date.today,
        processed_at: Time.now.utc,
        service: Transfer::DEFAULT_SERVICE
      )
    end

    it 'is triggered on create' do
      expect(subject).to receive(:notify_creator_partner)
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

    it 'creates an activity event for the partner when expected' do
      subject.skip_notifications = true
      subject.save
      subject.skip_notifications = false
      evt = subject.notify_creator_partner
      expect(evt.event).to eq Activity::Transfers::Scheduled::EVENT
      expect(evt.user).to eq partner
      expect(evt.meta).to eq({ 'id' => subject.id, 'async' => true })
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
        process_on: Date.today,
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
          process_on: Date.today,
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
          process_on: Date.today,
          processed_at: Time.now.utc,
          service: Transfer::DEFAULT_SERVICE,
          completion_estimate: 2.days.from_now,
          status: 'sent'
        )
      item = xfer.prediction_items.first
      expect(item.amount_type).to eq 'debit'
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
        process_on: Date.today,
        processed_at: Time.now.utc,
        service: Transfer::DEFAULT_SERVICE,
        completion_estimate: 2.days.from_now,
        status: 'sent'
      )
    end

    let(:pt) { xfer.reload.prediction_items.first.possible_trans.first }

    it 'creates predictionsif there are none' do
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
      expect(pt.display_date).to eq xfer.completion_estimate.to_date
      expect(xfer).to receive(:update_prediction_data).and_call_original
      xfer.update(completion_estimate: Date.today.beginning_of_day)
      expect(pt.reload.display_date).to eq Date.today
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

    it 'doesnt expire the possible trans if the transaction appeared at timestamp is set and the transfer is incoming' do
      expect(pt.expired_at).to eq nil
      expect(xfer).to receive(:update_prediction_data).and_call_original
      xfer.update(transaction_appeared_at: Time.now.utc)
      expect(pt.reload.expired_at).to eq nil
    end
  end
end
