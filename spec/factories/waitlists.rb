# == Schema Information
#
# Table name: waitlists
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_waitlists_on_name  (name)
#

FactoryBot.define do
  factory :waitlist do
    name { "MyString" }
  end
end
