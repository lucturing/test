# == Schema Information
#
# Table name: trans
#
#  id              :bigint           not null, primary key
#  activity_type   :string
#  amount_in_cents :integer          not null
#  description     :string
#  name            :string           not null
#  occurred_at     :datetime
#  pending         :boolean          default(FALSE)
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :integer          not null
#  gal_id          :string           not null
#
# Indexes
#
#  index_trans_on_account_id   (account_id)
#  index_trans_on_gal_id       (gal_id) UNIQUE
#  index_trans_on_occurred_at  (occurred_at)
#  index_trans_on_pending      (pending)
#

class Tran < ApplicationRecord
  belongs_to :account
  has_one :conversation, as: :source
  has_many :comments, through: :conversation

  validates_presence_of :account_id, :amount_in_cents, :name

  scope :pending, -> { where(pending: true) }
  scope :posted, -> { where(pending: false) }

  scope :credit, -> { where('amount_in_cents < ?', 0) }
  scope :debit, -> { where('amount_in_cents > ?', 0) }

  after_create :handle_create

  def credit?
    !debit?
  end

  def debit?
    amount_in_cents > 0
  end

  def can_be_commented_on_by?(user)
    [account.user.id, account.user.partner&.id].compact.include?(user.id)
  end

  def convo_title
    name
  end

  def handle_create

  end
end
