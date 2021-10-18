# == Schema Information
#
# Table name: teams
#
#  id              :bigint           not null, primary key
#  feature_limited :boolean          default(FALSE)
#  group_type      :string
#  name            :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  creator_id      :bigint
#
# Indexes
#
#  index_teams_on_creator_id  (creator_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#
class Team < ApplicationRecord
  include Migratable

  attribute :group_type, :string, default: 'couple'
  belongs_to :creator, class_name: 'User', foreign_key: :creator_id

  has_many :account_teams, dependent: :destroy
  has_many :accounts, through: :account_teams

  has_many :team_memberships, dependent: :destroy
  has_many :members, through: :team_memberships, source: :user

  after_commit :instrument_update

  def instrument_update
    if saved_change_to_name?
      members.each do |user|
        account_ids.map do |account_id|
          Notifications::Event.instrument(
            Notifications::Event::FUNDING_OPTIONS_UPDATED,
            account_id: account_id,
            user_id: user.id
          )
        end
      end
    end
  end
end
