# == Schema Information
#
# Table name: user_categories
#
#  id          :bigint           not null, primary key
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  category_id :integer          not null
#  user_id     :integer          not null
#
# Indexes
#
#  index_user_categories_on_user_id_and_category_id  (user_id,category_id) UNIQUE
#
require 'rails_helper'

RSpec.describe UserCategory, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
