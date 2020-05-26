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

FactoryBot.define do
  factory :user do
    pfm_user { build(:pfm_user) }

    push_new_charges { true }
    push_balance_updates { true }
    push_partner_alerts { true }
  end
end
