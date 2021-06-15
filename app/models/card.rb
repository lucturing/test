# == Schema Information
#
# Table name: cards
#
#  id                  :bigint           not null, primary key
#  activated_at        :datetime
#  bank_client         :string           default("miser"), not null
#  demo                :boolean          default(FALSE), not null
#  last_four           :integer          not null
#  last_transaction_at :datetime
#  status              :string           default("pending"), not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_id          :integer          not null
#  tp_id               :string           not null
#  user_id             :integer          not null
#
# Indexes
#
#  index_cards_on_account_id           (account_id)
#  index_cards_on_demo                 (demo)
#  index_cards_on_last_transaction_at  (last_transaction_at)
#  index_cards_on_tp_id                (tp_id) UNIQUE
#  index_cards_on_user_id              (user_id)
#

class Card < ApplicationRecord
  belongs_to :account
  belongs_to :user

  scope :unactivated, -> { where(status: 'pending') }
  scope :active, -> { where(status: 'active') }
  scope :not_demo, -> { where(demo: false) }

<<<<<<< HEAD
  has_many :limit_restrictions, as: :limited_object

  after_create :generate_limit_restriction
=======
  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }
  scope :miser, -> { where(bank_client: Vault::Client::TP_MISER_KEY) }
>>>>>>> dfe624c6b4cee64743f16741449f7cd0195d0094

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
end
