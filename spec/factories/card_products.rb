# == Schema Information
#
# Table name: card_products
#
#  id                       :bigint           not null, primary key
#  bank_client              :string           default("miser"), not null
#  modality                 :string           default("physical"), not null
#  status                   :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  card_back_image_file_id  :string
#  card_front_image_file_id :string
#  external_id              :string           not null
#
# Indexes
#
#  index_card_products_on_external_id  (external_id) UNIQUE
#  index_card_products_on_status       (status)
#
FactoryBot.define do
  factory :card_product do
    card_front_image_file_id { "MyString" }
    card_back_image_file_id { "MyString" }
    status { "MyString" }
    modality { "MyString" }
    external_id { "MyString" }
    bank_client { "MyString" }
  end
end
