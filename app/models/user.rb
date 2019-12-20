# == Schema Information
#
# Table name: users
#
#  id                             :bigint           not null, primary key
#  activated_on                   :datetime
#  actual_transaction_categories  :text             default([]), is an Array
#  age                            :integer
#  anniversary                    :datetime
#  bill_name_blacklist            :text             default([]), not null, is an Array
#  ca_ccpa_opt_out_at             :datetime
#  city                           :string
#  claim_token                    :string
#  claimed_on                     :datetime
#  claimed_referral_count         :integer          default(0), not null
#  cohort_name                    :string
#  concierge_enabled_at           :datetime
#  current_sign_in_at             :datetime
#  current_sign_in_ip             :inet
#  do_not_email                   :boolean          default(FALSE)
#  email                          :string
#  enabled_features               :text             default([]), is an Array
#  encrypted_password             :string           default(""), not null
#  env_initialized_on             :datetime
#  failed_attempts                :integer
#  first_name                     :string
#  frequently_used_categories     :string           default([]), is an Array
#  gender                         :string
#  include_partner_budget_in_plan :boolean          default(FALSE), not null
#  include_shared_in_personal     :boolean          default(FALSE)
#  last_name                      :string
#  last_sign_in_at                :datetime
#  last_sign_in_ip                :inet
#  locked_at                      :datetime
#  mark_for_deletion              :boolean          default(FALSE)
#  merge_type                     :string
#  mobile_first_sign_in           :datetime
#  mobile_login_count             :integer          default(0)
#  mobile_type                    :string
#  mobile_verified_on             :datetime
#  nv_sb_220_opt_out_at           :datetime
#  personal_budget_viewable       :boolean          default(FALSE), not null
#  phone_number                   :string
#  profile                        :hstore           not null
#  push_settings                  :jsonb
#  received_churned_mailer_at     :datetime
#  remember_created_at            :datetime
#  reset_password_sent_at         :datetime
#  reset_password_token           :string
#  roles                          :text             default([]), is an Array
#  rules_pending_run              :boolean          default(FALSE)
#  rules_running                  :boolean          default(FALSE), not null
#  session_count                  :integer
#  settings                       :jsonb            not null
#  shared_split                   :integer          default(0)
#  sign_in_count                  :integer          default(0), not null
#  sourced_from                   :string
#  sourced_from_specify           :string
#  state                          :string
#  unlock_token                   :string
#  verified_on                    :datetime
#  vip_enabled_at                 :datetime
#  vip_expires_at                 :datetime
#  zip_code                       :string
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  coach_id                       :integer
#  referral_link_id               :integer
#  stripe_customer_id             :string
#

class User < ApplicationRecord
  belongs_to :pfm_user
  has_one :profile
  has_many :decryption_logs, as: :decrypter
  has_many :account_applications
  has_many :accounts

  %i(
    first_name
    last_name
    email
    phone_number
    global_tracking_id
    reportable_events
  ).map do |a|
    delegate a, to: :pfm_user
  end

  after_create :factory_associations

  {
    kevin: 'kevin@askzeta.com',
    onex: 'onex@askzeta.com',
    aditi: 'aditi@askzeta.com',
    jess: 'jessica@askzeta.com'
  }.map do |m, e|
    define_singleton_method "#{m}" do
      User.find(PfmUser.find_by(email: e).id)
    end

    define_method "#{m}?" do
      email == e
    end
  end

  def reportable_identity
    return @reportable_identity if @reportable_identity
    @reportable_identity = pfm_user.reportable_identity
    return @reportable_identity if @reportable_identity

    pfm_user.reportable_identity = Reportable::Identity.create(
      source_type: 'User',
      source_id: pfm_user.id
    )
    @reportable_identity = pfm_user.reportable_identity
  end

  def track_event(event:, event_at: Time.now.utc, meta: {})
    reportable_identity.reportable_events.create(
      event: event,
      event_at: event_at,
      meta: meta
    )
  end

  def factory_associations
    create_profile unless profile
  end
end
