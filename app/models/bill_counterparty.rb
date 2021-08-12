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
#  original_object_id       :integer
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

  before_save :ensure_payment_method
  before_save :normalize_email

  def normalize_email
    self.email = email&.downcase
  end

  def ensure_payment_method
    if merchant_code
      self.payment_method = 'ach'
    elsif street_address_1.present?
      self.payment_method = 'check'
    else
      self.payment_method = 'tracked'
    end
  end

  def vault_client
    @vault_client ||= Vault::Client.new(context: account.bank_client)
  end

  def payable?
    payment_method.in?(%w[check ach]) && tp_id.present?
  end

  def mark_deleted(deleter:)
    update(deleted_at: Time.now.utc, deleter: deleter)
  end

  def active?
    !deleted_at
  end

  def activatable?
    return false if tp_id.present?
    return true if merchant_code.present?
    street_address_1.present? && city.present? && state.present? &&
      zipcode.present?
  end

  def tp_registration_params
    if merchant_code
      { name: name, account_id: account.tp_id, merchant_code: merchant_code }
    else
      {
        name: name.to_s.gsub(/'/, ''),
        account_id: account.tp_id,
        address: {
          street_line_1: street_address_1,
          street_line_2: street_address_2,
          city: city,
          state: state,
          postal_code: zipcode
        }
      }
    end
  end

  def update_bills_from_activation
    return unless tp_id.present?
    bills.map do |bill|
      bill.update(autopay_enabled_at: Time.now.utc)
      bill.bill_payments.map do |bp|
        bp.set_send_date(force_override: true)
        bp.save
      end
      bill
        .bill_payments
        .where('send_date <= ?', Date.current)
        .update_all(will_deliver: false)
      upcoming = bill.bill_payments.where('send_date > ?', Date.current)
      if upcoming.empty?
        bill.create_upcoming_payments
        upcoming = bill.bill_payments.where('send_date > ?', Date.current)
      end

      upcoming.map do |bp|
        if bp.save
          begin
            bp.enroll_in_tp
          rescue BillPaymentRegistrationError => e
            Raven.capture_message(e.message, extra: { bill_payment_id: bp.id })
          end
        end
      end
    end
  end

  def delivery_email
    if ENV['SERVER_ENV'] == 'production'
      email
    else
      "test+#{ENV['SERVER_ENV'].downcase}-recipient@askzeta.com"
    end
  end
end
