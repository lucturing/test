# == Schema Information
#
# Table name: bill_infos
#
#  id                :bigint           not null, primary key
#  data              :jsonb            not null
#  shared_split_data :jsonb            not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  account_id        :integer          not null
#  last_editor_id    :integer
#  relationship_id   :integer
#
# Indexes
#
#  index_bill_infos_on_relationship_id  (relationship_id) UNIQUE
#
FactoryBot.define do
  factory :bill_info do
    data { '' }
    association(:relationship)
    last_editor { relationship.users.sample || create(:user) }
  end
end
