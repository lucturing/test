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
#  resolution           :text             not null
#  status               :string           not null
#  sub_tag              :string           not null
#  tag                  :string           not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  conversation_id      :integer          not null
#  creator_id           :integer          not null
#
FactoryBot.define do
  factory :cx_complaint do
    cx_lead { 'Sam' }
    creator_id { create(:admin).id }
    creator_type { 'Admin' }
    conversation_id { create(:conversation) }
    date_of_complaint { Date.current }
    description { 'Complaint' }
    resolution { 'Resolution' }
    raised_to_compliance { false }
    status { 'MyString' }
    tag { 'MyString' }
    sub_tag { 'MyString' }
  end
end
