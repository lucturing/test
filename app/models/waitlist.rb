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

class Waitlist < ApplicationRecord
  has_many :waitlist_signups
  has_many :users,
           through: :waitlist_signups,
           source: :member,
           source_type: 'User'
  has_many :teams,
           through: :waitlist_signups,
           source: :member,
           source_type: 'Team'
  enum name: {
         savings_goals: 'savings_goals',
         bills: 'bills',
         mail_a_check: 'mail_a_check',
         personal_account: 'personal_account',
         automation_plus: 'automation_plus'
       }
end
