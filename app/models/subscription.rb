# == Schema Information
#
# Table name: subscriptions
#
#  id                          :bigint           not null, primary key
#  amount_in_cents             :integer
#  cancelation_code            :string
#  canceled_at                 :datetime
#  canceler_type               :string
#  deactivate_features_on      :date
#  deactivated_features_at     :datetime
#  first_billing_date          :date
#  force_billed_at             :datetime
#  free_trial_ends_on          :date
#  original_first_billing_date :date
#  original_free_trial_ends_on :date
#  status                      :string
#  subscriber_type             :string
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  billing_account_id          :integer
#  canceler_id                 :integer
#  creator_id                  :integer
#  force_billed_by_user_id     :integer
#  subscriber_id               :integer
#  subscription_plan_id        :integer          not null
#
# Indexes
#
#  index_subscriptions_on_billing_account_id                 (billing_account_id)
#  index_subscriptions_on_status                             (status)
#  index_subscriptions_on_subscriber_type_and_subscriber_id  (subscriber_type,subscriber_id)
#
class Subscription < ApplicationRecord
  ACTIVE_KEY = 'active'
  CANCELED_KEY = 'canceled'
  STATUSES = [ACTIVE_KEY, CANCELED_KEY].freeze

  GENERAL_CANCEL_CODE = 'general'
  SCHEDULE_CHANGE_CANCEL_CODE = 'billing_schedule_change'
  DUNNING_CANCEL_CODE = 'dunning_failed'
  BILLING_ACCOUNT_CLOSED_CODE = 'billing_account_closed'
  DUNNING_DOWNGRADE_FAILED_CODE = 'dunning_downgrade_failed_to_bill'
  HOUSEHOLD_REMOVAL_CODE = 'billing_account_removed_from_household'

  belongs_to :canceler, polymorphic: true, optional: true
  belongs_to :billing_account, class_name: Account.name
  belongs_to :subscription_plan
  belongs_to :subscriber, polymorphic: true
  belongs_to :creator, class_name: User.name, optional: true

  has_many :subscription_teams
  has_many :teams, through: :subscription_teams
  has_many :subscription_invoices

  validates :amount_in_cents, numericality: { greater_than_or_equal_to: 0 }
  validates :first_billing_date,
            :status,
            :billing_account_id,
            :amount_in_cents,
            presence: true

  validates :status, inclusion: { in: STATUSES }

  scope :active, -> { where(status: ACTIVE_KEY) }
  scope :resubscription,
        lambda {
          joins(:subscription_plan).where(
            subscription_plans: { code: SubscriptionPlan::RESUBSCRIPTION_CODES }
          )
        }

  scope :reminder_needed,
        -> { active.where('free_trial_ends_on = ?', 5.days.from_now) }

  after_create :create_subscription_invoices
  after_save :notify_household

  delegate :yearly?, :monthly?, :code, to: :subscription_plan

  def active?
    status == ACTIVE_KEY
  end

  def notify_household
    Sockets::Deliverer.new(
      obj: billing_account.household,
      event: Sockets::Deliverer::EVENTS[:household_update]
    ).process
  end

  def invoice_creator
    @invoice_creator ||= Subscriptions::InvoiceCreator.new(subscription: self)
  end

  def refunder
    @refunder ||=
      if subscription_plan.refund_proration_on_cancelation
        InternalAdjustments::SubscriptionRefunder.new(subscription: self)
      end
  end

  def create_subscription_invoices
    invoice_creator.process
  end

  def last_billed_invoice
    subscription_invoices
      .where('date_of_billing <= ?', Date.today)
      .order(:date_of_billing)
      .last
  end

  def next_invoice
    subscription_invoices
      .where('date_of_billing > ?', Date.today)
      .order(:date_of_billing)
      .first
  end

  def billing_dates
    @billing_dates ||=
      RecurringSchedule.new(
        obj:
          OpenStruct.new(
            frequency: subscription_plan.frequency,
            day_one: first_billing_date.day,
            month_one: first_billing_date.month,
            starts_on: first_billing_date
          )
      ).list
  end

  def notify_subscribers
    return unless cancelation_code == DUNNING_CANCEL_CODE

    subscriber.members.map do |user|
      SubscriptionMailer.nsf_canceled(user:, subscription: self).deliver
    end
  end

  def has_paid?
    subscription_invoices.where(status: SubscriptionInvoice::COMPLETED_KEY)
                         .present?
  end
end
