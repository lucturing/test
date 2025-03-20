# == Schema Information
#
# Table name: users
#
#  id                             :bigint           not null, primary key
#  active_card_limit_override     :integer
#  astra_access_token             :string
#  astra_access_token_expires_at  :datetime
#  astra_refresh_token            :string
#  astra_refresh_token_expires_at :datetime
#  astra_rejection_reasons        :text             default([]), not null, is an Array
#  astra_user_intent_status       :string
#  completed_onboarding_at        :datetime
#  demo                           :boolean          default(FALSE), not null
#  deprecated_features            :text             default([]), is an Array
#  email                          :string
#  failed_login_count             :integer          default(0)
#  failed_two_factor_code_count   :integer          default(0)
#  first_name                     :string
#  first_name_updated_at          :datetime
#  first_recent_failed_login_at   :datetime
#  fraud_synced_at                :datetime
#  is_cab                         :boolean          default(FALSE), not null
#  ivr_key_1                      :string
#  ivr_key_2                      :string
#  kyc_application_denied_at      :datetime
#  last_app_version               :integer
#  last_ip                        :string
#  last_name                      :string
#  legal_first_name               :string
#  locked_at                      :datetime
#  locked_by_type                 :string
#  login_locked_at                :datetime
#  onboarding_status              :string
#  pending_partner_date_of_birth  :date
#  pending_partner_first_name     :string
#  pending_partner_last_name      :string
#  pending_relationship_status    :string
#  phone_number                   :string
#  plaid_user_token               :string
#  preferences                    :jsonb            not null
#  previously_recorded_tp_ids     :jsonb            not null
#  reset_password_code            :integer
#  rotate_ivr_keys_at             :datetime
#  seen_ftes                      :text             default([]), is an Array
#  sent_love_note_at              :datetime
#  store_review_prompted_at       :datetime
#  team_name                      :string
#  timezone                       :string
#  two_factor_code                :string
#  two_factor_code_issued_at      :datetime
#  user_type                      :string           default("primary"), not null
#  verification_code              :integer
#  verified_at                    :datetime
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  archived_tp_id                 :string
#  archived_tp_person_id          :string
#  astra_id                       :string
#  astra_user_intent_id           :string
#  cached_global_id               :string
#  cohort_id                      :integer
#  concierge_id                   :integer
#  identity_id                    :string
#  last_seen_content_update_id    :integer
#  locked_by_id                   :integer
#  pfm_user_id                    :integer
#  plaid_user_id                  :string
#
# Indexes
#
#  index_users_on_archived_tp_id                  (archived_tp_id)
#  index_users_on_archived_tp_person_id           (archived_tp_person_id)
#  index_users_on_astra_id                        (astra_id) UNIQUE
#  index_users_on_astra_refresh_token_expires_at  (astra_refresh_token_expires_at)
#  index_users_on_cached_global_id                (cached_global_id)
#  index_users_on_cohort_id                       (cohort_id)
#  index_users_on_concierge_id                    (concierge_id)
#  index_users_on_email                           (email) UNIQUE
#  index_users_on_fraud_synced_at                 (fraud_synced_at)
#  index_users_on_identity_id                     (identity_id) UNIQUE
#  index_users_on_ivr_key_1                       (ivr_key_1)
#  index_users_on_ivr_key_2                       (ivr_key_2)
#  index_users_on_locked_at                       (locked_at)
#  index_users_on_pfm_user_id                     (pfm_user_id) UNIQUE
#  index_users_on_verified_at                     (verified_at)
#

class User < ApplicationRecord
  include ProductTestable
  include ReferralOwnerable

  BALANCE_PREFERENCES =
    Struct
    .new(:BALANCE, :AVAILABLE_TO_SPEND)
    .new('balance', 'available_to_spend')

  CARD_MAX = 10
  ADMINS = { kevin: 'kevin@askzeta.com', anna: 'anna@askzeta.com' }
  PFM_ROLE_FLAG = 'joint_cards'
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
  attr_accessor :do_not_email_create

  validates_uniqueness_of :email, allow_blank: true
  validates_uniqueness_of :identity_id, allow_blank: true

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
  has_many :additional_owner_invitations,
           foreign_key: :existing_user_id,
           class_name: Invitation.name
  has_many :authored_comments, foreign_key: :creator_id, class_name: 'Comment'
  has_many :analytics_events
  has_many :user_conversations
  has_many :conversations, through: :user_conversations
  has_many :visible_comments, through: :conversations, source: :comments
  has_many :push_events
  has_many :push_rollups
  has_many :data_sharing_opt_ins
  has_many :device_tokens, dependent: :destroy
  has_many :activity_events
  has_many :waitlist_signups, as: :member
  has_many :waitlists, through: :waitlist_signups
  has_many :account_ownerships
  has_many :accounts, through: :account_ownerships
  has_many :bills, through: :accounts
  has_many :bill_payments, through: :bills
  has_many :accessible_counterparties
  has_many :counterparties, through: :accessible_counterparties
  has_many :recurring_transfers, foreign_key: :creator_id
  has_many :cards
  has_many :digital_wallet_tokens, through: :cards
  has_many :card_events, through: :cards
  has_many :email_logs
  has_many :check_deposits, as: :creator
  has_many :card_issue_records
  has_many :external_accounts, foreign_key: :creator_id
  has_many :device_registrations
  has_many :survey_responses
  has_many :person_applications, -> { where(user_type: 'User') }
  has_many :kyc_data, through: :person_applications
  has_many :account_applications, through: :person_applications
  has_many :subaccounts, through: :accounts
  has_many :preferenced_subaccounts,
           class_name: 'Subaccount',
           through: :subaccount_user_preferences
  has_many :goals, through: :accounts
  has_many :household_users, dependent: :destroy
  has_many :households, through: :household_users
  has_many :household_managements,
           -> { manager },
           class_name: HouseholdUser.name
  has_many :managed_households,
           through: :household_managements,
           source: :household
  has_many :team_memberships, dependent: :destroy
  has_many :teams, through: :team_memberships
  has_many :team_households, through: :teams, source: :household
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
  has_many :monitoring_enrollments, as: :owner
  has_many :feature_accesses, as: :owner
  has_many :features, through: :feature_accesses
  has_many :enabled_feature_accesses,
           -> { enabled },
           class_name: FeatureAccess.name,
           as: :owner
  has_many :enabled_features,
           through: :enabled_feature_accesses,
           source: :feature
  has_many :app_review_requests
  has_many :tax_filings
  has_many :paycheck_streams, through: :accounts
  has_many :automations, through: :accounts
  has_many :automation_rules, through: :automations
  has_many :automation_instances, through: :automation_rules
  has_many :subaccount_user_preferences
  has_many :zeta_tags do
    def active
      find_by(deleted_at: nil)
    end
  end
  has_many :companion_profiles,
           primary_key: :identity_id,
           foreign_key: :identity_id,
           class_name: Companion.name
  has_many :hosted_companions,
           class_name: Companion.name,
           foreign_key: :host_user_id,
           inverse_of: :host_user

  after_create :log_creation
  after_create :initialize_identity
  before_create :set_verification_code
  before_create :set_cohort
  after_save :touch_analytics
  before_save :downcase_email
  after_commit :hive_subscribe, if: :should_update_hive?

  ADMINS.map do |m, e|
    define_singleton_method "#{m}" do
      User.find_by_email(e)
    end

    define_method "#{m}?" do
      email == e
    end
  end

  class << self
    def find_by_email(e)
      find_by('lower(email) = ?', e.gsub(/\s/, ''))
    end

    def open_account_owners
      User
        .joins(account_ownerships: :account)
        .where(
          account_ownerships: {
            accounts: {
              status: 'open',
              close_requested_at: nil,
              closed_at: nil
            }
          }
        )
        .distinct(:id)
    end

    def open_account_owner_ids
      open_account_owners.pluck(:id)
    end
  end

  def downcase_email
    self.email = email.downcase if email.present?
  end

  def initialize_identity
    unless analytics_profile
      create_analytics_profile(
        external_id: identity_id,
        sync_target: 'mixpanel'
      )
    end
  rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
    analytics_profile
  end

  def can_apply_for_account?
    !kyc_application_denied_at?
  end

  def has_cards_plus?
    teams
      .active
      .joins(:enabled_features)
      .where(enabled_features: { name: TeamFeature::CARDS_PLUS })
      .exists?
  end

  def default_household
    households.with_open_accounts.order(:created_at).first
  end

  def zeta_pay_eligible?
    accounts.open.zeta_pay_eligible.exists?
  end

  def zeta_pay_account
    accounts.open.zeta_pay_eligible.first
  end

  def fake_partner?
    email.include?('fake-partner') && email.include?('@askzeta.com')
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
      .where(account:)
      .where.not(tp_owner_id: nil)
      .order(:created_at)
      .last
      &.tp_owner_id
  end

  def set_owner_id_for_account(account, owner_id)
    account_ownerships
      .where(account:)
      .where(tp_owner_id: nil)
      .order(:created_at)
      .last
      &.update(tp_owner_id: owner_id)
  end

  def touch_analytics
    analytics_profile.touch if analytics_profile&.persisted?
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
      two_factor_code: (0..9).to_a.sample(6).join,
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

  def seen_fte?(name)
    name.in?(seen_ftes)
  end

  def mark_fte_seen(name)
    update({ seen_ftes: seen_ftes | [name] })
  end

  def mark_fte_unseen(name)
    update({ seen_ftes: seen_ftes - [name] })
  end

  def bill_reserve_onboarding_status(account)
    return unless account.present?

    preferences.fetch("billReserveOnboardingStatus.#{account.id}", nil)
  end

  def update_bill_reserve_onboarding_status(account, skip_update: false)
    return unless account.present?

    new_status = ::Users::BillReserveOnboardingStatusDeriver.new(
      user: self, account:
    ).status

    if Rails.version.to_f < 7.2
      if new_status != bill_reserve_onboarding_status(account)
        update(preferences: preferences.merge(
          "billReserveOnboardingStatus.#{account.id}" => new_status
        ))
      end
      account.instrument_update unless skip_update
    else
      return unless new_status != bill_reserve_onboarding_status(account)
      ::User.transaction do |db_tran|
        update(preferences: preferences.merge(
        "billReserveOnboardingStatus.#{account.id}" => new_status
      ))
        # Wait until user preferences are committed before instrumentation
        db_tran.after_commit do
          account.instrument_update unless skip_update
        end
      end
    end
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
  end

  def main_account
    accounts.not_closed.first
  end

  def full_name
    "#{first_name} #{last_name}"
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

  def household_partners
    @household_partners ||=
      User
      .where(id: households.map(&:member_ids).flatten.uniq)
      .where.not(id:)
  end

  def partner_ids
    teams
      .joins(:members)
      .where.not(users: { id: })
      .distinct('users.id')
      .pluck('users.id')
  end

  def incomplete_info_change_request
    info_change_requests.most_recent_incomplete
  end

  # To be used in onboarding APIs to reference the 'partner' a user is onboarding with
  def onboarding_partner
    return @onboarding_partner if @onboarding_partner
    return nil unless relationships.active.first

    @onboarding_partner =
      User.find_by(id: relationships.active.first.user_ids - [id.to_s])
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
    "#{legal_first_name.present? ? legal_first_name : first_name} #{last_name}"
  end

  def name
    [first_name, last_name].join(' ')
  end

  def global_id
    cached_global_id || identity_id
  end

  def team_member?
    id.in?(
      [
        4, # kevin
        5, # court
        7, # aditi
        8, # dalmar
        9, # jess
        112, # brett
        113, # sam
        30_580, # hannah's sam
        30_582, # hannah
        31_175, # capen
        31_177, # evelyn
        1367, # anna
        1373, # dennis
        57_752, # alexis,
        63_129 # rebecca
      ]
    ) || (email&.end_with?('@askzeta.com') && email != DEMO_EMAIL)
  end

  def push_tokens
    return nil unless device_tokens.present?

    device_tokens.active.in_env.pluck(:token)
  end

  def set_verification_code
    self.verification_code = rand(100_000..999_999)
  end

  def update_from_tp
    # later will do something with this.
    true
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
      'closed'
    elsif account_applications.present?
      account_applications.last.status
    else
      'incomplete'
    end
  end

  ################################
  # VIRTUAL CARD ISSUANCE LIMITS #
  ################################

  # Maximum number of active cards a user can have concurrently across all their accounts
  def total_active_card_limit
    active_card_limit_override || CARD_MAX
  end

  # How many new virtual cards a user can issue in a given week; aka "cycling limit"
  def virtual_card_issuance_velocity_limit
    # Limits apply to all users, but are higher for Zeta Plus subscribers
    if has_cards_plus?
      Card::VIRTUAL_ISSUANCE_SUBSCRIBER_LIMIT
    else
      Card::VIRTUAL_ISSUANCE_LIMIT
    end
  end

  # How many active cards a user could potentially issue before hitting their max active card limit
  # (can't be negative; account for limit override to < user's current active cards)
  def total_card_issuances_remaining
    [total_active_card_limit - cards.active.count, 0].max
  end

  # How many virtual cards a user could potentially issue against an account before hitting their weekly velocity limit
  def remaining_virtual_card_issuance_velocity_limit(account_id:)
    [
      virtual_card_issuance_velocity_limit -
        cards.virtual.where(account_id:).issued_in_last_week.count,
      0
    ].max
  end

  # Whether the user has reached their weekly velocity limit. Also true if they've hit their
  # max active card limit.
  def reached_virtual_card_issuance_velocity_limit?(account_id: nil)
    return true if total_card_issuances_remaining <= 0

    cards.virtual.where(account_id:).issued_in_last_week.count >=
      virtual_card_issuance_velocity_limit
  end

  # How many virtual cards a user can issue before hitting their weekly velocity or max active card limit,
  # taking into account their max active card limit, subscriber status, and current active card count
  def virtual_card_issuances_remaining(account:)
    # If user has exceeded VC velocity limit, they can't issue any more
    if reached_virtual_card_issuance_velocity_limit?(account_id: account.id)
      return 0
    end

    # If a user has no active subscription, they can't issue any more VCs if they already have one for this account
    if !has_cards_plus? &&
       cards.virtual.active.where(account:).count > 0
      0
    else
      # Return the lesser of the user's remaining velocity limit or remaining total active card limit
      [
        remaining_virtual_card_issuance_velocity_limit(account_id: account.id),
        total_card_issuances_remaining
      ].min
    end
  end

  ################################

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
    return false unless tp_id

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

  def awaiting_documentation?
    last_person_application&.account_applications&.last&.status ==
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
    return unless evt.present?

    Caching::SimpleValue.new(
      cache_key_for_special_event(evt),
      expire_in: 24.hours
    )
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

  def balance_preference_for(team)
    return nil unless team.present?

    team_memberships.find_by(team:)&.balance_preference
  end

  # Used in 'magic links'
  def temporary_auth_token
    Caching::SimpleValue
      .new("user-#{id}-temporary-auth-token", expire_in: 32.hours)
      .fetch_no_nil do
        Heimdall::User.get_auth_token_for_id(
          identity_id,
          auth_expires_at: 3.days.from_now
        )
      end
  end

  def april_auth_token
    Heimdall::User.get_auth_token_for_id(
      identity_id,
      auth_expires_at: 7.days.from_now
    )
  end

  def auth_token
    Caching::SimpleValue
      .new("user-#{id}-auth-token", expire_in: 4.hours)
      .fetch_no_nil { Heimdall::User.get_auth_token_for_id(identity_id) }
  end

  def cache_auth_token(token)
    return false unless token.present?

    Rails.cache.write("user-#{id}-auth-token", token, expire_in: 36.hours)
  end

  def should_update_hive?
    saved_change_to_email? || saved_change_to_first_name? ||
      saved_change_to_last_name?
  end

  def hive_subscribe
    me_and_partners.map do |person|
      Users::HiveSubscribeJob
        .set(wait_until: 1.minute.from_now)
        .perform_later(id: person.id, segments: ['all'])
    end
  end

  def valid_password?(pwd)
    Heimdall::Session.create(email:, password: pwd)&.data&.id.present?
  end

  def update_password(pwd)
    response = Heimdall::User.update(id: identity_id, data: { password: pwd })
    response.data&.id.present?
  end

  def ssn_editable?
    !accounts.present?
  end

  def astra_intent_approved?
    astra_user_intent_status.in?(
      [
        Astra::UserIntents::Updater::APPROVED_KEY,
        Astra::UserIntents::Updater::CONVERTED_KEY
      ]
    )
  end
end
