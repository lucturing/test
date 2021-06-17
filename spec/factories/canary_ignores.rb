# == Schema Information
#
# Table name: canary_ignores
#
#  id            :bigint           not null, primary key
#  object_type   :string           not null
#  reason        :string
#  reviewer_type :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  object_id     :integer          not null
#  reviewer_id   :integer          not null
#
# Indexes
#
#  index_canary_ignores_on_object_type_and_object_id      (object_type,object_id)
#  index_canary_ignores_on_reviewer_id_and_reviewer_type  (reviewer_id,reviewer_type)
#
FactoryBot.define do
  factory :canary_ignore do
    reviewer_id { 1 }
    reviewer_type { "MyString" }
    object_type { "MyString" }
    object_id { 1 }
    reason { "MyString" }
  end
end
