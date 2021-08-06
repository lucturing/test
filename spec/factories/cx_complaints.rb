# == Schema Information
#
# Table name: cx_complaints
#
#  id                   :bigint           not null, primary key
#  cx_lead              :string
#  date_of_complaint    :date             not null
#  description          :text             not null
#  raised_to_compliance :boolean          not null
#  resolution           :text             not null
#  status               :string           not null
#  sub_tab              :string           not null
#  tag                  :string           not null
#  user_ids             :text             default([]), not null, is an Array
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  conversation_id      :integer          not null
#  creator_id           :integer          not null
#
# Indexes
#
#  index_cx_complaints_on_user_ids  (user_ids) USING gin
#
FactoryBot.define do
  factory :cx_complaint do
    cx_lead { "MyString" }
    creator_id { 1 }
    user_ids { "MyText" }
    conversation_id { "" }
    date_of_complaint { "2021-08-06" }
    description { "MyText" }
    resolution { "MyText" }
    raised_to_compliance { false }
    status { "MyString" }
    tag { "MyString" }
    sub_tab { "MyString" }
  end
end
