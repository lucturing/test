# == Schema Information
#
# Table name: card_products
#
#  id                       :bigint           not null, primary key
#  bank_client              :string           default("fbo"), not null
#  default                  :boolean          default(FALSE), not null
#  eligible_companion       :boolean          default(FALSE), not null
#  eligible_individual      :boolean          default(FALSE)
#  eligible_joint           :boolean          default(FALSE)
#  icon_bottom_color        :string           default("0D342D"), not null
#  icon_top_color           :string           default("3EB579"), not null
#  internal_name            :string
#  modality                 :string           default("physical"), not null
#  position                 :integer          default(0), not null
#  primary_color            :string
#  restricted_mids          :text             default([]), not null, is an Array
#  secondary_color          :string
#  status                   :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  card_back_image_file_id  :string
#  card_front_image_file_id :string
#  external_id              :string           not null
#
# Indexes
#
#  index_card_products_on_default_and_modality_and_bank_client  (default,modality,bank_client)
#  index_card_products_on_eligible_companion                    (eligible_companion)
#  index_card_products_on_position                              (position)
#  index_card_products_on_status                                (status)
#
require 'rails_helper'

RSpec.describe CardProduct, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
