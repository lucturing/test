# == Schema Information
#
# Table name: invitations
#
#  id                     :bigint           not null, primary key
#  body                   :text             default("")
#  claim_started_at       :datetime
#  claim_token            :string           not null
#  claimed_at             :datetime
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
#  phone_number           :string           not null
#  subject                :text             default("")
#  subtype                :string
#  verification_code      :string           not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_application_id :integer
#  account_id             :integer
#  claimed_user_id        :integer
#  deleter_id             :bigint
#  existing_user_id       :integer
#  sender_id              :integer          not null
#
# Indexes
#
#  index_invitations_on_account_id        (account_id)
#  index_invitations_on_claim_token       (claim_token) UNIQUE
#  index_invitations_on_claimed_user_id   (claimed_user_id)
#  index_invitations_on_deleted_at        (deleted_at)
#  index_invitations_on_email             (email)
#  index_invitations_on_existing_user_id  (existing_user_id)
#  index_invitations_on_expired_at        (expired_at)
#  index_invitations_on_expires_at        (expires_at)
#  index_invitations_on_sender_id         (sender_id)
#

class Invitation < ApplicationRecord
  include RouteHelper
  belongs_to :sender, class_name: 'User'

  before_create :set_default_values
  before_save :normalize_phone_number

  validates_presence_of :sender_id, :email, :phone_number

  scope :unclaimed, -> { where(claimed_at: nil) }

  def claimed?
    claimed_at.present?
  end

  def claim_url
    invitation_claim_url(claim_token)
  end

  def normalize_phone_number
    self.phone_number = phone_number.gsub(/\D+/, '') if phone_number
  end

  def set_default_values
    self.claim_token = SecureRandom.hex unless claim_token.present?
    unless subject.present?
      self.subject = "Invitation to join Zeta Banking with #{sender.first_name}"
    end
    unless body.present?
      self.body =
        [
          "Hey #{sender.pending_partner_first_name},",
          'I signed us up for Zeta - a tool that helps us manage our money together.',
          'I already setup my accounts, but want you to sign up so you have access to the info.',
          "~#{sender.first_name}"
        ].join("\n")
    end
    generate_verification_code unless verification_code.present?
  end

  def deliver
    InvitationMailer.invited(self).deliver
  end

  def enqueue_delivery
    Mailers::InvitationMailerJob.perform_later(id: id)
  end

  def handle_delivery
    enqueue_delivery
    sender.track_event(event: 'partner-invited', meta: { invitation_id: id })
  end

  def generate_verification_code
    self.verification_code = (0..9).to_a.shuffle[0, 6].join
  end

  def roll_verification_code
    generate_verification_code
    save
  end

  def deliver_sms
    message =
      "Hey friend! Your top-secret Zeta verification code is #{
        verification_code
      }. Treasure awaits you."
    TwilioClient.send(to: phone_number, message: message)
    true
  end

  def claim!
    return false if claimed?
    update(claimed_at: Time.now.utc)
  end

  def unclaim!
    return false if !claimed?
    update(claimed_at: nil)
  end
end
