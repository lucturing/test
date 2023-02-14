# == Schema Information
#
# Table name: cx_complaints
#
#  id                               :bigint           not null, primary key
#  creator_type                     :string           not null
#  cx_lead                          :string
#  date_of_complaint                :date             not null
#  date_of_resolution               :date
#  description                      :text             not null
#  escalate_to_piermont             :boolean          default(FALSE)
#  raised_to_compliance             :boolean          default(FALSE), not null
#  received_by                      :string
#  reported_to_regulatory_authority :boolean          default(FALSE)
#  resolution                       :text
#  status                           :string           not null
#  sub_tag                          :string
#  tag                              :string           not null
#  created_at                       :datetime         not null
#  updated_at                       :datetime         not null
#  conversation_id                  :integer
#  creator_id                       :integer          not null
#  requester_id                     :integer
#
FactoryBot.define do
  factory :cx_complaint do
    cx_lead { 'Sam' }
    creator { create(:admin) }
    requester_id { create(:user).id }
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
