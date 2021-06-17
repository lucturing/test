# == Schema Information
#
# Table name: account_ownerships
#
#  id          :bigint           not null, primary key
#  role        :string           default("owner")
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  account_id  :integer          not null
#  tp_owner_id :string
#  user_id     :integer          not null
#
# Indexes
#
#  index_account_ownerships_on_tp_owner_id             (tp_owner_id)
#  index_account_ownerships_on_user_id_and_account_id  (user_id,account_id) UNIQUE
#

class AccountOwnership < ApplicationRecord
  attribute :role, :string, default: 'owner'
  belongs_to :account
  belongs_to :user
  validates_presence_of :account_id, :user_id, :role

  after_commit :upsert_team

  def upsert_team
    existing_team = user.teams.first || user.partner&.teams&.first
    team_name = existing_team&.name || user.team_name

    if team_name.present?
      Teams::Upserter.new(
        existing_team,
        name: team_name, accounts: [account], members: [user], creator: user
      ).upsert
    end
  end
end
