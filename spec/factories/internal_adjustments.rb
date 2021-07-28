# == Schema Information
#
# Table name: internal_adjustments
#
#  id                      :bigint           not null, primary key
#  amount_in_cents         :integer          not null
#  code                    :string           not null
#  creator_type            :string           not null
#  from_type               :string           not null
#  idempotency_key         :string           not null
#  processing_completed_at :datetime
#  processing_initiated_at :datetime
#  source_type             :string
#  to_type                 :string           not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  creator_id              :integer          not null
#  from_id                 :integer          not null
#  source_id               :integer
#  to_id                   :integer          not null
#
# Indexes
#
#  index_internal_adjustments_on_code                         (code)
#  index_internal_adjustments_on_creator_type_and_creator_id  (creator_type,creator_id)
#  index_internal_adjustments_on_from_type_and_from_id        (from_type,from_id)
#  index_internal_adjustments_on_idempotency_key              (idempotency_key) UNIQUE
#  index_internal_adjustments_on_source_type_and_source_id    (source_type,source_id)
#  index_internal_adjustments_on_to_type_and_to_id            (to_type,to_id)
#
FactoryBot.define do
  factory :internal_adjustment do
    creator_type { "MyString" }
    creator_id { 1 }
    from_type { "MyString" }
    from_id { 1 }
    to_type { "MyString" }
    to_id { 1 }
    code { "MyString" }
    amount_in_cents { 1 }
    source_type { "MyString" }
    source_id { 1 }
  end
end
