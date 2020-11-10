# == Schema Information
#
# Table name: categories
#
#  id                 :bigint           not null, primary key
#  budget_target      :string           default("spend")
#  hashtag            :string
#  maps_to            :string
#  name               :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  category_set_id    :integer          not null
#  creator_id         :integer
#  source_category_id :integer
#
# Indexes
#
#  index_categories_on_budget_target    (budget_target)
#  index_categories_on_category_set_id  (category_set_id)
#  index_categories_on_maps_to          (maps_to)
#  index_categories_on_name             (name)
#
require 'rails_helper'

RSpec.describe Category, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
