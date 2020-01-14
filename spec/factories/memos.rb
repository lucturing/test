# == Schema Information
#
# Table name: memos
#
#  id          :bigint           not null, primary key
#  body        :string           not null
#  source_type :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  creator_id  :integer          not null
#  source_id   :integer          not null
#
# Indexes
#
#  index_memos_on_creator_id                 (creator_id)
#  index_memos_on_source_type_and_source_id  (source_type,source_id)
#

FactoryBot.define do
  factory :memo do
    body { "MyString" }
    source_id { 1 }
    source_type { "MyString" }
    creator_id { 1 }
  end
end
