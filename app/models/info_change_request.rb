# == Schema Information
#
# Table name: info_change_requests
#
#  id                       :bigint           not null, primary key
#  admin_note               :string
#  apply_to                 :text             default([]), not null, is an Array
#  approved_at              :datetime
#  city                     :string
#  date_of_birth            :date
#  legal_first_name         :string
#  mailing_city             :string
#  mailing_state            :string
#  mailing_street_address_1 :string
#  mailing_street_address_2 :string
#  mailing_zipcode          :string
#  reminder_sent_at         :datetime
#  ssn_last_4               :string
#  ssn_token                :string
#  state                    :string
#  status                   :string           default("pending"), not null
#  street_address_1         :string
#  street_address_2         :string
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  approved_by_id           :bigint
#  user_id                  :bigint           not null
#
# Indexes
#
#  index_info_change_requests_on_approved_by_id  (approved_by_id)
#  index_info_change_requests_on_user_id         (user_id)
#
class InfoChangeRequest < ApplicationRecord
  LEGAL = 'legal'
  MAILING = 'mailing'
  enum status: {
         pending: 'pending', # default state. May be abandoned
         submitted: 'submitted', # user has uploaded at least one supporting doc/asset
         approved: 'approved', # admin has approved; system has made profile updates
         denied: 'denied' # admin has decided this is not approvable
       }

  belongs_to :user
  has_one :profile, through: :user
  belongs_to :approved_by, optional: true, class_name: 'Admin'
  has_many :assets, as: :parent
  has_one :conversation, as: :source
  scope :incomplete, -> { pending.or(submitted) }

  def incomplete?
    pending? || submitted?
  end

  def change_summary
    apply_to.each_with_object({}) do |a, memo|
      memo[a] =
        case a
        when LEGAL
          memo[a] = {
            previous: profile.address.to_hash,
            changed_to: legal_address.to_hash
          }
        when MAILING
          {
            previous: profile.mailing_address.to_hash,
            changed_to: mailing_address.to_hash
          }
        else
          {}
        end
    end
  end

  def legal_address
    Address::Domestic.new(
      city: city,
      postal_code: zipcode,
      state: state,
      street_line_1: street_address_1,
      street_line_2: street_address_2
    )
  end

  def mailing_address
    Address::Domestic.new(
      city: mailing_city,
      postal_code: mailing_zipcode,
      state: mailing_state,
      street_line_1: mailing_street_address_1,
      street_line_2: mailing_street_address_2
    )
  end

  def completed_on
    return approved_at.presence || updated_at if status.in?(%w[approved denied])
  end

  def mark_complete(status: 'approved', completed_by: nil)
    case status
    when 'approved'
      update(
        status: status,
        approved_at: Time.current,
        approved_by: completed_by
      )
    when 'denied'
      update(status: status, approved_at: nil, approved_by: nil)
    end
  end

  def send_change_requested_email
    IdempotencyKey.create(
      key: "#{self.class.name}-#{id}",
      location: self.class.name,
      user_id: user.id
    )
    ChangeRequestMailer.submitted(request: self).deliver
  rescue ActiveRecord::RecordNotUnique
  end

  def send_change_applied_email
    ChangeRequestMailer.approved(request: self).deliver
  end

  def send_reminder_email
    return false if reminder_sent_at?

    ChangeRequestMailer.reminder(request: self).deliver
    self.update(reminder_sent_at: Time.current)
  end
end
