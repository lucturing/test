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

  LOWER_AMOUNT_BOUNDARY_IN_CENTS = 20_000
  UPPER_AMOUNT_BOUNDARY_IN_CENTS = 552_500
  ERRORED_STATUS = 'error'
  SUBMITTED_STATUSES = ['sent', 'returned', 'submitted', ERRORED_STATUS]

  belongs_to :creator, class_name: 'User'
  belongs_to :to, polymorphic: true
  belongs_to :account
  has_many :trans
  has_many :prediction_items, as: :source, dependent: :destroy
  has_many :pending_disbursements, as: :source, dependent: :destroy

  validates :amount_in_cents, :to_type, :to_id, :creator_id, presence: true

  scope :in_tp, -> { where.not(tp_id: nil) }

  scope :in_processing,
        lambda {
          where(
            submitted_at: 30.days.ago.beginning_of_day..Time.now.utc,
            tp_status: %w[pending submitted sent]
          )
        }
  scope :not_errored, -> { where.not(tp_status: ERRORED_STATUS) }

  after_create :run_predictions
  after_update :update_prediction_data, if: :should_update_prediction_data?

  alias_attribute :status, :tp_status
  alias_attribute :error, :tp_error

  class << self
    def enqueue_status_updates
      in_tp.in_processing.find_each do |deposit|
        CheckDeposits::UpdaterJob.perform_later(id: deposit.id)
      end
    end

    def for_account_on_hold(account:)
      where(account: account).where('completion_estimate > ?', Date.current)
    end
  end

  def should_update_prediction_data?
    saved_change_to_tp_status? || saved_change_to_completion_estimate? ||
      saved_change_to_transaction_appeared_at?
  end

  def update_completion_estimate
    CheckDeposits::CompletionEstimator.new(check_deposit: self).update
  end

  def update_from_tp
    CheckDeposits::Updater.new(check_deposit: self).process
    Accounts::Updater.new(account: account).process(force_refresh: true)
    self.reload
  end

  def back_image_url
    SecureFiles::CheckImageUploader.get_url_for(back_image_file_name)
  end

  def front_image_url
    SecureFiles::CheckImageUploader.get_url_for(front_image_file_name)
  end

  def deposit_account
    if to_type == 'Account'
      to
    elsif to.is_a? Subaccount
      to.account
    else
      nil
    end
  end

  def vault_client
    @vault_client ||= Vault::Client.new(context: account.bank_client)
  end

  def upstream_data
    vault_client.check_deposit_api.get(id: tp_id).data
  end

  def deposit
    if tp_id.present?
      raise Exception.new("#{self.class} ##{id} has already been submitted")
    end
    vault_client.check_deposit_api.create(params: deposit_params)
  end

  def deposit_params
    {
      account_id: account.tp_id,
      amount: '%.2f' % (amount_in_cents.to_f / 100),
      back_image_file_id: back_tp_file_id,
      front_image_file_id: front_tp_file_id,
      device: {
        os_name: os_name,
        os_version: os_version
      },
      person_id: creator.owner_id_for_account(account)
    }
  end

  def run_predictions
    PredictionItem.create(
      source: self,
      amount_in_cents: amount_in_cents,
      amount_type: 'credit',
      code: 'check_deposit',
      status: 'active',
      confidence_score: 100,
      account: account
    )
  end

  def update_prediction_data
    return true unless prediction_items.present?
    prediction_items.update(amount_in_cents: amount_in_cents)

    prediction_items.map do |pi|
      to_update =
        if tp_status.in?(%w[error returned canceled])
          { expired_at: Time.now.utc }
        else
          completion_estimate ? { display_date: completion_estimate } : {}
        end
      if to_update.keys.present?
        pi.possible_trans.not_expired.update_all(to_update)
      end
    end
  end

  def derived_transaction_name
    Transactions::Namer.name_from_check_deposit(to: to, status: status)
  end

  def update_release_status
    if status == 'error' || status == 'returned'
      update(release_status: 'completed')
      return
    end

    # if no transactions, its still processing
    if trans.empty?
      update(release_status: 'processing')
      return
    end

    release_status =
      if amount_in_cents <= LOWER_AMOUNT_BOUNDARY_IN_CENTS
        # 1 tx expected for <= 200
        'completed'
      elsif amount_in_cents > LOWER_AMOUNT_BOUNDARY_IN_CENTS &&
            amount_in_cents <= UPPER_AMOUNT_BOUNDARY_IN_CENTS
        # 2 tx expected - 1 for 200 and 1 for remainder
        trans.one? ? 'first_release' : 'completed'
      elsif amount_in_cents > UPPER_AMOUNT_BOUNDARY_IN_CENTS
        # 3 tx expected - 1 for 200, 1 for 532500, and 1 for remainder
        if trans.one?
          'first_release'
        elsif trans.two?
          'second_release'
        else
          'completed'
        end
      end

    update(status: release_status)
  end

  def release_status_message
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
    else
      nil
    end
  end
end
