# == Schema Information
#
# Table name: notes
#
#  id           :bigint           not null, primary key
#  body         :string           not null
#  creator_type :string           not null
#  source_type  :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  creator_id   :integer          not null
#  source_id    :integer          not null
#
# Indexes
#
#  index_notes_on_source_id_and_source_type  (source_id,source_type)
#
FactoryBot.define do
  factory :note do
    source_id { 1 }
    source_type { "MyString" }
    body { "MyString" }
    creator_id { 1 }
    creator_type { "MyString" }
  end
end
