# == Schema Information
#
# Table name: invitations
#
#  id                :bigint           not null, primary key
#  body              :text             not null
#  claimed           :boolean          default(FALSE), not null
#  deliveries        :text             default([]), is an Array
#  email             :string
#  email_deliverable :boolean          default(TRUE), not null
#  onboarding_type   :string           default("main"), not null
#  subject           :text             not null
#  verification_code :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  recipient_id      :integer          not null
#  sender_id         :integer          not null
#
# Indexes
#
#  index_invitations_on_claimed  (claimed)
#

FactoryBot.define do
  factory :invitation do
    sender_id { 1 }
    email { "MyString" }
    body { "MyText" }
    subject { "MyText" }
    delivered_at { "2019-12-31 10:10:36" }
    verification_code { "MyString" }
    claimed_at { "2019-12-31 10:10:36" }
  end
end
