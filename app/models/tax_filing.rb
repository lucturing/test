# == Schema Information
#
# Table name: tax_filings
#
#  id                           :bigint           not null, primary key
#  billed_at                    :datetime
#  billing_status               :string
#  federal_return_status        :string
#  federal_tax_liability        :integer
#  filing_cancelled_at          :datetime
#  filing_completed_at          :datetime
#  filing_started_at            :datetime
#  filing_submitted_at          :datetime
#  filing_type                  :string
#  last_data_update_at          :datetime
#  last_federal_submission_date :date
#  last_state_submission_date   :date
#  next_update_at               :datetime
#  only_filing_federal          :boolean
#  raw_data                     :jsonb            not null
#  state_filed_in               :string
#  state_return_status          :string
#  state_tax_liability          :integer
#  status                       :string           default("NOT_STARTED")
#  user_touched                 :boolean          default(FALSE), not null
#  year                         :integer          not null
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  april_model_id               :string
#  parent_id                    :bigint
#  user_id                      :bigint           not null
#
# Indexes
#
#  index_tax_filings_on_billing_status       (billing_status)
#  index_tax_filings_on_last_data_update_at  (last_data_update_at)
#  index_tax_filings_on_parent_id            (parent_id)
#  index_tax_filings_on_status               (status)
#  index_tax_filings_on_user_id              (user_id)
#  index_tax_filings_on_user_id_and_year     (user_id,year) UNIQUE
#  index_tax_filings_on_year                 (year)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
class TaxFiling < ApplicationRecord
  JOINT_FILING_KEY = 'MARRIED_FILING_JOINTLY'
  FILED_AND_ACCEPTED_KEY = 'ACCEPTED'
  APRIL_STATUSES = %w[
    NOT_STARTED
    QUESTIONNAIRE_IN_PROGRESS
    FILED
    ACCEPTED
    REJECTED
    CANCELLED_BY_USER
  ].freeze

  FILING_TYPES = %w[
    SINGLE,
    MARRIED_FILING_JOINTLY,
    MARRIED_FILING_SEPARATELY,
    HEAD_OF_HOUSEHOLD,
    QUALIFYING_WIDOWER
  ].freeze

  belongs_to :user
  belongs_to :parent, optional: true, class_name: 'TaxFiling'
  has_many :internal_adjustments, as: :source

  after_save :handle_associated_filings, if: :saved_change_to_filing_type
  after_save :handle_billing, if: :should_now_bill?
  after_save :notify_subscriptions
  after_create :enqueue_updates

  class << self
    def current_filing_year
      Date.current.year - 1
    end
  end

  def joint?
    filing_type === JOINT_FILING_KEY
  end

  def enqueue_updates(no_wait: false)
    # if no_wait
      April::UpdaterJob.perform_later(id: id)
    # else
      # batch will pick it up
      # update(next_update_at: 1.minute.from_now)
    end
  end

  def update_from_source
    April::Updater.new(tax_filing: self).process
  end

  def should_now_bill?
    saved_change_to_status? && successful? && internal_adjustments.empty? &&
      !billed_at && !locked?
  end

  def handle_billing
    return false if billed_at.present?
    April::Biller.new(tax_filing: self).process
  end

  def locked?
    parent_id?
  end

  def successful?
    status == FILED_AND_ACCEPTED_KEY
  end

  def filing_users
    return @filing_users if @filing_users
    if joint?
      partner_ids = user.teams.map(&:members).flatten
      @filing_users = User.where(id: partner_ids + [user_id])
    else
      User.where(id: [user_id])
    end
  end

  # if status is joint, update partner filings to lock them. if status isnt
  # find or create for all partners and make sure its unlocked.
  # @todo this breaks in zetaverse
  def handle_associated_filings
    return unless filing_type # this is nil to start.

    partners = user.teams.map(&:members).flatten
    filings = []
    partners.map do |partner|
      # sometimes race conditions happen. 👀 🐉
      filings << partner.tax_filings.find_or_create_by(year: year)
    end

    parent = joint? ? self : nil
    filings.map do |f|
      next if f.id == id
      f.update(parent: parent)
    end
  end

  def notify_subscriptions
    PusherClient.new.trigger(
      channel: "private-tax-filings-#{user_id}",
      message: 'filing updated'
    )
  end
end
