# == Schema Information
#
# Table name: cards
#
#  id                  :bigint           not null, primary key
#  activated_at        :datetime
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

  has_many :limit_restrictions, as: :limited_object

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
end
