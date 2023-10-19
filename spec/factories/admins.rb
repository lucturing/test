# == Schema Information
#
# Table name: admins
#
#  id                     :bigint           not null, primary key
#  current_sign_in_at     :datetime
#  current_sign_in_ip     :inet
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  failed_attempts        :integer          default(0), not null
#  first_name             :string
#  last_name              :string
#  last_sign_in_at        :datetime
#  last_sign_in_ip        :inet
#  locked_at              :datetime
#  remember_created_at    :datetime
#  reset_password_sent_at :string
#  reset_password_token   :string
#  roles                  :text             default([]), is an Array
#  sign_in_count          :integer          default(0), not null
#  time_zone              :string
#  unlock_token           :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  creator_id             :integer
#
# Indexes
#
#  index_admins_on_email                 (email) UNIQUE
#  index_admins_on_reset_password_token  (reset_password_token)
#  index_admins_on_unlock_token          (unlock_token) UNIQUE
#

FactoryBot.define do
  factory :admin do
    first_name { 'Sam' }
    last_name { "Da Ma'am" }
    sequence :email do |n|
      "admin-#{n}@askzeta.com"
    end

    password { 'P@ssw0rd' }

    factory :system_account_admin do
      email { 'engineering@askzeta.com' }
    end
  end
end
