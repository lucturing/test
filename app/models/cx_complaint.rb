# == Schema Information
#
# Table name: cx_complaints
#
#  id                   :bigint           not null, primary key
#  creator_type         :string           not null
#  cx_lead              :string
#  date_of_complaint    :date             not null
#  description          :text             not null
#  raised_to_compliance :boolean          not null
#  resolution           :text             not null
#  status               :string           not null
#  sub_tag              :string           not null
#  tag                  :string           not null
#  user_ids             :text             default([]), not null, is an Array
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  conversation_id      :integer          not null
#  creator_id           :integer          not null
#  user_id              :integer          not null
#
# Indexes
#
#  index_cx_complaints_on_user_ids  (user_ids) USING gin
#
class CxComplaint < ApplicationRecord
  belongs_to :creator, polymorphic: true
  belongs_to :conversation, optional: true
  belongs_to :user
end
