# == Schema Information
#
# Table name: invitations
#
#  id                     :bigint           not null, primary key
#  body                   :text             default("")
#  claim_started_at       :datetime
#  claim_token            :string           not null
#  claimed_at             :datetime
#  claimer_type           :string           default("User")
#  declined_at            :datetime
#  deleted_at             :datetime
#  deleter_type           :string
#  delivered_at           :datetime
#  email                  :string           not null
#  expired_at             :datetime
#  expires_at             :datetime
#  first_name             :string
#  full_claimed_at        :datetime
#  invitation_type        :string           default("new_account"), not null
#  is_new_to_household    :boolean          default(TRUE)
#  last_name              :string
#  persona                :string           default("partner")
#  phone_number           :string           not null
#  subject                :text             default("")
#  subtype                :string
#  verification_code      :string           not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_application_id :integer
#  account_id             :integer
#  claimer_id             :integer
#  deleter_id             :bigint
#  existing_user_id       :integer
#  sender_id              :integer          not null
#
# Indexes
#
#  index_invitations_on_account_id        (account_id)
#  index_invitations_on_claim_token       (claim_token) UNIQUE
#  index_invitations_on_claimer_id        (claimer_id)
#  index_invitations_on_deleted_at        (deleted_at)
#  index_invitations_on_email             (email)
#  index_invitations_on_existing_user_id  (existing_user_id)
#  index_invitations_on_expired_at        (expired_at)
#  index_invitations_on_expires_at        (expires_at)
#  index_invitations_on_sender_id         (sender_id)
#

FactoryBot.define do
  factory :invitation do
    sender_id { 1 }
    email
    body { "MyText" }
    subject { "MyText" }
    verification_code { "12345" }
    phone_number
  end
end
