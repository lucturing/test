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
  has_many :memos, as: :source

  validates_presence_of :account_id, :amount_in_cents, :name

  scope :pending, -> { where(posted_at: nil).where.not(authorized_at: nil) }
  scope :posted, -> { where.not(posted_at: nil) }

  def credit?
    !debit?
  end

  def debit?
    amount_in_cents > 0
  end
end
