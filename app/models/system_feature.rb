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
class SystemFeature < ApplicationRecord
  def self.get(feature:)
    find_by(feature: feature)
  end

  def self.set(feature:, value:)
    find_or_create_by(feature: feature).update(value: value)
  end
end
