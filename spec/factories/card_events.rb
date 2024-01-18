# == Schema Information
#
# Table name: card_events
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  atm_network              :string
#  atm_network_fee_in_cents :integer
#  clean_name               :string
#  currency                 :string
#  decline_reason           :string
#  eligible_fee_type        :string           default("none"), not null
#  enriched_at              :datetime
#  external_created_at      :datetime
#  external_updated_at      :datetime
#  foreign_transaction      :boolean          default(FALSE), not null
#  message_type             :string           not null
#  network                  :string
#  network_created_at       :datetime
#  owner_notified_at        :datetime
#  pan_entry_mode           :string
#  pin_present              :boolean
#  processor                :string
#  skip_fees                :boolean          default(FALSE), not null
#  status                   :string           not null
#  token_requestor_name     :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  card_id                  :bigint           not null
#  external_bank_id         :string
#  external_card_id         :string           not null
#  external_id              :string           not null
#  external_org_id          :string
#  merchant_id              :integer
#  token_reference_id       :string
#  token_requestor_id       :string
#  trace_id                 :string
#  tran_event_id            :bigint
#  tran_id                  :bigint
#
# Indexes
#
#  index_card_events_on_card_id             (card_id)
#  index_card_events_on_eligible_fee_type   (eligible_fee_type)
#  index_card_events_on_external_id         (external_id) UNIQUE
#  index_card_events_on_merchant_id         (merchant_id)
#  index_card_events_on_token_reference_id  (token_reference_id)
#  index_card_events_on_trace_id            (trace_id)
#  index_card_events_on_tran_event_id       (tran_event_id)
#  index_card_events_on_tran_id             (tran_id)
#
FactoryBot.define do
  factory :card_event do
    transient { fraud_risk_score { nil } }

    trace_id { SecureRandom.hex }
    amount_in_cents { rand(1000...100_00) }
    message_type { 'auth-request' }
    status { 'approved' }
    association(:card)
    external_card_id { "card_#{SecureRandom.hex}" }
    external_id { "cnm_#{SecureRandom.hex}" }
    merchant_id { 1 }
    external_created_at { Time.current }

    trait :auth_request do
      message_type { CardEvent::AUTH_REQUEST }
    end
    trait :incremental_auth do
      message_type { CardEvent::INCREMENTAL_AUTH }
    end
    trait :auth_capture do
      message_type { CardEvent::AUTH_CAPTURE }
    end
    trait :auth_reversal do
      message_type { CardEvent::AUTH_REVERSAL }
    end
    trait :account_verification do
      message_type { CardEvent::ACCOUNT_VERIFICATION }
    end
    trait :auth_clear do
      message_type { CardEvent::AUTH_CLEAR }
    end
    trait :auth_clear_reversal do
      message_type { CardEvent::AUTH_CLEAR_REVERSAL }
    end
    trait :balance_inquiry do
      message_type { CardEvent::BALANCE_INQUIRY }
    end
    trait :refund_auth do
      message_type { CardEvent::REFUND_AUTH }
    end
    trait :refund_auth_reversal do
      message_type { CardEvent::REFUND_AUTH_REVERSAL }
    end
    trait :token_activation_request do
      message_type { CardEvent::TOKEN_ACTIVATION_REQUEST }
    end

    trait :foreign_tx do
      after(:create) do |card_event|
        create(
          :raw_card_event,
          :foreign_merchant_auth,
          card_present: true,
          card_event: card_event
        )
      end
    end

    trait :decline do
      status { CardEvent::STATUS_CODES[:denied] }
    end

    after(:create) do |card_event, evaluator|
      if evaluator.fraud_risk_score.present?
        create(
          :raw_card_event,
          :fraud_risk_score,
          card_event: card_event,
          fraud_risk_score: evaluator.fraud_risk_score
        )
      end
    end
  end
end
