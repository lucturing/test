# == Schema Information
#
# Table name: astra_transfers
#
#  id                        :bigint           not null, primary key
#  amount_in_cents           :integer          not null
#  astra_settlement_reason   :string
#  astra_updated_at          :datetime
#  estimated_clearing_date   :datetime
#  failure_reason            :string
#  initiated_at              :datetime
#  payment_type              :string
#  routine_name              :string
#  routine_type              :string
#  status                    :string           not null
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  astra_destination_id      :string           not null
#  astra_destination_user_id :string
#  astra_id                  :string           not null
#  astra_routine_id          :integer
#  astra_source_id           :string           not null
#  client_correlation_id     :string
#  routine_id                :string
#
# Indexes
#
#  index_astra_transfers_on_astra_id          (astra_id) UNIQUE
#  index_astra_transfers_on_astra_routine_id  (astra_routine_id)
#
FactoryBot.define do
  factory :astra_transfer do
    transient do
      creator { create(:user) }
      account { create(:account) }
    end

    amount_in_cents { 950 }
    status { 'pending' }
    astra_id { SecureRandom.uuid }
    astra_destination_id { SecureRandom.uuid }
    astra_source_id { SecureRandom.uuid }

    trait :with_transfer do
      after(:create) do |astra_transfer, evaluator|
        create(
          :astra_routine,
          transfer:
            create(
              :transfer,
              :astra,
              amount_in_cents: astra_transfer.amount_in_cents,
              creator: evaluator.creator,
              account: evaluator.account
            ),
          astra_transfer: astra_transfer
        )
      end
    end
  end
end
