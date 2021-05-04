# == Schema Information
#
# Table name: rules
#
#  id              :bigint           not null, primary key
#  account_ids     :text             default([]), is an Array
#  deactivated_at  :datetime
#  effect          :jsonb            not null
#  name_criteria   :string           not null
#  name_match_type :string           default("regexp"), not null
#  rule_type       :string           not null
#  source_type     :string
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  creator_id      :integer          not null
#  source_id       :integer
#
# Indexes
#
#  index_rules_on_account_ids                (account_ids) USING gin
#  index_rules_on_creator_id                 (creator_id)
#  index_rules_on_deactivated_at             (deactivated_at)
#  index_rules_on_rule_type                  (rule_type)
#  index_rules_on_source_type_and_source_id  (source_type,source_id)
#
FactoryBot.define do
  factory :rule do
    account_ids { "MyText" }
    creator_id { 1 }
    source_id { 1 }
    source_type { "MyString" }
    deactivated_at { "2021-05-03 17:49:00" }
    name_criteria { "MyString" }
    name_match_type { "MyString" }
    rule_type { "MyString" }
    effect { "" }
  end
end
