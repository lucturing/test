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
#  submitted_at            :datetime
#  to_type                 :string           not null
#  tp_error                :string
#  tp_status               :string
#  transaction_appeared_at :datetime
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  back_tp_file_id         :string
#  creator_id              :integer          not null
#  front_tp_file_id        :string
#  to_id                   :integer          not null
#  tp_id                   :string
#
# Indexes
#
#  index_check_deposits_on_creator_id               (creator_id)
#  index_check_deposits_on_to_id_and_to_type        (to_id,to_type)
#  index_check_deposits_on_tp_id                    (tp_id) UNIQUE
#  index_check_deposits_on_tp_status                (tp_status)
#  index_check_deposits_on_transaction_appeared_at  (transaction_appeared_at)
#
class CheckDeposit < ApplicationRecord
  DEPOSIT_LIMIT_IN_CENTS = 25_000_00
  belongs_to :creator, class_name: 'User'
  belongs_to :to, polymorphic: true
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

  after_create :run_predictions
  after_update :update_prediction_data, if: :should_update_prediction_data?

  class << self
    def enqueue_status_updates
      in_tp.in_processing.find_each do |deposit|
        CheckDeposits::StatusCheckerJob.perform_later(id: deposit.id)
      end
    end

    def for_account_on_hold(account:)
      where(to: account).or(CheckDeposit.where(to: account.users.first.goals))
        .where('completion_estimate > ?', Date.today)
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
    Accounts::Updater.new(account: deposit_account).process(force_refresh: true)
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
    elsif to_type == 'Goal'
      to.primary_account
    else
      nil
    end
  end

  def deposit_params
    @deposit_params ||=
      {
        account_id: deposit_account.tp_id,
        amount: '%.2f' % (amount_in_cents.to_f / 100),
        back_image_file_id: back_tp_file_id,
        front_image_file_id: front_tp_file_id,
        device: { os_name: os_name, os_version: os_version },
        person_id: creator.tp_person_id
      }
  end

  def deposit
    if tp_id.present?
      raise Exception.new("#{self.class} ##{id} has already been submitted")
    end
    Treasury::CheckDeposit.new.create(params: deposit_params)
  end

  # DO NOT USE PROGAMMATICALLY. ONLY USE IF YOU KNOW WHAT YOURE DOING
  def reprocess
    front_path = "#{Rails.root}/front-#{id}.jpg"
    back_path = "#{Rails.root}/back-#{id}.jpg"
    front_file =
      SecureFiles::CheckImageUploader.get_object_for(front_image_file_name).get(
        response_target: front_path
      )
    back_file =
      SecureFiles::CheckImageUploader.get_object_for(back_image_file_name).get(
        response_target: back_path
      )

    front_response =
      Treasury::Response.new(
        Treasury::File.new.client.write_connection.post do |req|
          req.url '/file'
          req.headers['Content-Type'] = 'image/jpeg'
          req.body = File.read(front_path)
        end
      )

    front_done = false
    if front_response.data['id']
      self.front_tp_file_id = front_response.data['id']
      front_done = true
    end

    back_response =
      Treasury::Response.new(
        Treasury::File.new.client.write_connection.post do |req|
          req.url '/file'
          req.headers['Content-Type'] = 'image/jpeg'
          req.body = File.read(back_path)
        end
      )

    back_done = false
    if back_response.data['id']
      self.back_tp_file_id = back_response.data['id']
      back_done = true
    end

    if front_done && back_done
      self.tp_id = nil
      self.tp_error = nil
      self.no_error_notify = true
      save
      deposit_response = deposit
      if deposit_response.data['id']
        update(
          tp_id: deposit_response.data['id'],
          tp_status: deposit_response.data['status'],
          submitted_at: Time.now.utc
        )
        File.delete(front_path)
        File.delete(back_path)
      end
    else
      raise Exception.new("could not reprocess Check ##{id}")
    end
  end

  def run_predictions
    PredictionItem.create(
      source: self,
      amount_in_cents: amount_in_cents,
      amount_type: 'credit',
      code: 'check_deposit',
      status: 'active',
      confidence_score: 100,
      account: deposit_account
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
end
