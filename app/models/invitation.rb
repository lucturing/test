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

class Invitation < ApplicationRecord
  include RouteHelper

  attr_accessor :skip_client_update

  AO_TYPE = 'additional_owner'
  NEW_TYPE = 'new_account'
  COMPANION_TYPE = 'companion'

  belongs_to :sender, class_name: 'User'
  belongs_to :account, optional: true
  belongs_to :deleter, polymorphic: true, optional: true
  belongs_to :existing_user, optional: true, class_name: User.name
  belongs_to :account_application, optional: true
  belongs_to :claimer, polymorphic: true, optional: true

  before_create :set_default_values
  before_save :normalize_phone_number
  after_create :trigger_client_update, unless: :skip_client_update

  after_save :trigger_client_update, unless: :skip_client_update

  validates_presence_of :sender_id, :email, :phone_number

  scope :new_account, -> { where(invitation_type: NEW_TYPE) }
  scope :additional, -> { where(invitation_type: AO_TYPE) }
  scope :unclaimed, -> { where(claimed_at: nil) }
  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :not_expired, -> { where(expired_at: nil) }
  scope :not_declined, -> { where(declined_at: nil) }
  scope :not_full_claimed, -> { where(full_claimed_at: nil) }
  scope :expirable,
        -> {
          unclaimed.not_expired.where('expires_at < ?', Time.current.end_of_day)
        }
  scope :claim_eligible, -> { unclaimed.not_deleted.not_expired }
  scope :full_claim_eligible, -> { not_full_claimed.not_deleted.not_expired }

  def status
    if deleted_at.present?
      return 'revoked'
    elsif expired_at.present?
      return 'expired'
    elsif claim_started_at.nil?
      return 'unstarted'
    elsif full_claimed_at.present?
      return 'completed'
    elsif claimer_id.present? && account_application_id.nil?
      return 'started'
    elsif claimer_id.present? && account_application_id.present?
      return 'delayed'
    else
      nil
    end
  end

  def trigger_client_update
    account&.trigger_client_update
  end

  def claimed?
    claimed_at.present?
  end

  def expired?
    expired_at.present?
  end

  def additional_owner?
    invitation_type == AO_TYPE
  end

  def new_joint?
    !additional_owner?
  end

  def claim_url
    if additional_owner?
      additional_owner_claim_url(claim_token)
    else
      invitation_claim_url(claim_token)
    end
  end

  def normalize_phone_number
    self.phone_number = phone_number.gsub(/\D+/, '') if phone_number
  end

  def set_default_values
    token = claim_token || SecureRandom.hex
    token = SecureRandom.hex while Invitation.where(claim_token: token).exists?

    self.claim_token = token

    # @todo - kevin, when we do invitation mailers, update this.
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
    self.expires_at = (Time.current + 14.days).beginning_of_day
  end

  def deliver
    if additional_owner?
      InvitationMailer.additional_owner_invited(self).deliver
    else
      InvitationMailer.invited(self).deliver
    end
  end

  def enqueue_delivery
    Mailers::InvitationMailerJob.perform_later(id: id)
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
