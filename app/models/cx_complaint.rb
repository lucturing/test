# == Schema Information
#
# Table name: cx_complaints
#
#  id                   :bigint           not null, primary key
#  creator_type         :string           not null
#  cx_lead              :string
#  date_of_complaint    :date             not null
#  description          :text             not null
#  raised_to_compliance :boolean          default(FALSE), not null
#  resolution           :text
#  status               :string           not null
#  sub_tag              :string           not null
#  tag                  :string           not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  conversation_id      :integer
#  creator_id           :integer          not null
#  requester_id         :integer
#
class CxComplaint < ApplicationRecord
  belongs_to :creator, polymorphic: true
  belongs_to :conversation, optional: true
  has_many :user_complaints

  def requester
    User.find_by(id: requester_id)
  end

  def user_ids
    complaints = UserComplaint.where(cx_complaint_id: id)
    user_ids = complaints.map { |complaint| complaint.user_id }
  end
end
