# == Schema Information
#
# Table name: check_deposits
#
#  id                      :bigint           not null, primary key
#  amount_in_cents         :integer          not null
#  back_image_file_name    :string
#  completion_estimate     :datetime
#  front_image_file_name   :string
#  memo                    :string
#  no_error_notify         :boolean          default(FALSE), not null
#  notifications_sent_at   :datetime
#  os_name                 :string
#  os_version              :string
#  release_status          :string
#  sent_at                 :datetime
#  submitted_at            :datetime
#  to_type                 :string           not null
#  tp_error                :string
#  tp_status               :string
#  transaction_appeared_at :datetime
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :integer          not null
#  back_tp_file_id         :string
#  creator_id              :integer          not null
#  front_tp_file_id        :string
#  to_id                   :integer          not null
#  tp_id                   :string
#
# Indexes
#
#  index_check_deposits_on_account_id               (account_id)
#  index_check_deposits_on_creator_id               (creator_id)
#  index_check_deposits_on_to_id_and_to_type        (to_id,to_type)
#  index_check_deposits_on_tp_id                    (tp_id) UNIQUE
#  index_check_deposits_on_tp_status                (tp_status)
#  index_check_deposits_on_transaction_appeared_at  (transaction_appeared_at)
#
class CheckDeposit < ApplicationRecord
  include ApplicationHelper

  LOWER_AMOUNT_BOUNDARY_IN_CENTS = 225_00
  UPPER_AMOUNT_BOUNDARY_IN_CENTS = 552_500
  MAX_BANK_AMOUNT_IN_CENTS = 20_000_00
  PENDING_STATUS = 'pending'
  SUBMITTED_STATUS = 'submitted'
  SENT_STATUS = 'sent'
  ERRORED_STATUS = 'error'
  OCR_FAILED_STATUS = 'canceled_OCR'
  RETURNED_STATUS = 'returned'
  SUBMITTED_STATUSES = [
    SENT_STATUS,
    RETURNED_STATUS,
    SUBMITTED_STATUS,
    ERRORED_STATUS,
    OCR_FAILED_STATUS
  ]
  FAILED_STATUSES = [ERRORED_STATUS, OCR_FAILED_STATUS, RETURNED_STATUS]

  belongs_to :creator, class_name: 'User'
  belongs_to :to, polymorphic: true
  belongs_to :account
  has_many :trans
  has_many :prediction_items, as: :source, dependent: :destroy
  has_many :pending_disbursements, as: :source, dependent: :destroy
  has_many :tran_events, primary_key: :tp_id, foreign_key: :check_id
  has_many :traces, as: :source

  validates :amount_in_cents, :to_type, :to_id, :creator_id, presence: true

  scope :in_tp, -> { where.not(tp_id: nil) }

  scope :in_processing,
        lambda {
          where(
            submitted_at: 30.days.ago.beginning_of_day..Time.now.utc,
            tp_status: %w[pending submitted sent]
          )
        }
  scope :not_errored,
        -> { where.not(tp_status: [ERRORED_STATUS, OCR_FAILED_STATUS]) }

  after_create :run_predictions
  after_update :update_prediction_data, if: :should_update_prediction_data?
  after_save :update_completion_estimate,
             if: :saved_change_to_transaction_appeared_at?

  alias_attribute :status, :tp_status
  alias_attribute :error, :tp_error

  class << self
    def enqueue_status_updates
      in_tp.in_processing.find_each do |deposit|
        CheckDeposits::UpdaterJob.perform_later(id: deposit.id)
      end
    end

    def for_account_on_hold(account:)
      where(account:).where('completion_estimate > ?', Date.current)
    end
  end

  def should_update_prediction_data?
    saved_change_to_tp_status? || saved_change_to_completion_estimate? ||
      saved_change_to_transaction_appeared_at?
  end

  def update_completion_estimate
    return if completion_estimate

    if trans.first.present?
      update(completion_estimate: trans.first.occurred_at)
    else
      update(completion_estimate: derived_completion_estimate)
    end
  end

  def derived_completion_estimate
    BankingDaysFrom.new(from: submitted_at, days_to_add: 2).calculate
  end

  def update_from_tp
    CheckDeposits::Updater.new(check_deposit: self).process
    Accounts::Updater.new(account:, force_refresh: true).process
    reload
  end

  def back_image_url
    SecureFiles::CheckImageUploader.get_url_for(back_image_file_name)
  end

  def front_image_url
    SecureFiles::CheckImageUploader.get_url_for(front_image_file_name)
  end

  def vault_client
    @vault_client ||= Vault::Client.new(context: account.bank_client)
  end

  def upstream_data
    vault_client.check_deposit_api.get(id: tp_id).data
  end

  def run_predictions
    PredictionItem.create(
      source: self,
      amount_in_cents:,
      amount_type: 'credit',
      code: 'check_deposit',
      status: 'active',
      confidence_score: 100,
      account:
    )
  end

  def prediction_update_params
    if transaction_appeared_at? ||
       tp_status.in?(%w[error returned canceled canceled_OCR])
      { expired_at: Time.current }
    else
      h =
        if completion_estimate
          { display_date: completion_estimate, expire_on: completion_estimate }
        else
          {}
        end
      h[:expired_at] = nil if completion_estimate &&
                              completion_estimate > Date.today
      h
    end
  end

  def update_prediction_data
    return true unless prediction_items.present?

    prediction_items.update(amount_in_cents:)

    prediction_items.map do |pi|
      if prediction_update_params.keys.present?
        pi.possible_trans.not_expired.update_all(prediction_update_params)
      end
    end
  end

  def derived_transaction_name
    Namers::CheckDeposit.new(source: self).name
  end

  def released_amount_in_cents
    @released_amount_in_cents ||= tran_events.sum(:amount_in_cents)
  end

  def derived_release_status
    if status == 'error' || status == 'returned'
      return 'completed'
    elsif tran_events.empty?
      return 'processing'
    elsif released_amount_in_cents == amount_in_cents
      return 'completed'
    end

    # now we're in cases where the full amount hasnt been released
    # but the release amounts dont line up with the 'stages' b/c its per
    # day across the account, not on a per check basis.
    # there wont be any more than 3 tran events b/c of the way the release staging
    # works, so we're going to use quantity to dictate what stage
    if tran_events.one? &&
       tran_events.sum(:amount_in_cents) <= LOWER_AMOUNT_BOUNDARY_IN_CENTS
      'first_release'
    elsif tran_events.count == 2 ||
          tran_events.sum(:amount_in_cents) == UPPER_AMOUNT_BOUNDARY_IN_CENTS
      'second_release'
    else
      'completed'
    end
  end

  def update_release_status
    update(release_status: derived_release_status)
  end

  def release_status_message
    return unless release_status

    if release_status == 'processing'
      'Processing'
    elsif release_status.include?('_release')
      amt =
        if release_status == 'first_release'
          if amount_in_cents < LOWER_AMOUNT_BOUNDARY_IN_CENTS
            amount_in_cents
          else
            LOWER_AMOUNT_BOUNDARY_IN_CENTS
          end
        elsif release_status == 'second_release'
          if amount_in_cents < UPPER_AMOUNT_BOUNDARY_IN_CENTS
            amount_in_cents
          else
            UPPER_AMOUNT_BOUNDARY_IN_CENTS
          end
        end

      "#{cents_to_dollars_string(amt)} Funds Released"
    end
  end
end
