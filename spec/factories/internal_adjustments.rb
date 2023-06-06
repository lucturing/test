# == Schema Information
#
# Table name: internal_adjustments
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  canceled_at              :datetime
#  code                     :string           not null
#  creator_type             :string           not null
#  error_message            :string
#  from_type                :string           not null
#  idempotency_key          :string           not null
#  processing_completed_at  :datetime
#  processing_initiated_at  :datetime
#  realized_amount_in_cents :integer          default(0), not null
#  reason                   :text
#  source_type              :string
#  status                   :string
#  subcode                  :string
#  to_type                  :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  creator_id               :integer          not null
#  from_id                  :integer          not null
#  source_id                :integer
#  to_id                    :integer          not null
#
# Indexes
#
#  index_internal_adjustments_on_code                         (code)
#  index_internal_adjustments_on_creator_type_and_creator_id  (creator_type,creator_id)
#  index_internal_adjustments_on_from_type_and_from_id        (from_type,from_id)
#  index_internal_adjustments_on_idempotency_key              (idempotency_key) UNIQUE
#  index_internal_adjustments_on_source_type_and_source_id    (source_type,source_id)
#  index_internal_adjustments_on_status                       (status)
#  index_internal_adjustments_on_to_type_and_to_id            (to_type,to_id)
#
FactoryBot.define do
  factory :internal_adjustment do
    creator { Admin.system_account }
    from { InternalAccount.fees_account }
    to { create(:account) }
    code { Fee::WIRE_KEY }
    amount_in_cents { 3000 }
    idempotency_key { SecureRandom.hex }

    trait :interest do
      from { InternalAccount.fees_account || create(:internal_account) }
      code { InternalAdjustment::INTEREST_DISBURSEMENT_CODE }
    end
  end
end
