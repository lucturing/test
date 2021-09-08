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
class CardProduct < ApplicationRecord
  scope :active, -> { where(status: 'active') }
  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }

  def self.physical_fbo_card_product
    all.active.fbo.find_by(modality: 'physical')
  end

  def self.virtual_fbo_card_product
    all.active.fbo.find_by(modality: 'virtual')
  end

  def virtual?
    modality == 'virtual'
  end
end
