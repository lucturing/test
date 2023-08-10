# == Schema Information
#
# Table name: households
#
#  id         :bigint           not null, primary key
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Household < ApplicationRecord
  has_many :teams
  has_many :accounts, through: :teams
  has_many :subscriptions, as: :subscriber
end
