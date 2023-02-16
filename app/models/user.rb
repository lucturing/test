# == Schema Information
#
# Table name: users
#
#  id                            :bigint           not null, primary key
#  completed_onboarding_at       :datetime
#  demo                          :boolean          default(FALSE), not null
#  failed_login_count            :integer          default(0)
#  failed_two_factor_code_count  :integer          default(0)
#  features                      :text             default([]), is an Array
#  first_name_updated_at         :datetime
#  first_recent_failed_login_at  :datetime
#  fraud_synced_at               :datetime
#  ivr_key_1                     :string
#  ivr_key_2                     :string
#  kyc_application_denied_at     :datetime
#  last_app_version              :integer
#  last_ip                       :string
#  locked_at                     :datetime
#  locked_by_type                :string
#  login_locked_at               :datetime
#  onboarding_status             :string
#  pending_partner_date_of_birth :date
#  pending_partner_first_name    :string
#  pending_partner_last_name     :string
#  pending_relationship_status   :string
#  preferences                   :jsonb            not null
#  previously_recorded_tp_ids    :jsonb            not null
#  reset_password_code           :integer
#  rotate_ivr_keys_at            :datetime
#  seen_ftes                     :text             default([]), is an Array
#  sent_love_note_at             :datetime
#  store_review_prompted_at      :datetime
#  team_name                     :string
#  temp_email                    :string
#  timezone                      :string
#  two_factor_code               :string
#  two_factor_code_issued_at     :datetime
#  user_type                     :string           default("primary"), not null
#  verification_code             :integer
#  verified_at                   :datetime
#  created_at                    :datetime         not null
#  updated_at                    :datetime         not null
#  archived_tp_id                :string
#  archived_tp_person_id         :string
#  cached_global_id              :string
#  cohort_id                     :integer
#  concierge_id                  :integer
#  last_seen_content_update_id   :integer
#  locked_by_id                  :integer
#  pfm_user_id                   :integer          not null
#
# Indexes
#
#  index_users_on_archived_tp_id         (archived_tp_id)
#  index_users_on_archived_tp_person_id  (archived_tp_person_id)
#  index_users_on_cached_global_id       (cached_global_id)
#  index_users_on_cohort_id              (cohort_id)
#  index_users_on_concierge_id           (concierge_id)
#  index_users_on_features               (features) USING gin
#  index_users_on_fraud_synced_at        (fraud_synced_at)
#  index_users_on_ivr_key_1              (ivr_key_1)
#  index_users_on_ivr_key_2              (ivr_key_2)
#  index_users_on_locked_at              (locked_at)
#  index_users_on_pfm_user_id            (pfm_user_id) UNIQUE
#  index_users_on_temp_email             (temp_email)
#  index_users_on_verified_at            (verified_at)
#

class User < ApplicationRecord
  include ProductTestable
  include ReferralOwnerable

  alias_attribute :cohort_features, :features

  DEFAULT_TIMEZONE = 'Central Time (US & Canada)'.freeze
  LOGIN_RETRY_LIMIT = 5
  TWO_FACTOR_EXPIRATION = 5
  TWO_FACTOR_RETRY_LIMIT = 3
  PREPROD_2FA_CODE = '111111'.freeze
  DEMO_EMAIL = 'demo@askzeta.com'
  ONBOARDING_STATUSES = {
    completed: 'completed',
    pending_partner: 'pending_partner',
    error: 'error'
  }
  DEFAULT_ANALYTICS_TARGET = 'mixpanel'
  TEAM_COHORT_ID = 1
  attr_accessor :do_not_email_create

  belongs_to :pfm_user
  belongs_to :concierge, optional: true, class_name: 'Admin'
  belongs_to :locked_by, optional: true, polymorphic: true
  belongs_to :cohort, optional: true

  has_one :profile, dependent: :destroy
  has_one :engagement_profile, as: :source, dependent: :destroy
  has_one :analytics_profile, dependent: :destroy
  has_one :user_risk_score, dependent: :destroy
  has_many :alerts, dependent: :destroy
  has_many :info_change_requests do
    def most_recent_incomplete
      incomplete.order(created_at: :desc).first
    end
  end
  has_many :invitations, foreign_key: :sender_id
  has_many :authored_comments, foreign_key: :creator_id, class_name: 'Comment'
  has_many :user_conversations
  has_many :conversations, through: :user_conversations
  has_many :visible_comments, through: :conversations, source: :comments
  has_many :push_events
  has_many :push_rollups
  has_many :data_sharing_opt_ins
  has_many :device_tokens, dependent: :destroy
  has_many :activity_events
  has_many :user_waitlists
  has_many :waitlists, through: :user_waitlists
  has_many :account_ownerships
  has_many :accounts, through: :account_ownerships
  has_many :bills, through: :accounts
  has_many :accessible_counterparties
  has_many :counterparties, through: :accessible_counterparties
  has_many :recurring_transfers, foreign_key: :creator_id
  has_many :cards
  has_many :email_logs
  has_many :check_deposits, as: :creator
  has_many :card_issue_records
  has_many :external_accounts, foreign_key: :creator_id
  has_many :device_registrations
  has_many :survey_responses
  has_many :person_applications
  has_many :kyc_data, through: :person_applications
  has_many :subaccounts, through: :accounts
  has_many :goals, through: :accounts
  has_many :team_memberships, dependent: :destroy
  has_many :teams, through: :team_memberships
  has_many :active_teams,
           -> { active.with_open_accounts },
           through: :team_memberships,
           source: :team
  has_many :created_teams,
           foreign_key: :creator_id,
           class_name: 'Team',
           dependent: :destroy
  has_many :user_complaints
  has_many :cx_complaints, through: :user_complaints
  has_many :payment_digests
  has_many :risk_datum, as: :source
  has_many :link_logs
  has_many :monitoring_enrollments
  has_many :user_feature_accesses
  has_many :user_features, through: :user_feature_accesses
  has_many :enabled_user_feature_accesses,
           -> { enabled },
           class_name: UserFeatureAccess.name
  has_many :enabled_user_features,
           through: :enabled_user_feature_accesses,
           source: :user_feature
  has_many :app_review_requests
  has_many :tax_filings

  %i[
    first_name
    last_name
    email
    phone_number
    global_tracking_id
    events
    analytics_events
    temporary_auth_token
    universal_id
  ].map { |a| delegate a, to: :pfm_user, allow_nil: true }

  after_create :initialize_identity
  after_create :log_creation
  before_create :set_verification_code
  before_create :set_cohort
  after_create :set_pfm_flag
  after_save :touch_analytics

  ADMINS = {
    kevin: 'kevin@askzeta.com',
    aditi: 'aditi@askzeta.com',
    aditi2: 'aditishekar@gmail.com',
    jess: 'jessica@askzeta.com',
    jess2: 'jtskeete@gmail.com',
    simon: 'simon@askzeta.com',
    anna: 'anna@askzeta.com'
  }

  PFM_ROLE_FLAG = 'joint_cards'

  ADMINS.map do |m, e|
    define_singleton_method "#{m}" do
      User.find_by(pfm_user_id: PfmUser.find_by(email: e).id)
    end

    define_method "#{m}?" do
      email == e
    end
  end

  def can_apply_for_account?
    !kyc_application_denied_at?
  end

  def fake_partner?
    email.include?('fake-partner') && email.include?('@askzeta.com')
  end

  def enable_feature(feature)
    update(cohort_features: (cohort_features + [feature.to_s]).uniq)
  end

  def disable_feature(feature)
    update(cohort_features: (cohort_features - [feature.to_s]).uniq)
  end

  def zeta_onboarding_status
    Users::OnboardingStatusDeriver.new(user: self).status
  end

  def last_person_application
    person_applications.order(:submitted_at).last
  end

  def last_person_application_external_id
    last_person_application&.external_id
  end

  def owner_id_for_account(account)
    account_ownerships
      .where(account: account)
      .where.not(tp_owner_id: nil)
      .order(:created_at)
      .last
      &.tp_owner_id
  end

  def set_owner_id_for_account(account, owner_id)
    account_ownerships
      .where(account: account)
      .where(tp_owner_id: nil)
      .order(:created_at)
      .last
      &.update(tp_owner_id: owner_id)
  end

  def touch_analytics
    analytics_profile.touch if analytics_profile
  end

  def login_locked?
    login_locked_at.present? && (Time.current - login_locked_at < 30.minutes)
  end

  def login_unlocks_at
    return nil unless login_locked?
    login_locked_at + 30.minutes
  end

  def record_failed_login
    should_reset =
      first_recent_failed_login_at.blank? ||
        Time.current - first_recent_failed_login_at > 30.minutes
    failure_count = failed_login_count + 1
    should_lock = !should_reset && failure_count >= User::LOGIN_RETRY_LIMIT

    if should_lock
      lock_login
    elsif should_reset
      update(
        failed_login_count: 1,
        first_recent_failed_login_at: Time.current,
        login_locked_at: nil
      )
    else
      update(
        first_recent_failed_login_at:
          first_recent_failed_login_at.presence || Time.current,
        failed_login_count: failure_count
      )
    end
  end

  def lock_login
    update(
      failed_login_count: [failed_login_count + 1, User::LOGIN_RETRY_LIMIT].min,
      login_locked_at: Time.current
    )
  end

  def reset_login_failures
    update(
      failed_login_count: 0,
      first_recent_failed_login_at: nil,
      login_locked_at: nil,
      failed_two_factor_code_count: 0,
      two_factor_code: nil,
      two_factor_code_issued_at: nil
    )
  end

  def remaining_login_attempts
    LOGIN_RETRY_LIMIT - failed_login_count
  end

  def remaining_two_factor_verification_attempts
    TWO_FACTOR_RETRY_LIMIT - failed_two_factor_code_count
  end

  def regenerate_two_factor_code
    update(
      two_factor_code: (0..9).to_a.shuffle[0, 6].join,
      two_factor_code_issued_at: DateTime.current
    )
  end

  def two_factor_code_expired?
    return true if two_factor_code.blank?
    return true if two_factor_code_issued_at.blank?

    time_since_issue = Time.current - two_factor_code_issued_at
    time_since_issue > TWO_FACTOR_EXPIRATION.minutes
  end

  def valid_two_factor_code?(code)
    return true if email == DEMO_EMAIL && ENV['SERVER_ENV'] == 'production'
    return true if code == PREPROD_2FA_CODE && ENV['SERVER_ENV'] != 'production'

    return false if two_factor_code.blank?
    return false if two_factor_code_expired?

    fail_count = [
      failed_two_factor_code_count + 1,
      User::TWO_FACTOR_RETRY_LIMIT
    ].min
    updates =
      { failed_two_factor_code_count: fail_count }.tap do |u|
        if fail_count >= User::TWO_FACTOR_RETRY_LIMIT
          u[:login_locked_at] = Time.current
        end
      end

    update(updates)

    return false if login_unlocks_at.present? && login_unlocks_at < Time.current

    code == two_factor_code
  end

  def mark_fte_seen(name)
    update({ seen_ftes: seen_ftes | [name] })
  end

  def set_pfm_flag
    pfm_user.update(roles: (pfm_user.roles + [PFM_ROLE_FLAG]).uniq)
  end

  def locked?
    locked_at.present?
  end

  def fully_closed?
    return false unless accounts.present?
    accounts.closed.count == accounts.count
  end

  def set_cohort
    active_cohort = Cohort.where(active: true).last
    self.cohort_id = active_cohort&.id
    self.cohort_features = active_cohort&.features || []
  end

  def main_account
    accounts.not_closed.first
  end

  def full_name
    "#{first_name} #{last_name}"
  end

  def account_applications
    return AccountApplication.none unless id.present?
    AccountApplication.where('user_ids @> ?', "{#{id}}")
  end

  def delivery_email
    if ENV['SERVER_ENV'] == 'production'
      email
    else
      "test+#{ENV['SERVER_ENV'].downcase}@askzeta.com"
    end
  end

  def transactions
    Transactions::FilteredQuery.new(user: self).transactions
  end

  def is_partner?
    user_type == 'partner'
  end

  def relationships
    return Relationship.none unless id.present?
    Relationship.where('user_ids @> ?', "{#{id}}")
  end

  def me_and_partners
    @me_and_partners ||= User.where(id: partner_ids + [id])
  end

  def partners
    @partners ||= User.where(id: partner_ids)
  end

  def partner_ids
    @partner_ids ||=
      teams
        .joins(:members)
        .where.not(users: { id: id })
        .distinct('users.id')
        .pluck('users.id')
  end

  # To be used in onboarding APIs to reference the 'partner' a user is onboarding with
  def onboarding_partner
    return @onboarding_partner if @onboarding_partner
    return nil unless relationships.active.first
    @onboarding_partner =
      User.find_by(id: relationships.active.first.user_ids - [id.to_s])
  end

  def initialize_identity
    return unless pfm_user
    identity =
      begin
        PfmIdentity.create(source_type: 'User', source_id: pfm_user.id)
      rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
        pfm_user.identity
      end
    pfm_user.reportable_identity = identity
    begin
      unless analytics_profile
        create_analytics_profile(
          external_id: identity.reload.global_id,
          sync_target: DEFAULT_ANALYTICS_TARGET
        )
      end
    rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
      analytics_profile
    end
  end

  def reportable_identity
    return @reportable_identity if @reportable_identity
    @reportable_identity = pfm_user&.identity
    @reportable_identity = initialize_identity if !@reportable_identity
    @reportable_identity
  end

  def track_event(event:, event_at: Time.current, meta: {})
    reportable_identity&.events&.create(
      event: event,
      event_at: event_at,
      meta: meta
    )
  end

  def log_creation
    create_profile unless profile
    create_user_risk_score unless user_risk_score
  end

  def active_product_tests
    active_product_test_assignments +
      accounts.flat_map(&:active_product_test_assignments)
  end

  def legal_name
    "#{profile.legal_first_name.present? ? profile.legal_first_name : first_name} #{last_name}"
  end

  def name
    [first_name, last_name].join(' ')
  end

  def global_id
    unless cached_global_id
      update(cached_global_id: reportable_identity&.global_id)
    end
    cached_global_id
  end

  def team_member?
    id.in?(
      [
        4, #kevin
        5, #court
        7, #aditi
        8, #dalmar
        9, #jess
        13, #simon
        14, #xtine
        112, #brett
        113, #sam
        30_580, #hannah's sam
        30_582, #hannah
        31_175, #capen
        31_177, #evelyn
        548, #mike
        549, #danika
        1367, #anna
        1373 #dennis
      ]
    )
  end

  def push_tokens
    return nil unless device_tokens.present?
    device_tokens.active.in_env.pluck(:token)
  end

  def set_verification_code
    self.verification_code = rand(100_000..999_999)
  end

  def sync_temp_fields
    update(temp_email: email)
  end

  def update_from_tp
    # later will do something with this.
    return true
  end

  def unread_conversations
    unread = []
    conversations
      .includes(comments: :comment_read_receipts)
      .map do |convo|
        receipts =
          convo.comments.order(:created_at).last&.comment_read_receipts ||
            CommentReadReceipt.none
        if receipts.empty?
          unread << convo
        elsif receipts.select { |crr| crr.user_id == id }.empty?
          unread << convo
        end
      end
    return Conversation.none unless unread.present?
    conversations.where(id: unread.map(&:id))
  end

  def internal_status
    if main_account
      return 'closed' if main_account.closed?
      return 'locked' if main_account.tp_locked
      'active'
    elsif accounts.present? && accounts.not_closed.empty?
      return 'closed'
    elsif account_applications.present?
      account_applications.last.status
    else
      'incomplete'
    end
  end

  # @todo - this should be refactored out. makes some bad assumptions
  # in the zetaverse
  def cards_delivery_address_obj
    @cards_delivery_address_obj ||=
      if profile.mailing_street_address_1.present?
        OpenStruct.new(
          street_address_1: profile.mailing_street_address_1,
          street_address_2: profile.mailing_street_address_2,
          city: profile.mailing_city,
          state: profile.mailing_state,
          zipcode: profile.mailing_zipcode
        )
      elsif onboarding_partner &&
            onboarding_partner.profile.mailing_street_address_1.present?
        OpenStruct.new(
          street_address_1: onboarding_partner.profile.mailing_street_address_1,
          street_address_2: onboarding_partner.profile.mailing_street_address_2,
          city: onboarding_partner.profile.mailing_city,
          state: onboarding_partner.profile.mailing_state,
          zipcode: onboarding_partner.profile.mailing_zipcode
        )
      else
        OpenStruct.new(
          street_address_1: profile.street_address_1,
          street_address_2: profile.street_address_2,
          city: profile.city,
          state: profile.state,
          zipcode: profile.zipcode
        )
      end
  end

  def archive_person_application_id
    return false if accounts.present?
    return false if !tp_id
    new_archive = previously_recorded_tp_ids || {}
    new_archive[tp_id] = Time.current
    update(previously_recorded_tp_ids: new_archive, tp_id: nil)
  end

  def reset_onboarding_path
    return false if accounts.present?
    update(onboarding_status: nil, completed_onboarding_at: nil)
  end

  def now_in_timezone
    Time.current.in_time_zone(timezone || User::DEFAULT_TIMEZONE)
  end

  def formatted_timezone
    return nil unless timezone
    ActiveSupport::TimeZone[timezone]&.now&.zone
  end

  def first_product
    pfm_user&.claimed_on && pfm_user&.claimed_on < created_at ? 'MM' : 'JC'
  end

  def awaiting_documentation?
    last_person_application&.account_application&.status ==
      Treasury::Utils::MANUAL_REVIEW &&
      last_person_application.awaiting_documentation?
  end

  def default_team_id
    miser_team =
      teams
        .joins(:accounts)
        .find_by(accounts: { bank_client: Vault::Client::TP_MISER_KEY })
    (miser_team || teams.first)&.id
  end

  def earliest_active_team
    @earliest_active_team ||= active_teams.order(id: :asc).first
  end

  def zeta_anniversary
    accounts.order(:created_at).first&.created_at&.to_date
  end

  def special_event_cache(evt)
    if evt.present?
      Caching::SimpleValue.new(
        cache_key_for_special_event(evt),
        expire_in: 24.hours
      )
    else
      nil
    end
  end

  def cache_key_for_special_event(evt)
    "user-#{id}-special-event-#{evt}"
  end

  def set_seen_special_event(evt)
    return unless evt.present?

    special_event_cache(evt).set(true)
  end

  def showable_special_event
    return nil unless current_special_event
    if special_event_cache(current_special_event).value.present?
      nil
    else
      current_special_event
    end
  end

  def overridden_special_event
    special_event_cache('override').value
  end

  def is_birthday?
    profile&.date_of_birth&.month == Date.current.month &&
      profile&.date_of_birth&.day == Date.current.day
  end

  def is_anniversary?
    profile&.anniversary&.month == Date.current.month &&
      profile&.anniversary&.day == Date.current.day
  end

  def current_special_event
    return overridden_special_event if overridden_special_event.present?

    if is_birthday?
      'birthday'
    elsif is_anniversary?
      'anniversary'
    elsif Date.current.month == 2 && Date.current.day == 14
      'valentines_day'
    elsif Date.current.month == 1 && Date.current.day == 1
      'new_years_day'
    else
      nil
    end
  end

  def lock_title
    'This account is locked.'
  end

  def lock_message
    "For your security we've locked your account. Please contact us for more information."
  end

  def prompt_store_review?
    # App stores differ in how often they allow in-app prompts for review. Apple limits us to
    # 3x per 365-day period; Google is more obscure but recommends no more than once in a month
    if store_review_prompted_at? &&
         store_review_prompted_at >= 31.days.ago.beginning_of_day
      return false
    end

    # Returns true if the user is likely (in our estimation) to leave a good review
    engagement_profile.present? && engagement_profile.likely_happy_camper?
  end

  def current_tax_filing
    tax_filings.find_by(year: TaxFiling.current_filing_year)
  end

  def current_tax_eligibility
    April::EligibilityChecker.new(user: self).status
  end
end
