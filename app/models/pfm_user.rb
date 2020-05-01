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

class PfmUser < PfmBase
  self.table_name = 'users'

  devise :database_authenticatable, authentication_keys: [:login]
  devise :registerable,
          :recoverable, :rememberable, :trackable, :validatable

  has_one :reportable_identity, -> (object) { unscope(where: :source_type).where(source_type: 'User') }, class_name: 'Reportable::Identity', as: :source
  has_many :reportable_events, through: :reportable_identity
  has_one :user
  has_many :device_pins

  before_save :normalize_phone_number

  class << self
    def kevin
      find_by(email: 'kevin@askzeta.com')
    end

    def onex
      find_by(email: 'onex@askzeta.com')
    end
  end

  def global_tracking_id
    reportable_identity&.global_id
  end

  # JWT used for authentication
  def auth_token(expires_on: nil)
    AuthToken.token(self, exp: expires_on.present? ? expires_on.to_i : 1.year.from_now.to_i)
  end

  # Used in 'magic links'. Same as `auth_token`, but expires in 3 days
  def temporary_auth_token
    AuthToken.token(self, exp: 3.days.from_now.to_i)
  end

  def self.find_by_phone_number(phone_number)
    User.where("profile @> hstore(:key, :value)", key: 'phone_number', value: phone_number).first
  end

  def normalize_phone_number
    self.phone_number = phone_number.gsub(/[^0-9]/, '') if phone_number
  end
end
