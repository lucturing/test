# == Schema Information
#
# Table name: traces
#
#  id                       :bigint           not null, primary key
#  atm_network_fee_in_cents :integer
#  atm_transaction          :boolean          default(FALSE), not null
#  card_present             :boolean          default(FALSE), not null
#  clearance_processed_at   :datetime
#  credit_processed_at      :datetime
#  decline                  :boolean          default(FALSE), not null
#  ecommerce                :boolean          default(FALSE)
#  eligible_fee_type        :string
#  fee_applies              :boolean          default(FALSE), not null
#  fee_processed_at         :datetime
#  force_skip_fees          :boolean          default(FALSE), not null
#  foreign_transaction      :boolean          default(FALSE), not null
#  fraud_risk_score         :integer
#  network                  :string
#  out_of_network_atm       :boolean          default(FALSE), not null
#  pin_present              :boolean          default(FALSE)
#  source_type              :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :bigint
#  source_id                :bigint
#  trace_id                 :string           not null
#
# Indexes
#
#  index_traces_on_account_id           (account_id)
#  index_traces_on_atm_transaction      (atm_transaction)
#  index_traces_on_card_present         (card_present)
#  index_traces_on_decline              (decline)
#  index_traces_on_fee_applies          (fee_applies)
#  index_traces_on_fee_processed_at     (fee_processed_at)
#  index_traces_on_foreign_transaction  (foreign_transaction)
#  index_traces_on_out_of_network_atm   (out_of_network_atm)
#  index_traces_on_source               (source_type,source_id)
#  index_traces_on_trace_id             (trace_id) UNIQUE
#
FactoryBot.define do
  factory :trace do
    transient do
      cleared { false }
      presented_card { false }
      pin_present { false }
      declined { false }
      atm_transaction { false }
      fraud_risk_score { nil }
      account { nil }
    end
    trace_id { SecureRandom.hex }

    trait :with_foreign_tx do
      after(:create) do |trace, evaluator|
        card = create(:card, account: evaluator.account || create(:account))
        create(
          :tran,
          account: card.account,
          external_trace_id: trace.trace_id,
          clearance_processed_at: evaluator.cleared ? Time.current : nil
        )

        create(
          :card_event,
          :auth_request,
          card:,
          trace_id: trace.trace_id,
          atm_network_fee_in_cents: evaluator.atm_transaction ? 100 : nil,
          decline_reason: evaluator.declined ? 'Bad things' : nil,
          pin_present: evaluator.pin_present,
          status:
            if evaluator.declined
              CardEvent::STATUS_CODES[:denied]
            else
              CardEvent::STATUS_CODES[:received]
            end
        ).tap do |ce|
          create(
            :raw_card_event,
            :foreign_merchant_auth,
            card_event: ce,
            card_present: evaluator.presented_card,
            fraud_risk_score: evaluator.fraud_risk_score
          )
        end
        if evaluator.cleared
          create(
            :card_event,
            :auth_capture,
            card:,
            pin_present: evaluator.pin_present,
            status:
              if evaluator.declined
                CardEvent::STATUS_CODES[:denied]
              else
                CardEvent::STATUS_CODES[:approved]
              end,
            trace_id: trace.trace_id
          ).tap do |ce|
            create(:raw_card_event, :foreign_merchant_capture, card_event: ce)
          end
        end
      end
    end

    trait :with_ecomm_tx do
      after(:create) do |trace, evaluator|
        create(
          :tran,
          external_trace_id: trace.trace_id,
          clearance_processed_at: evaluator.cleared ? Time.current : nil
        )
        create(
          :card_event,
          :auth_request,
          trace_id: trace.trace_id,
          atm_network_fee_in_cents: evaluator.atm_transaction ? 100 : nil,
          decline_reason: evaluator.declined ? 'Bad things' : nil,
          status:
            if evaluator.declined
              CardEvent::STATUS_CODES[:denied]
            else
              CardEvent::STATUS_CODES[:received]
            end
        ).tap do |ce|
          create(
            :raw_card_event,
            :ecommerce,
            card_event: ce,
            card_present: evaluator.presented_card,
            fraud_risk_score: evaluator.fraud_risk_score
          )
        end
      end
    end

    trait :with_domestic_tx do
      after(:create) do |trace, evaluator|
        create(
          :tran,
          account: evaluator.account || create(:account),
          external_trace_id: trace.trace_id,
          clearance_processed_at: evaluator.cleared ? Time.current : nil
        )

        create(
          :card_event,
          :auth_request,
          trace_id: trace.trace_id,
          pin_present: evaluator.pin_present,
          atm_network_fee_in_cents: evaluator.atm_transaction ? 100 : nil,
          decline_reason: evaluator.declined ? 'Bad things' : nil,
          status:
            if evaluator.declined
              CardEvent::STATUS_CODES[:denied]
            else
              CardEvent::STATUS_CODES[:received]
            end
        ).tap do |ce|
          create(
            :raw_card_event,
            :domestic_merchant_auth,
            card_event: ce,
            card_present: evaluator.presented_card,
            fraud_risk_score: evaluator.fraud_risk_score
          )
        end
        if evaluator.cleared
          create(
            :card_event,
            :auth_capture,
            trace_id: trace.trace_id,
            pin_present: evaluator.pin_present,
            status:
              if evaluator.declined
                CardEvent::STATUS_CODES[:denied]
              else
                CardEvent::STATUS_CODES[:approved]
              end
          ).tap do |ce|
            create(:raw_card_event, :domestic_merchant_capture, card_event: ce)
          end
        end
      end
    end

    trait :with_declined_card_event do
      after(:create) do |trace, evaluator|
        create(
          :card_event,
          :decline,
          :auth_request,
          trace_id: trace.trace_id,
          pin_present: evaluator.pin_present,
          atm_network_fee_in_cents: evaluator.atm_transaction ? 100 : nil,
          decline_reason: 'Bad things',
          status: CardEvent::STATUS_CODES[:denied]
        ).tap do |ce|
          create(
            :raw_card_event,
            :domestic_merchant_auth,
            card_event: ce,
            card_present: evaluator.presented_card,
            fraud_risk_score: evaluator.fraud_risk_score
          )
        end
      end
    end
  end
end
