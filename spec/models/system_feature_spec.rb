# == Schema Information
#
# Table name: system_features
#
#  id         :bigint           not null, primary key
#  feature    :string
#  value      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_system_features_on_feature  (feature)
#
require 'rails_helper'

RSpec.describe SystemFeature, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
