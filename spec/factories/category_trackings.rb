# == Schema Information
#
# Table name: category_trackings
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          default(0), not null
#  scope           :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :integer
#  category_id     :integer          not null
#  creator_id      :integer          not null
#  last_editor_id  :integer          not null
#
# Indexes
#
#  index_category_trackings_on_category_id_scope_and_account_id  (category_id,scope,account_id) UNIQUE
#
FactoryBot.define do
  factory :category_tracking do
    category_id { 1 }
    scope { "MyString" }
    amount_in_cents { 1 }
    creator_id { 1 }
    last_editor_id { 1 }
  end
end
