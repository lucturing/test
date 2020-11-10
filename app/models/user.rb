# == Schema Information
#
# Table name: users
#
#  id                                      :bigint           not null, primary key
#  activated_on                            :datetime
#  actual_transaction_categories           :text             default([]), is an Array
#  age                                     :integer
#  anniversary                             :datetime
#  auto_split_shared_personal_transactions :boolean          default(FALSE), not null
#  bill_name_blacklist                     :text             default([]), not null, is an Array
#  ca_ccpa_opt_out_at                      :datetime
#  city                                    :string
#  claim_token                             :string
#  claimed_on                              :datetime
#  claimed_referral_count                  :integer          default(0), not null
#  cohort_name                             :string
#  concierge_enabled_at                    :datetime
#  current_sign_in_at                      :datetime
#  current_sign_in_ip                      :inet
#  delete_after                            :datetime
#  do_not_email                            :boolean          default(FALSE)
#  email                                   :string
#  enabled_features                        :text             default([]), is an Array
#  encrypted_password                      :string           default(""), not null
#  env_initialized_on                      :datetime
#  failed_attempts                         :integer
#  first_name                              :string
#  frequently_used_categories              :string           default([]), is an Array
#  gender                                  :string
#  include_partner_budget_in_plan          :boolean          default(FALSE), not null
#  include_shared_in_personal              :boolean          default(FALSE)
#  last_name                               :string
#  last_sign_in_at                         :datetime
#  last_sign_in_ip                         :inet
#  locked_at                               :datetime
#  mark_for_deletion                       :boolean          default(FALSE)
#  merge_type                              :string
#  mobile_first_sign_in                    :datetime
#  mobile_login_count                      :integer          default(0)
#  mobile_type                             :string
#  mobile_verified_on                      :datetime
#  nv_sb_220_opt_out_at                    :datetime
#  personal_budget_viewable                :boolean          default(FALSE), not null
#  phone_number                            :string
#  power_user                              :boolean          default(FALSE)
#  profile                                 :hstore           not null
#  push_settings                           :jsonb
#  received_churned_mailer_at              :datetime
#  remember_created_at                     :datetime
#  reset_password_sent_at                  :datetime
#  reset_password_token                    :string
#  roles                                   :text             default([]), is an Array
#  rules_pending_run                       :boolean          default(FALSE)
#  rules_running                           :boolean          default(FALSE), not null
#  session_count                           :integer
#  settings                                :jsonb            not null
#  shared_split                            :integer          default(0)
#  sign_in_count                           :integer          default(0), not null
#  sourced_from                            :string
#  sourced_from_specify                    :string
#  state                                   :string
#  tfr_setting                             :string           default("default"), not null
#  unlock_token                            :string
#  verified_on                             :datetime
#  vip_enabled_at                          :datetime
#  vip_expires_at                          :datetime
#  zip_code                                :string
#  created_at                              :datetime         not null
#  updated_at                              :datetime         not null
#  coach_id                                :integer
#  referral_link_id                        :integer
#  stripe_customer_id                      :string
#
# Indexes
#
#  index_users_on_activated_on                       (activated_on)
#  index_users_on_activated_on_and_referral_link_id  (activated_on,referral_link_id)
#  index_users_on_coach_id                           (coach_id)
#  index_users_on_delete_after                       (delete_after)
#  index_users_on_do_not_email                       (do_not_email)
#  index_users_on_email                              (email) UNIQUE
#  index_users_on_merge_type                         (merge_type)
#  index_users_on_mobile_first_sign_in               (mobile_first_sign_in)
#  index_users_on_phone_number                       (phone_number)
#  index_users_on_received_churned_mailer_at         (received_churned_mailer_at)
#  index_users_on_referral_link_id                   (referral_link_id)
#  index_users_on_reset_password_token               (reset_password_token) UNIQUE
#  index_users_on_rules_pending_run                  (rules_pending_run)
#  index_users_on_rules_running                      (rules_running)
#  index_users_on_settings                           (settings) USING gin
#  index_users_on_stripe_customer_id                 (stripe_customer_id)
#  index_users_on_vip_expires_at                     (vip_expires_at)
#

class User < ApplicationRecord
  ONBOARDING_STATUSES = {
    completed: 'completed', pending_partner: 'pending_partner', error: 'error'
  }
  attr_accessor :do_not_email_create

  belongs_to :pfm_user
  belongs_to :concierge, optional: true, class_name: 'Admin'
  belongs_to :locked_by, optional: true, polymorphic: true

  has_one :profile
  has_many :alerts
  has_many :invitations, foreign_key: :sender_id
  has_many :authored_comments, foreign_key: :creator_id, class_name: 'Comment'
  has_many :user_conversations
  has_many :conversations, through: :user_conversations
  has_many :visible_comments, through: :conversations, source: :comments
  has_many :push_events
  has_many :push_rollups
  has_many :device_tokens, dependent: :destroy
  has_many :activity_events
  has_many :user_waitlists
  has_many :waitlists, through: :user_waitlists
  has_many :account_ownerships
  has_many :accounts, through: :account_ownerships
  has_many :accessible_counterparties
  has_many :counterparties, through: :accessible_counterparties
  has_many :recurring_transfers, foreign_key: :creator_id
  has_many :cards
  has_many :email_logs
  has_many :categories, through: :user_categories

  %i[
    first_name
    last_name
    email
    phone_number
    global_tracking_id
    events
    analytics_events
  ].map { |a| delegate a, to: :pfm_user, allow_nil: true }

  after_create :initialize_identity
  after_create :log_creation
  before_create :set_verification_code
  before_create :set_cohort

  ADMINS = {
    kevin: 'kevin@askzeta.com',
    onex: 'oag101@gmail.com',
    aditi: 'aditi@askzeta.com',
    jess: 'jessica@askzeta.com'
  }

  ADMINS.map do |m, e|
    define_singleton_method "#{m}" do
      User.find_by(pfm_user_id: PfmUser.find_by(email: e).id)
    end

    define_method "#{m}?" do
      email == e
    end
  end

  def locked?
    locked_at.present?
  end

  def set_cohort
    self.cohort = 'alpha-b'
  end

  def main_account
    accounts.first
  end

  def full_name
    "#{first_name} #{last_name}"
  end

  def account_applications
    AccountApplication.where('user_ids @> ?', "{#{id}}")
  end

  def goals
    Goal.where('user_ids @> ?', "{#{id}}")
  end

  def delivery_email
    if ENV['SERVER_ENV'] == 'production' || team_member?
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
    Relationship.where('user_ids @> ?', "{#{id}}")
  end

  # for multi partner support
  def partners
    return User.none unless relationships.active.last
    User.where(id: relationships.pluck(:user_ids).flatten.uniq - [id.to_s])
  end

  # most recent, single active partner
  def partner
    return nil unless relationships.active.last
    User.find_by(id: relationships.active.last.user_ids - [id.to_s])
  end

  def initialize_identity
    return unless pfm_user
    pfm_user.reportable_identity =
      PfmIdentity.create(source_type: 'User', source_id: pfm_user.id)
  rescue ActiveRecord::RecordNotUnique
    pfm_user.identity
  end

  def reportable_identity
    return @reportable_identity if @reportable_identity
    @reportable_identity = pfm_user.identity
    @reportable_identity = initialize_identity if !@reportable_identity
    @reportable_identity
  end

  def track_event(event:, event_at: Time.now.utc, meta: {})
    reportable_identity&.events&.create(
      event: event, event_at: event_at, meta: meta
    )
  end

  def log_creation
    ActivityEvent.create(
      user_id: id,
      event: 'user_created',
      meta: { do_not_email: do_not_email_create }
    )
  end

  def name
    [first_name, last_name].join(' ')
  end

  def global_id
    reportable_identity.global_id
  end

  def team_member?
    email.in?(ADMINS.values) || email.include?('@askzeta.com')
  end

  def push_tokens
    return nil unless device_tokens.present?
    device_tokens.active.in_env.pluck(:token)
  end

  def set_verification_code
    self.verification_code = rand(100_000..999_999)
  end

  def update_from_tp
    return true
    # later will do something with this.
    tp_data = Treasury::PersonApplication.new.retrieve(id: tp_id)
  end
end
