# == Schema Information
#
# Table name: kpi_records
#
#  id                                    :bigint           not null, primary key
#  activated_couples                     :integer
#  average_number_of_engaged_days        :integer
#  average_number_of_engaged_days_email  :integer
#  average_number_of_engaged_days_mobile :integer
#  average_number_of_engaged_days_web    :integer
#  cohort_retention                      :jsonb
#  deleted_couples_count                 :integer          default(0)
#  engaged_couples                       :integer
#  fb_paid_activations                   :integer          default(0)
#  fb_paid_impressions                   :integer          default(0)
#  fb_paid_registrations                 :integer          default(0)
#  invited_couples                       :integer
#  not_fb_paid_activations               :integer          default(0)
#  not_fb_paid_impressions               :integer          default(0)
#  not_fb_paid_registrations             :integer          default(0)
#  organic_activations                   :integer          default(0)
#  organic_impressions                   :integer          default(0)
#  organic_registrations                 :integer          default(0)
#  paid_activations                      :integer          default(0)
#  paid_impressions                      :integer          default(0)
#  paid_registrations                    :integer          default(0)
#  range_start_date                      :datetime
#  range_type                            :string
#  referral_general_activated            :integer          default(0)
#  referral_general_claimed              :integer          default(0)
#  referral_invites_activated            :integer          default(0)
#  referral_invites_claimed              :integer          default(0)
#  referral_invites_sent                 :integer          default(0)
#  registered_couples                    :integer
#  retained_couples                      :integer
#  retained_couples_email                :integer
#  retained_couples_mobile               :integer
#  retained_couples_web                  :integer
#  two_partner_couples                   :integer
#  created_at                            :datetime         not null
#  updated_at                            :datetime         not null
#
# Indexes
#
#  index_kpi_records_on_range_type_and_range_start_date  (range_type,range_start_date)
#
FactoryBot.define do
  factory :kpi_record do
    range_type { 'monthly' }
    range_start_date { Date.today.beginning_of_month }
    data { {} }
  end
end
