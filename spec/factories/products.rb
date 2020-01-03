# == Schema Information
#
# Table name: products
#
#  id          :bigint           not null, primary key
#  name        :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  external_id :integer          not null
#
# Indexes
#
#  index_products_on_external_id  (external_id) UNIQUE
#

FactoryBot.define do
  factory :product do
    name { "Checking Product" }

    sequence :external_id do |n|
      n
    end
  end
end
