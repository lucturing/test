# == Schema Information
#
# Table name: trans
#
#  id                      :bigint           not null, primary key
#  activity_type           :string
#  amount_in_cents         :integer          not null
#  authorized_at           :datetime
#  billing_amount_in_cents :integer
#  billing_currency_code   :integer
#  description             :string
#  gal_trans_code          :string
#  merchant_desc           :string
#  name                    :string           not null
#  posted_at               :datetime
#  provider_timestamp      :datetime
#  settle_amount_in_cents  :integer
#  settle_currency_code    :integer
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :integer          not null
#  external_trans_id       :string
#  gal_ach_transaction_id  :bigint
#  gal_card_id             :integer
#  gal_id                  :string           not null
#  gal_merchant_id         :bigint
#  gal_original_auth_id    :bigint
#  gal_source_id           :string
#  gal_terminal_id         :bigint
#  provider_id             :string
#
# Indexes
#
#  index_trans_on_account_id  (account_id)
#  index_trans_on_gal_id      (gal_id) UNIQUE
#  index_trans_on_posted_at   (posted_at)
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
