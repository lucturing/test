# == Schema Information
#
# Table name: admin_notes
#
#  id           :bigint           not null, primary key
#  body         :text             not null
#  creator_type :string           not null
#  source_type  :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  creator_id   :integer          not null
#  source_id    :integer          not null
#
# Indexes
#
#  index_admin_notes_on_creator_id_and_creator_type  (creator_id,creator_type)
#  index_admin_notes_on_source_id_and_source_type    (source_id,source_type)
#
FactoryBot.define do
  factory :admin_note do
    creator_id { 1 }
    creator_type { "MyString" }
    source_id { 1 }
    source_type { "MyString" }
    body { "MyText" }
  end
end
