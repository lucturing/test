# == Schema Information
#
# Table name: users
#
#  id                          :bigint           not null, primary key
#  completed_onboarding_at     :datetime
#  pending_partner_first_name  :string
#  pending_partner_last_name   :string
#  pending_relationship_status :string
#  push_balance_updates        :boolean          default(FALSE), not null
#  push_new_charges            :boolean          default(FALSE), not null
#  push_partner_alerts         :boolean          default(FALSE), not null
#  reset_password_code         :integer
#  seen_ftes                   :text             default([]), is an Array
#  team_name                   :string
#  user_type                   :string           default("primary"), not null
#  verification_code           :integer
#  verified_at                 :datetime
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  pfm_user_id                 :integer          not null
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
  belongs_to :pfm_user
  has_one :profile
  has_many :alerts
  has_many :decryption_logs, as: :decrypter
  has_many :account_applications
  has_many :accounts
  has_many :invitations, foreign_key: :sender_id
  has_many :authored_comments, foreign_key: :creator_id, class_name: 'Comment'
  has_many :user_conversations
  has_many :conversations, through: :user_conversations
  has_many :visible_comments, through: :conversations
  has_many :push_events
  has_many :push_rollups
  has_many :user_alerts
  has_many :device_tokens, dependent: :destroy
  has_many :activity_events
  has_many :user_waitlists
  has_many :waitlists, through: :user_waitlists

  %i[
    first_name
    last_name
    email
    phone_number
    global_tracking_id
    reportable_events
  ].map { |a| delegate a, to: :pfm_user }

  after_create :log_creation
  before_create :set_verification_code

  {
    kevin: 'kevin@askzeta.com',
    onex: 'onex@askzeta.com',
    aditi: 'aditi@askzeta.com',
    jess: 'jessica@askzeta.com'
  }.map do |m, e|
    define_singleton_method "#{m}" do
      User.find_by(pfm_user_id: PfmUser.find_by(email: e).id)
    end

    define_method "#{m}?" do
      email == e
    end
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

  def reportable_identity
    return @reportable_identity if @reportable_identity
    @reportable_identity = pfm_user.reportable_identity
    return @reportable_identity if @reportable_identity

    pfm_user.reportable_identity =
      Reportable::Identity.create(source_type: 'User', source_id: pfm_user.id)
    @reportable_identity = pfm_user.reportable_identity
  end

  def track_event(event:, event_at: Time.now.utc, meta: {})
    reportable_identity.reportable_events.create(
      event: event, event_at: event_at, meta: meta
    )
  end

  def log_creation
    ActivityEvent.create(user_id: id, event: 'user_created')
  end

  def name
    [first_name, last_name].join(' ')
  end

  def global_id
    reportable_identity.global_id
  end

  def team_member? # default to true for now
    true
  end

  def push_tokens
    return nil unless device_tokens.present?
    device_tokens.active.in_env.pluck(:token)
  end

  def set_verification_code
    self.verification_code = rand(100_000..999_999)
  end
end
