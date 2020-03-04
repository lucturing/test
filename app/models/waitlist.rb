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
  has_many :user_waitlists
  has_many :users, through: :user_waitlists
end
