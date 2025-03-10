# == Schema Information
#
# Table name: subscription_invoices
#
#  id                         :bigint           not null, primary key
#  amount_in_cents            :integer
#  billing_cancelation_reason :string
#  billing_canceled_at        :datetime
#  billing_completed_at       :datetime
#  date_of_billing            :date
#  error_message              :string
#  original_date_of_billing   :date
#  refund_reason              :string
#  refunded_at                :datetime
#  status                     :string
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  account_id                 :integer
#  refunder_id                :integer
#  subscription_id            :integer
#
# Indexes
#
#  index_subscription_invoices_on_account_id       (account_id)
#  index_subscription_invoices_on_date_of_billing  (date_of_billing)
#  index_subscription_invoices_on_status           (status)
#  index_subscription_invoices_on_subscription_id  (subscription_id)
#  uniq_invoice_dates                              (subscription_id,date_of_billing) UNIQUE
#
class SubscriptionInvoice < ApplicationRecord
  GRACE_PERIOD_DAYS = 14
  PENDING_KEY = 'pending'.freeze
  COMPLETED_KEY = 'completed'.freeze
  CANCELED_KEY = 'canceled'.freeze
  REFUNDED_KEY = 'refunded'.freeze
  BILLING_ERROR_KEY = 'billing_error'.freeze
  DEAD_KEY = 'dead'.freeze

  STATUSES = [
    PENDING_KEY,
    COMPLETED_KEY,
    CANCELED_KEY,
    REFUNDED_KEY,
    BILLING_ERROR_KEY,
    DEAD_KEY
  ].freeze

  belongs_to :subscription
  belongs_to :account
  belongs_to :refunder, class_name: Admin.name, optional: true

  validates :amount_in_cents, numericality: { greater_than_or_equal_to: 0 }
  validates :date_of_billing,
            :amount_in_cents,
            :subscription_id,
            :account_id,
            :status,
            presence: true
  validates :status, inclusion: { in: STATUSES }
  scope :processable,
        lambda {
          where(billing_completed_at: nil)
            .where.not(status: [COMPLETED_KEY, CANCELED_KEY, REFUNDED_KEY])
        }
  scope :unprocessed,
        lambda {
          where(billing_completed_at: nil)
            .where.not(
              status: [
                COMPLETED_KEY,
                CANCELED_KEY,
                REFUNDED_KEY,
                BILLING_ERROR_KEY,
                DEAD_KEY
              ]
            )
        }
  scope :pending, -> { where(status: PENDING_KEY) }

  class << self
    def for_dunning
      joins(:subscription).where(
        status: SubscriptionInvoice::BILLING_ERROR_KEY,
        subscription: {
          status: Subscription::ACTIVE_KEY
        }
      )
    end
  end

  def completed?
    status == COMPLETED_KEY
  end

  def canceled?
    status == CANCELED_KEY
  end

  def send_billing_reminder_email?
    billing_reminder_cache.value.blank?
  end

  def record_billing_reminder_sent
    billing_reminder_cache.set(Time.current)
  end

  def notify_subscribers
    return unless status == BILLING_ERROR_KEY
    return unless send_billing_reminder_email?

    subscription
      .subscriber
      .members
      .map do |user|
        SubscriptionMailer.invoice_past_due(user:, invoice: self).deliver
        record_billing_reminder_sent
      end
  end

  private

  def billing_reminder_cache
    @billing_reminder_cache ||= Caching::SimpleValue
                                .new(
                                  "subscription-invoice-#{id}-BILLING_REMINDER", expire_in: 35.hours
                                )
  end
end
