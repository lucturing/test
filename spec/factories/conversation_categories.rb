# == Schema Information
#
# Table name: conversation_categories
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_conversation_categories_on_name  (name)
#
FactoryBot.define do
  factory :conversation_category do
    name { 'MyString' }
  end
end
