# == Schema Information
#
# Table name: cards
#
#  id                   :bigint           not null, primary key
#  activated_at         :datetime
#  bank_client          :string           default("miser"), not null
#  demo                 :boolean          default(FALSE), not null
#  first_transaction_at :datetime
#  fulfillment_status   :string
#  last_four            :string           not null
#  last_transaction_at  :datetime
#  pin_is_set           :boolean          default(FALSE), not null
#  status               :string           default("unactivated"), not null
#  terminated_at        :datetime
#  termination_reason   :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :integer          not null
#  card_product_id      :integer
#  tp_id                :string           not null
#  user_id              :integer          not null
#
# Indexes
#
#  index_cards_on_account_id           (account_id)
#  index_cards_on_activated_at         (activated_at)
#  index_cards_on_card_product_id      (card_product_id)
#  index_cards_on_demo                 (demo)
#  index_cards_on_last_transaction_at  (last_transaction_at)
#  index_cards_on_status               (status)
#  index_cards_on_tp_id                (tp_id) UNIQUE
#  index_cards_on_user_id              (user_id)
#

class Card < ApplicationRecord
  USER_EDITABLE_STATUS_CODES = %w[active suspended terminated]
  STATUS_CODES = %w[unactivated active suspended terminated]
  TERMINATION_REASONS = %w[damaged lost stolen]

  belongs_to :account
  belongs_to :user
  belongs_to :card_product, optional: true

  STATUS_CODES.map { |code| scope code.to_sym, -> { where(status: code) } }

  scope :not_demo, -> { where(demo: false) }

  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }
  scope :miser, -> { where(bank_client: Vault::Client::TP_MISER_KEY) }

  delegate :vault_client, to: :account
  def activate!
    update(status: 'active')
    ActivityEvent.create(
      user: account.users.first, event: 'card_activated', meta: { id: id }
    )
  end

  def unfreeze!
    update(status: 'active')
    ActivityEvent.create(
      user: account.users.first, event: 'card_unfrozen', meta: { id: id }
    )
  end

  def freeze!
    update(status: 'frozen')
    ActivityEvent.create(
      user: account.users.first, event: 'card_frozen', meta: { id: id }
    )
  end

  def replace!(reason:)
    update(status: reason)
    ActivityEvent.create(
      user: account.users.first, event: "card_#{reason}", meta: { id: id }
    )
  end

  def generate_limit_restriction
    return false unless activated_at
    return false if status === 'frozen'

    creator =
      Limits::Creator.new(
        creator: account.users.first,
        params: {
          creator_notes: 'automated card limit',
          limited_object_type: self.class.name,
          limited_object_id: id,
          limit_type: 'spend',
          period: 'day',
          amount_in_cents: 50_000,
          activate_on: Time.current
        }
      )
    creator.create
  end
  delegate :vault_client, to: :account
end
