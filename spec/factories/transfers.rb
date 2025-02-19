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

FactoryBot.define do
  factory :transfer do
    service { Transfer::DEFAULT_SERVICE }
    status { 'hold' }
    process_on { 1.day.from_now }
    association(:creator, factory: :user)
    association(:from, factory: :account)
    association(:to, factory: :goal)
    amount_in_cents { rand(100..10_000) }

    trait :paysomeone do
      context { PaySomeone::Query::CONTEXT }
    end

    trait :with_tx do
      transaction_appeared_at { 1.minute.ago }
      after(:create) do |xfer, _e|
        create_list :tran,
                    1,
                    transfer_id: xfer.id,
                    amount_in_cents: xfer.amount_in_cents
      end
    end

    trait :recurring do
      association(:recurring_transfer, frequency: 'monthly')
    end

    trait :wire do
      to { create(:counterparty, :wire, creator: creator) }
      from { account || creator.accounts.first }
    end

    trait :ach_credit do
      to { create(:counterparty, :ach, creator: creator) }
      from { account || creator.accounts.first }
    end

    trait :ach_debit do
      to { account || creator.accounts.first }
      from { create(:counterparty, :ach, creator: creator) }
    end

    trait :check do
      provider { Transfer::CHECK_ISSUE_KEY }
      to { create(:counterparty, :check, creator: creator) }
      from { account || creator.accounts.first }
    end

    trait :zeta_pay do
      context { PaySomeone::Query::ZETA_PAY_CONTEXT }
      to { create(:account) }
      zeta_payee { create(:user) }
      from { account || creator.accounts.first }
    end

    trait :astra do
      context { Transfer::ASTRA_KEY }
      to do
        create(
          :counterparty,
          :astra,
          context: Transfer::ASTRA_KEY,
          creator: creator
        )
      end
      from { account || creator.accounts.first }
    end

    trait :astra_deposit do
      context { Transfer::ASTRA_KEY }
      to { account || creator.accounts.first }
      from do
        create(
          :counterparty,
          :astra,
          context: Transfer::ASTRA_KEY,
          creator: creator
        )
      end
      astra_routine { create(:astra_routine) }
    end

    trait :internal_book do
      to do
        create(
          :goal,
          account: account || creator.accounts.first,
          creator: creator
        )
      end
      from { account || creator.accounts.first }
    end

    trait :fee do
      transient do
        ia do
          create :internal_adjustment,
                 from: account,
                 to: create(:internal_account)
        end
      end

      to { ia.to }
      from { ia.from }
      root_adjustment_id { ia.id }
      source { ia }
    end

    trait :bill_payment do
      check
      paysomeone
      source do
        create(
          :bill_payment,
          bill:
            create(
              :bill,
              :autopay,
              :skip_payment_creation,
              frequency: 'monthly'
            )
        )
      end
    end
  end
end
