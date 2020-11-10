# == Schema Information
#
# Table name: categories
#
#  id         :bigint           not null, primary key
#  custom     :boolean          default(FALSE), not null
#  grouping   :string           default("spend"), not null
#  hashtag    :string           not null
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_categories_on_custom    (custom)
#  index_categories_on_grouping  (grouping)
#  index_categories_on_hashtag   (hashtag) UNIQUE
#  index_categories_on_name      (name) UNIQUE
#
FactoryBot.define do
  factory :category do
    name { "MyString" }
    custom { false }
  end
end
