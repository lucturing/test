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
class CardProduct < ApplicationRecord
  PHYSICAL_KEY = 'physical'
  VIRTUAL_KEY = 'virtual'
  ACTIVE_KEY = 'active'

  scope :active, -> { where(status: ACTIVE_KEY) }
  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }
  scope :defaults, -> { where(default: true) }
  scope :companion, -> { where(eligible_companion: true) }
  scope :not_companion, -> { where(eligible_companion: false) }

  class << self
    def sync_upstream
      response =
        Vault::Client
          .new(context: Vault::Client::TP_FBO_KEY)
          .card_product_api
          .all
      response
        .data
        .data
        .map do |tp_cp|
          unless exists?(external_id: tp_cp['id'])
            create(
              external_id: tp_cp['id'],
              modality: CardProduct::VIRTUAL_KEY,
              status: 'active',
              bank_client: Vault::Client::TP_FBO_KEY
            )
          end
        end
    end

    def default_physical(
      bank_client: Vault::Client::TP_FBO_KEY,
      account_type: Account::JOINT_TYPE
    )
      if account_type == Account::JOINT_TYPE
          where(eligible_joint: true)
        else
          where(eligible_individual: true)
        end.active
        .not_companion
        .defaults
        .find_by(modality: PHYSICAL_KEY, bank_client: bank_client)
    end

    def default_companion_physical(bank_client: Vault::Client::TP_FBO_KEY)
      companion.active.find_by(modality: PHYSICAL_KEY, bank_client: bank_client)
    end

    def default_virtual(
      bank_client: Vault::Client::TP_FBO_KEY,
      account_type: Account::JOINT_TYPE
    )
      if account_type == Account::JOINT_TYPE
          where(eligible_joint: true)
        else
          where(eligible_individual: true)
        end.active
        .not_companion
        .defaults
        .find_by(modality: VIRTUAL_KEY, bank_client: bank_client)
    end

    def default_rotating_virtual_for_account(account:, user:)
      base =
        where(modality: VIRTUAL_KEY, bank_client: account.bank_client)
          .not_companion.active
      return base.first if account.demo?
      products =
        if account.individual?
          base.where(eligible_individual: true)
        else
          base.where(eligible_joint: true)
        end.order(:position).to_a

      existing_card_count = user.cards.where(account: account).virtual.count
      return products.first unless existing_card_count >= 1

      products[existing_card_count % products.count]
    end
  end

  def vault_client
    @vault_client ||= Vault::Client.new(context: Vault::Client::TP_FBO_KEY)
  end

  def upstream_data
    vault_client.card_product_api.get(id: external_id).data
  end

  def virtual?
    modality == VIRTUAL_KEY
  end

  def physical?
    modality == PHYSICAL_KEY
  end
end
