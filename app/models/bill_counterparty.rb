# == Schema Information
#
# Table name: bill_counterparties
#
#  id                       :bigint           not null, primary key
#  city                     :string
#  deleted_at               :datetime
#  deleter_type             :string
#  email                    :string
#  merchant_code            :string
#  name                     :string
#  payment_method           :string           default("tracked"), not null
#  requested_payment_method :string
#  state                    :string
#  street_address_1         :string
#  street_address_2         :string
#  tp_registered_at         :datetime
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer          not null
#  creator_id               :integer          not null
#  deleter_id               :integer
#  external_account_id      :string
#  tp_id                    :string
#
# Indexes
#
#  index_bill_counterparties_on_account_id      (account_id)
#  index_bill_counterparties_on_deleted_at      (deleted_at)
#  index_bill_counterparties_on_payment_method  (payment_method)
#  index_bill_counterparties_on_tp_id           (tp_id)
#
class BillCounterparty < ApplicationRecord
  include Migratable

  belongs_to :creator, class_name: 'User'
  belongs_to :account
  belongs_to :deleter, polymorphic: true, optional: true
  has_many :bills

  validates_presence_of :creator_id, :account_id

  before_save :normalize_email

  def normalize_email
    self.email = email&.strip&.downcase
  end

  def mark_deleted(deleter:)
    update(deleted_at: Time.now.utc, deleter: deleter)
  end

  def active?
    !deleted_at
  end
end
