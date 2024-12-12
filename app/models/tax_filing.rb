# == Schema Information
#
# Table name: tax_filings
#
#  id                           :bigint           not null, primary key
#  billed_at                    :datetime
#  billing_status               :string
#  estimator_amount_in_cents    :integer
#  estimator_status             :string           default("NOT_STARTED"), not null
#  estimator_updated_at         :datetime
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
  JOINT_FILING_KEY = 'MFJ'
  FILED_AND_ACCEPTED_KEY = 'ACCEPTED'
  APRIL_STATUSES = %w[
    NOT_STARTED
    QUESTIONNAIRE_IN_PROGRESS
    FILED
    ACCEPTED
    REJECTED
    CANCELLED_BY_USER
    CANCELLED
  ].freeze

  FILING_TYPES = %w[SINGLE, MFJ, MFS, HOH, QW].freeze

  belongs_to :user
  belongs_to :parent, optional: true, class_name: 'TaxFiling'
  has_many :internal_adjustments, as: :source

  before_save :update_timestamps

  after_save :handle_associated_filings, if: :saved_change_to_filing_type
  after_save :handle_billing, if: :should_now_bill?
  after_save :instrument_update
  after_create :update_from_create

  class << self
    def current_filing_year
      2024
    end
  end

  def will_save_change_to_filing_data?
    will_save_change_to_status? || will_save_change_to_filing_type? || will_save_change_to_state_filed_in? || will_save_change_to_state_return_status? || will_save_change_to_federal_return_status? || will_save_change_to_federal_tax_liability? || will_save_change_to_state_tax_liability? || will_save_change_to_only_filing_federal?
  end

  def update_timestamps
    if will_save_change_to_estimator_amount_in_cents? || will_save_change_to_estimator_status?
      self.estimator_updated_at = Time.current
    end

    return unless will_save_change_to_filing_data?

    self.last_data_update_at = Time.current
  end

  def joint?
    filing_type == JOINT_FILING_KEY
  end

  def update_from_create
    update_from_source(async: true)
  end

  def update_from_source(async: false)
    if async
      April::UpdaterJob.perform_later(id:)
    else
      April::Updater.new(tax_filing: self).process
    end
  end

  def should_now_bill?
    saved_change_to_status? && successful? && internal_adjustments.empty? &&
      !billed_at && !locked?
  end

  # not billing anymore.
  def handle_billing
    true
    # return false if billed_at.present?
    # April::Biller.new(tax_filing: self).process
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
      filings << partner.tax_filings.find_or_create_by(year:)
    end

    parent = joint? ? self : nil
    filings.map do |f|
      next if f.id == id

      f.update(parent:)
    end
  end

  def instrument_update
    Sockets::Deliverer.new(
      obj: self,
      event: Sockets::Deliverer::EVENTS[:tax_filing_update]
    ).process
  end

  def usable_status
    parent ? parent.status : status
  end

  def estimator_card_title
    if estimator_amount_in_cents && estimator_amount_in_cents < 0
      'Your estimated tax owed'
    elsif estimator_amount_in_cents && estimator_amount_in_cents > 0
      'Your estimated tax refund'
    elsif estimator_status != 'NOT_STARTED'
      'Your estimated tax refund'
    else
      'Get a quick estimate'
    end
  end

  def estimator_card_amount_in_cents
    estimator_amount_in_cents
  end

  def estimator_card_subtitle
    if !estimator_amount_in_cents.nil?
      "Last calculated on #{(estimator_updated_at || Time.current).strftime('%b %d, %Y')}. Tap to update."
    elsif estimator_status != 'NOT_STARTED'
      'You started calculating your estimated refund. Tap to finish.'
    else
      'Not ready to file yet? Start here to calculate your estimated refund for free.'
    end
  end

  def overview_ad_title
    if usable_status == 'NOT_STARTED' || usable_status == 'CANCELLED_BY_USER'
      'File your taxes. 100% free.'
    elsif usable_status.in?(%w[QUESTIONNAIRE_IN_PROGRESS IN_PROGRESS])
      'Finish your 2024 taxes'
    elsif usable_status == 'FILED'
      "You've filed your taxes"
    elsif usable_status == 'ACCEPTED'
      'Your taxes were accepted'
    elsif usable_status == 'REJECTED'
      'Your taxes need review!'
    elsif usable_status == 'CANCELLED'
      'Unfortunately, Zeta Taxes are not available to you at this time.'
    else
      'File your taxes 100% free. Maximum refund guaranteed.'
    end
  end

  def overview_ad_cta_text
    if usable_status == 'NOT_STARTED' || usable_status == 'CANCELLED_BY_USER'
      'Maximum refund guaranteed. Start filing today.'
    elsif usable_status.in?(%w[QUESTIONNAIRE_IN_PROGRESS IN_PROGRESS])
      'The deadline to submit your taxes is April 15!'
    elsif usable_status == 'FILED'
      'Congrats, your 2024 taxes are currently under review.'
    elsif usable_status == 'ACCEPTED'
      'Woohoo, your 2024 taxes are complete!'
    elsif usable_status == 'REJECTED'
      "There was a problem with your submission. Let's fix it."
    else
      ''
    end
  end

  def overview_ad_bg_color
    '#F1E08A'
  end

  def overview_ad_cta_location
    if usable_status == 'NOT_STARTED'
      'details'
    elsif usable_status.in?(%w[QUESTIONNAIRE_IN_PROGRESS IN_PROGRESS])
      'details'
    elsif usable_status == 'FILED'
      'details'
    elsif usable_status == 'ACCEPTED'
      'summary'
    elsif usable_status == 'REJECTED'
      'summary'
    elsif usable_status == 'CANCELLED_BY_USER'
      'details'
    elsif usable_status == 'CANCELLED'
      'details'
    else
      'details'
    end
  end
end
