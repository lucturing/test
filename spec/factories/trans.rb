# == Schema Information
#
# Table name: trans
#
#  id                             :bigint           not null, primary key
#  account_balance_in_cents       :bigint
#  amount_in_cents                :bigint           not null
#  archived_at                    :datetime
#  archived_reason                :string
#  bank_timestamp                 :datetime
#  chargeback_type                :string
#  check_number                   :string
#  clearance_processed_at         :datetime
#  code                           :string           default("other")
#  description                    :string
#  direct_deposit                 :boolean          default(FALSE), not null
#  display_date                   :date
#  envelope_amount_in_cents       :integer          default(0), not null
#  extended_timestamp             :string
#  fee                            :boolean          default(FALSE), not null
#  fingerprint                    :string
#  has_notes                      :boolean          default(FALSE), not null
#  hold_released_at               :datetime
#  interest                       :boolean          default(FALSE), not null
#  merchant_hold_expires_at       :datetime
#  merchant_location              :string
#  name                           :string           not null
#  name_is_stable                 :boolean          default(FALSE)
#  network_recurring_flagged      :boolean          default(FALSE), not null
#  occurred_at                    :datetime
#  original_category              :string           default("other expense"), not null
#  original_description           :string
#  original_name                  :string
#  owner_type                     :string
#  pending                        :boolean          default(FALSE)
#  processed_data_at              :datetime
#  processed_name                 :string
#  processed_notifications_at     :datetime
#  recurring_transfer_frequency   :string
#  refund                         :boolean          default(FALSE), not null
#  related_transfer_ids           :text             default([]), not null, is an Array
#  release_hold_on                :date
#  scheduled_settlement_at        :datetime
#  status_timeline                :jsonb            not null
#  tp_type                        :string           default("purchase"), not null
#  type_source                    :string
#  wire                           :string
#  zeta_ownership                 :boolean          default(FALSE), not null
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  account_id                     :integer          not null
#  bill_payment_id                :integer
#  bureau_vendor_id               :integer
#  card_event_id                  :integer
#  card_id                        :bigint
#  category_editor_id             :integer
#  category_id                    :integer
#  check_deposit_id               :integer
#  external_trace_id              :string
#  incoming_ach_datum_id          :integer
#  name_editor_id                 :integer
#  owner_id                       :bigint
#  parent_id                      :integer
#  recurring_item_stream_id       :integer
#  related_automation_instance_id :integer
#  spend_from_editor_id           :integer
#  subaccount_id                  :integer
#  tp_ach_id                      :string
#  tp_billpay_payment_id          :string
#  tp_book_id                     :string
#  tp_card_id                     :string
#  tp_check_id                    :string
#  tp_id                          :string
#  tp_issued_check_id             :string
#  tp_wire_id                     :string
#  transfer_id                    :integer
#  vendor_matcher_id              :integer
#
# Indexes
#
#  index_trans_on_account_id                   (account_id)
#  index_trans_on_archived_at                  (archived_at)
#  index_trans_on_bank_timestamp               (bank_timestamp)
#  index_trans_on_bill_payment_id              (bill_payment_id)
#  index_trans_on_card_id                      (card_id)
#  index_trans_on_category_id                  (category_id)
#  index_trans_on_check_deposit_id             (check_deposit_id)
#  index_trans_on_code                         (code)
#  index_trans_on_direct_deposit               (direct_deposit)
#  index_trans_on_display_date                 (display_date)
#  index_trans_on_display_date_and_created_at  (display_date,created_at)
#  index_trans_on_external_trace_id            (external_trace_id) UNIQUE
#  index_trans_on_has_notes                    (has_notes)
#  index_trans_on_incoming_ach_datum_id        (incoming_ach_datum_id)
#  index_trans_on_interest                     (interest)
#  index_trans_on_occurred_at                  (occurred_at)
#  index_trans_on_owner_id_and_owner_type      (owner_id,owner_type)
#  index_trans_on_parent_id                    (parent_id)
#  index_trans_on_pending                      (pending)
#  index_trans_on_processed_data_at            (processed_data_at)
#  index_trans_on_processed_notifications_at   (processed_notifications_at)
#  index_trans_on_recurring_item_stream_id     (recurring_item_stream_id)
#  index_trans_on_release_hold_on              (release_hold_on)
#  index_trans_on_scheduled_settlement_at      (scheduled_settlement_at)
#  index_trans_on_subaccount_id                (subaccount_id)
#  index_trans_on_tp_book_id                   (tp_book_id)
#  index_trans_on_tp_id                        (tp_id) UNIQUE
#  index_trans_on_tp_type                      (tp_type)
#  index_trans_on_transfer_id                  (transfer_id)
#  index_trans_on_type_source                  (type_source)
#  index_trans_on_vendor_matcher_id            (vendor_matcher_id)
#

FactoryBot.define do
  sequence :tp_id do |n|
    "AD-#{n}"
  end

  factory :tran do
    transient { fraud_risk_score { nil } }
    account { create(:account) }
    tp_id
    occurred_at { Time.current.beginning_of_day }
    bank_timestamp { Time.current.beginning_of_day }
    tp_type { 'charge' }
    amount_in_cents { rand(150..100_000) }
    name { Faker::Company.name }
    processed_name { name }
    original_name { name }
    description { 'money moves!' }
    processed_data_at { Time.current }

    trait :pending do
      pending { true }
    end

    trait :ach do
      transfer do
        create(
          :transfer,
          :ach_debit,
          account:,
          to: account,
          from: create(:counterparty, creator: create(:user))
        )
      end
    end

    trait :zeta_pay do
      transfer do
        create(
          :transfer,
          :zeta_pay,
          account:,
          to: account,
          from: create(:counterparty, creator: create(:user))
        )
      end
    end

    trait :mrdc do
      check_deposit do
        create(
          :check_deposit,
          account:,
          creator: account.users.first || create(:user)
        )
      end
    end

    trait :pending_card do
      pending { true }
      hold_released_at { nil }
      external_trace_id { SecureRandom.hex }
      card { create(:card, account:) }
      after(:create) do |tran, evaluator|
        events =
          create_list(
            :card_event,
            1,
            tran:,
            card: tran.card,
            trace_id: tran.external_trace_id
          )

        create_list(
          :tran_event,
          1,
          :hold,
          tran:,
          trace_id: tran.external_trace_id
        )

        if evaluator.fraud_risk_score.present?
          create :raw_card_event,
                 :domestic_merchant_auth,
                 card_event: events.first,
                 fraud_risk_score: evaluator.fraud_risk_score
        end

        tran.reload
      end
    end

    trait :posted_card do
      card { create(:card, account:) }
      hold_released_at { Time.current }
      card_events do
        create_list(
          :card_event,
          1,
          card:,
          tran: instance,
          trace_id: external_trace_id
        )
      end
      external_trace_id { SecureRandom.hex }
      tran_events do
        [
          create(
            :tran_event,
            :hold,
            trace_id: external_trace_id,
            tran: instance
          ),
          create(
            :tran_event,
            :release,
            trace_id: external_trace_id,
            tran: instance
          )
        ]
      end
    end

    trait :refund do
      name { "#{Faker::Company.name} REFUND" }
      amount_in_cents { rand(150..100_000) * -1 }
      refund { true }
    end

    trait :push_to_card do
      amount_in_cents { rand(150..100_000) }
      card { create(:card, account:) }
      hold_released_at { Time.current }
      external_trace_id { SecureRandom.hex }
      card_events do
        create_list(
          :card_event,
          1,
          card:,
          tran: instance,
          message_type: 'original-credit-auth-clear-request',
          trace_id: external_trace_id
        )
      end

      after(:create) do |tran, evaluator|
        if evaluator.fraud_risk_score.present?
          card_event =
            tran.card_events.first ||
            create(:card_event, tran:, trace_id: tran.external_trace_id)
          rce =
            create :raw_card_event,
                   :domestic_merchant_auth,
                   card_event:,
                   fraud_risk_score: evaluator.fraud_risk_score
        end
      end
    end

    factory :pending_tran do
      pending { true }
    end

    factory :posted_tran do
      pending { false }
    end
  end
end
