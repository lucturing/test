# == Schema Information
#
# Table name: pods
#
#  id         :bigint           not null, primary key
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Pod < ApplicationRecord
  has_many :accounts
  has_many :owners, through: :accounts
end
