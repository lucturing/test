# == Schema Information
#
# Table name: invitations
#
#  id                :bigint           not null, primary key
#  body              :text             default("")
#  claim_token       :string           not null
#  claimed_at        :datetime
#  delivered_at      :datetime
#  email             :string           not null
#  phone_number      :string           not null
#  subject           :text             default("")
#  verification_code :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  sender_id         :integer          not null
#
# Indexes
#
#  index_invitations_on_claim_token  (claim_token) UNIQUE
#  index_invitations_on_email        (email)
#  index_invitations_on_sender_id    (sender_id)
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
